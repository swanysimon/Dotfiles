import * as fs from "node:fs";
import * as path from "node:path";
import type { Api, Model, ModelThinkingLevel } from "@earendil-works/pi-ai";
import { type ExtensionAPI, type ExtensionContext, getAgentDir } from "@earendil-works/pi-coding-agent";

// Virtual models `route/default`, `route/cheap` and `route/experiment`:
// - `order` routes try their candidates in order: the first with credentials that is not cooling down. Claude
//   subscription models come first, so they carry the load until a limit hits; OpenRouter picks up from there.
// - `rotate` routes pick the next candidate with credentials each new turn, to compare models over time.
// Within a turn the session stays on one physical model so prompt caches and thinking signatures survive. A rate-limited
// model is cooled down and skipped by later turns until the cooldown ends.

const LOG = path.join(getAgentDir(), "routing.jsonl");
const COOLDOWNS = path.join(getAgentDir(), "routing-cooldowns.json");

// Copied by mise (dotfile_groups.personal); only candidates the machine has credentials for are used
const ROUTING_FILE = path.join(getAgentDir(), "routing.json");

const PROVIDER = "route";
const STATUS_KEY = "route";

// AIDEV: route() does not see the 429 response headers, so a rate-limited model rests a fixed 5 minutes. Per-provider
// reset times, when known, would shorten this
const COOLDOWN_MS = 5 * 60 * 1000;

const THINKING_LEVELS: readonly ModelThinkingLevel[] = ["off", "minimal", "low", "medium", "high", "xhigh", "max"];

interface RouteConfig {
	order?: readonly string[];
	rotate?: readonly string[];
}

const RATE_LIMIT = /429|rate.?limit|usage.?limit|quota|too many requests|overloaded|529/i;

function lookup(ctx: ExtensionContext, ref: string): Model<Api> | undefined {
	const slash: number = ref.indexOf("/");
	return ctx.modelRegistry.find(ref.slice(0, slash), ref.slice(slash + 1));
}

function refOf(model: Model<Api>): string {
	return `${model.provider}/${model.id}`;
}

function available(ctx: ExtensionContext, refs: readonly string[]): Model<Api>[] {
	return refs.flatMap((ref: string): Model<Api>[] => {
		const model: Model<Api> | undefined = lookup(ctx, ref);
		return model && ctx.modelRegistry.hasConfiguredAuth(model) ? [model] : [];
	});
}

function readCooldowns(): Record<string, number> {
	if (!fs.existsSync(COOLDOWNS)) return {};
	const now = Date.now();
	const saved: Record<string, number> = JSON.parse(fs.readFileSync(COOLDOWNS, "utf-8")) as Record<string, number>;
	const active: Record<string, number> = {};
	for (const [ref, until] of Object.entries(saved)) {
		if (until > now) active[ref] = until;
	}
	return active;
}

function coolDown(ref: string): void {
	const cooldowns: Record<string, number> = readCooldowns();
	cooldowns[ref] = Date.now() + COOLDOWN_MS;
	fs.writeFileSync(COOLDOWNS, `${JSON.stringify(cooldowns, null, 2)}\n`);
}

function isCooling(ref: string): boolean {
	return readCooldowns()[ref] !== undefined;
}

// AIDEV: rotation index is the route's pick count in the log, rescanned per new session; truncate the log if it grows slow
function previousPicks(route: string): number {
	if (!fs.existsSync(LOG)) return 0;
	return fs
		.readFileSync(LOG, "utf-8")
		.split("\n")
		.filter((line: string): boolean => line.length > 0 && (JSON.parse(line) as { route: string }).route === route)
		.length;
}

export default function (pi: ExtensionAPI): void {
	const routes = JSON.parse(fs.readFileSync(ROUTING_FILE, "utf-8")) as Record<string, RouteConfig>;

	// Unknown refs are skipped silently by routing, so surface typos and models pi's catalog has not picked up yet
	pi.on("session_start", (_event, ctx) => {
		const missing: string[] = Object.values(routes)
			.flatMap((route: RouteConfig): readonly string[] => route.order ?? route.rotate ?? [])
			.filter((ref: string): boolean => lookup(ctx, ref) === undefined);
		if (missing.length > 0) ctx.ui.notify(`routing.json models not in pi's catalog yet: ${missing.join(", ")}`, "warning");
	});

	pi.on("model_select", (event, ctx) => {
		// The footer already shows the routed physical model while a route is selected; clear our line otherwise
		if (event.model.provider !== PROVIDER) ctx.ui.setStatus(STATUS_KEY, undefined);
	});

	for (const [name, config] of Object.entries(routes)) {
		pi.registerVirtualModel({
			provider: PROVIDER,
			id: name,
			name: `Route: ${name}`,
			thinkingLevels: THINKING_LEVELS,
			route(request, ctx) {
				const all: Model<Api>[] = available(ctx, config.order ?? config.rotate ?? []);
				if (all.length === 0) throw new Error(`No credentials for route/${name} models: ${(config.order ?? config.rotate ?? []).join(", ")}`);

				// Keep any candidate with credentials if all are cooling down, rather than failing
				const ready: Model<Api>[] = all.filter((m: Model<Api>): boolean => !isCooling(refOf(m)));
				const candidates: Model<Api>[] = ready.length > 0 ? ready : all;

				const pick = (exclude?: string): Model<Api> | undefined => {
					const pool: Model<Api>[] = candidates.filter((m: Model<Api>): boolean => refOf(m) !== exclude);
					const from: Model<Api>[] = pool.length > 0 ? pool : candidates;
					if (!config.rotate) return from[0];
					return from[previousPicks(name) % from.length];
				};

				const announce = (model: Model<Api>, note?: string): void => {
					const ref: string = refOf(model);
					if (ctx.hasUI) {
						ctx.ui.setStatus(STATUS_KEY, `${PROVIDER}/${name} → ${ref}${note ? ` (${note})` : ""}`);
						ctx.ui.notify(`${PROVIDER}/${name} → ${ref}${note ? ` (${note})` : ""}`, "info");
					}
				};

				// Stay on the session's model so prompt caches and thinking signatures survive
				if (request.reason === "continuation") {
					const previous: Model<Api> | undefined = request.previous?.model;
					if (previous) return { model: previous, thinkingLevel: request.thinkingLevel };
				}

				if (request.reason === "retry" && request.failed) {
					const failedRef: string = refOf(request.failed.model);
					const error: string = request.failed.message.errorMessage ?? "";
					if (RATE_LIMIT.test(error)) {
						coolDown(failedRef);
						const next: Model<Api> | undefined = pick(failedRef);
						if (next) {
							announce(next, "previous model limited");
							return { model: next, thinkingLevel: request.thinkingLevel };
						}
					}
					// Any other failure retries on the same model
					return { model: request.failed.model, thinkingLevel: request.failed.thinkingLevel ?? request.thinkingLevel };
				}

				if (request.reason === "direct") {
					const model: Model<Api> = pick() ?? all[0];
					return { model, thinkingLevel: request.thinkingLevel };
				}

				// A new user turn picks the route's model
				const model: Model<Api> = pick() ?? all[0];
				const ref: string = refOf(model);
				const entry = {
					time: new Date().toISOString(),
					route: name,
					model: ref,
					cwd: ctx.cwd,
					session: ctx.sessionManager.getSessionFile() ?? null,
				};
				fs.appendFileSync(LOG, `${JSON.stringify(entry)}\n`);
				const previousRef: string | undefined = request.previous ? refOf(request.previous.model) : undefined;
				if (previousRef !== ref) announce(model);
				else if (ctx.hasUI) ctx.ui.setStatus(STATUS_KEY, `${PROVIDER}/${name} → ${ref}`);
				return { model, thinkingLevel: request.thinkingLevel };
			},
		});
	}
}
