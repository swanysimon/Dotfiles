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

`claude/` and `pi/` hold files for `~/.claude` and `~/.pi`. Claude Code's `settings.json` is merged into the machine's
rather than linked; see [`../config/mise/AGENTS.md`] for mechanism and reasoning.

Everything in `pi/` applies only to the personal profile (`config/mise/config.personal.toml`): model routing, its
`settings.personal.json` and `auth.personal.json` merges, and the pi package tasks. Other machines get pi itself and
`AGENTS.global.md` only, and bring their own pi settings.

## Pi model routing

In pi, `default`, `cheap`, and `experiment` are virtual models from `pi/routing-extension.ts`, configured in
`pi/routing.json`. `default` and `cheap` try their candidates in order, starting with the Claude subscription; one that
answers with a rate limit rests for five minutes and the next candidate takes over. `experiment` rotates through its
candidates on each new turn. Models stay fixed within a turn so prompt caches survive, and each new pick is logged to
`~/.pi/agent/routing.jsonl`.
