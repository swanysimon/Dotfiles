# AGENTS.md

How this repository works and how to change it. Setup steps for a new machine live in `README.md`.

## Machine Setup

`./bootstrap` installs mise if missing, links the dotfiles with the config read straight from the repo
(`MISE_CONFIG_DIR`), installs packages first if `mas` is missing, then runs `mise bootstrap`: Command Line Tools, system
packages, apps, dotfiles, macOS defaults, login shell, and tools, then the `bootstrap` task: upgrade installed
packages, App Store apps, and ports (`packages`), then `gh`, Neovim, and pi.

`mise bootstrap` is idempotent, so re-run it after any config change. `mise bootstrap status` and
`mise bootstrap --dry-run` show what would change. Each `bootstrap` task step is also its own task (`mise tasks ls`).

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

```bash
mise run update            # upgrade packages and tools
mise run cleanup           # preview removing packages no config declares
mise run cleanup -- --apply
```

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
