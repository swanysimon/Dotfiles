# agents

Configuration for agentic coding tools, currently just Claude Code and pi.

## `AGENTS.global.md`

[`AGENTS.global.md`](./AGENTS.global.md) is the global instruction file: it is linked as both `~/.claude/CLAUDE.md` and
`~/.pi/agent/AGENTS.md`, and loads in every session. Keep it to instructions every session needs; notes about this
folder belong here instead.

## Skills

Each skill in `skills/` is linked into `~/.agents/skills` and `~/.claude/skills` on its own, so a work machine can add
its own, nonpublic skills next to them. These are linked with a glob similar to the repository root `config/` directory:
see caveats about this linking in the root [`../AGENTS.md`].

## Agent Settings

`claude/` and `pi/` hold files for `~/.claude` and `~/.pi`. Their `settings.json` files are merged into the machine's
rather than linked; see [`../config/mise/AGENTS.md`] for mechanism and reasoning.

## Pi Tiers

In pi, `opus`, `sonnet`, and `haiku` are virtual models from `pi/tiers-extension.ts`, which rotate per session through
whichever candidates the machine has credentials for and log each pick to `~/.pi/agent/tiers.jsonl`. Candidates come
from `~/.pi/agent/tiers.json`, copied rather than linked from `pi/tiers.json` so private machine config can replace it
with machine-specific models.
