# AGENTS.md

How this repository works and how to change it. Setup steps for a new machine live in `README.md`.

## Machine Setup

`./bootstrap` installs mise if missing, links the dotfiles with the config read straight from the repo
(`MISE_CONFIG_DIR`), installs packages first if `mas` is missing, then runs `mise bootstrap`: Command Line Tools, system
packages, apps, dotfiles, macOS defaults, login shell, and tools, then the `bootstrap` task, which runs `sync`.

`mise bootstrap` is idempotent, so re-run it after any config change. `mise bootstrap status` and
`mise bootstrap --dry-run` show what would change.

| File | Loaded |
| --- | --- |
| `config/mise/config.toml` | Always: tools, Homebrew packages and casks, App Store apps, dotfiles, tasks |
| `config/mise/config.macos.toml` | On every Mac, by `auto_env`: macOS defaults, Command Line Tools, `/etc/shells` |
| `config/mise/config.personal.toml` | With `env = ["personal"]` in `config/mise/miserc.local.toml` |
| `config/mise/config.macos-x64.toml` | On Intel Macs, by `auto_env` in `config/mise/miserc.toml` |
| `config/mise/mise.local.toml` | Always, if present: a link to a private repository's `mise.toml` |

Homebrew itself is never installed. On Apple Silicon, mise installs formulae and casks into `/opt/homebrew` itself. On
Intel, where mise's formula manager does not run, the Intel config installs MacPorts and the `mas` CLI, and installs
the same packages from MacPorts; casks and App Store apps work on both.

## Package Managers

Every manager has `<manager>:install`, `:update`, `:cleanup`, and `:sync` tasks: `mise` (itself), `tools`,
`packages`, `gh`, `nvim`, and `pi`. A manager with parts runs them as `<manager>:<sub-manager>:<action>`: `packages`
has `brew`, `brew-cask`, `mas`, and `macports` (Intel) cleanups, and `nvim` has `plugins` (Lazy) and `treesitter`. The
top-level tasks run every manager's task by wildcard, so a new manager only needs its four tasks:

```bash
mise run install           # install everything declared
mise run update            # update everything to the newest version
mise run cleanup           # preview removing anything no config declares
mise run cleanup --apply   # remove it
mise run sync              # install, update, then preview cleanup, per manager
```

Sync uses the manager's own sync when it has one and falls back to install, update, and cleanup otherwise. Only Lazy
has one, and it removes plugins as it goes, so `nvim:plugins:sync` runs `Lazy! sync` only with `--apply`.

Cleanup only previews unless given `--apply`, including inside `sync` and `mise bootstrap`. It treats everything as
unmanaged that no loaded config declares, including App Store apps installed by hand, so add work-machine items to
that machine's `mise.local.toml`. A manager without a built-in cleanup extends the `prune` task template; see below.

## Writing Tasks

- Shared logic goes in a task template (`[task_templates.<name>]`); what differs per task goes in that task's `vars`.
  mise merges the template into the task before rendering, so the template's `run` sees the task's vars. `prune` is
  the example: each cleanup sets `what`, `installed`, `declared`, and `remove`.
- Var values are pasted into the script as code. Write `$1` for the item being acted on when the template sets it,
  and avoid a literal `{{` in a value.
- Flags go in `usage` and are passed on in the task-name string, as in
  `"cleanup {% if usage.apply %}--apply{% endif %}"`. Do not combine a flag with a separate `args` list: mise drops
  it, and an empty argument breaks parsing.
- A flag several tasks share lives in a `<name>.usage.kdl` flagset beside the config, such as `apply.usage.kdl`, and
  a `[vars]` entry holds the `include` and `use` lines, so each task sets `usage = "{{ vars._apply }}"`. The include
  path is `{{ mise_config_dir }}`, not `{{ config_root }}`, which is the home directory for the global config.
- Keep `depends` and `wait_for` on the concrete task, except in a template whose whole job is ordering, such as
  `sync`. A task's list replaces its template's entirely, so a task extending such a template must not set its own.
  Templates also cannot set `interactive`, `hide`, or `quiet`; set them on each task.
- Prefer `depends` to `{ task = ... }` run steps for ordering: mise runs a task named in several `depends` once, but a
  run step always runs it again. An empty `depends` entry is ignored, so `"{% if ... %}task{% endif %}"` makes one
  conditional.
- Do not end a script with `[ ... ] && cmd`: when the test is false, the task fails. Use `if ... fi`. Write
  `>/dev/null 2>&1`, not `&>`, which backgrounds the command under a POSIX `sh`.
- Move a script to a file task in `config/mise/tasks/` once it is long enough to want `shellcheck`.

## Dotfiles

Every link comes from the `home`, `config`, and `agents` dotfile groups in `config/mise/config.toml`:

| Repo | Linked to |
| --- | --- |
| `bin/`, `hammerspoon/` | `~/.bin`, `~/.hammerspoon` |
| `ideavimrc`, `ripgreprc` | `~/.ideavimrc`, `~/.ripgreprc` |
| `config/*/` | `~/.config/*`, by a glob |
| `agents/` | Claude Code and pi; see [Agents](#agents) |

Directories are linked whole, so a new file inside one needs no config change. Globs pick up every app directory in
`config/` and every skill in `agents/skills/`, so keep only directories there; `bin/` and `hammerspoon/` are listed by
name. State that apps write into a linked directory lands in the repo and is gitignored.

`~/.claude/settings.json` and `~/.pi/agent/settings.json` are merged rather than linked, by the `post-dotfiles` hook:
dotfiles win on conflicts, and settings only the machine has are kept.

## Agents

`agents/AGENTS.md` is linked as both `~/.claude/CLAUDE.md` and `~/.pi/agent/AGENTS.md`. Each skill in `agents/skills/`
is linked into `~/.agents/skills` and `~/.claude/skills` on its own, so a work machine can add its own skills next to
them. `agents/claude/` and `agents/pi/` hold files for `~/.claude` and `~/.pi`.

In pi, `opus`, `sonnet`, and `haiku` are virtual models from `agents/pi/tiers-extension.ts`, which rotate per
session through whichever candidates the machine has credentials for and log each pick to `~/.pi/agent/tiers.jsonl`.
Candidates come from `~/.pi/agent/tiers.json`, copied rather than linked from `agents/pi/tiers.json` so private
machine config can replace it with machine-specific models.

## Private Configuration

Besides `config/mise/mise.local.toml`, these files are loaded if present and never committed here:

- `~/.gitconfig.work`, included after the git user and email
- `$XDG_DATA_HOME/fish/config.(hostname -s).fish`, sourced right after the XDG directories are defined
