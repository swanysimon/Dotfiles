# Simon's Dotfiles

**Do not blindly copy-paste from this repository! I break things all the time.**

- [GitLab](https://gitlab.com/swanysimon/dotfiles)

- [GitHub mirror](https://github.com/swanysimon/dotfiles)

## First Time Setup

1. Log into the App Store

2. Create a new SSH key

   ```bash
   ssh-keygen -t ed25519
   echo "IdentityFile ~/.ssh/id_ed25519" >> ~/.ssh/config
   # add key to clipboard for the next step
   cat ~/.ssh/id_ed25519.pub | pbcopy
   ```

3. Register the key in [GitLab](https://gitlab.com/-/user_settings/ssh_keys) and
   [GitHub](https://github.com/settings/keys). Verify with:

   ```bash
   ssh -T git@gitlab.com
   ssh -T git@github.com
   ```

4. Clone this repository

   ```bash
   mkdir -pv ~/code
   git clone git@gitlab.com:swanysimon/dotfiles.git ~/code/dotfiles
   cd ~/code/dotfiles
   ```

5. Pick the machine type. Both files are gitignored

   ```bash
   # personal machine
   echo 'env = ["personal"]' > config/mise/miserc.local.toml
   # work machine: clone the work dotfiles first
   ln -s ~/path/to/work-dotfiles/mise.toml config/mise/config.local.toml
   ```

6. Bootstrap. Installs mise if missing, links `~/.config`, installs packages first if `mas` is missing, then runs
   `mise bootstrap`: Command Line Tools, system packages, apps, dotfiles, macOS defaults, login shell, and tools, then
   the `bootstrap` task (`gh`, Neovim, pi). Arguments go to `mise bootstrap`, e.g. `--yes` to skip prompts

   ```bash
   bin/bootstrap
   ```

   The `gh` task fails until the CLI is authenticated; run `gh auth login`, then `mise bootstrap`.

7. Track the clone with jj, which `bin/bootstrap` installed

   ```bash
   jj git init --colocate
   ```

## Extensions

I do my best to make these configurations usable on any machine, which sometimes involves a plugin system of sorts.

### Git Settings

`~/.gitconfig.work` loads after my user and email is configured for easy modification.

### Shell Functions

`$XDG_DATA_HOME/fish/config.(hostname -s).fish` loads immediately after defining the XDG directories.

## Helpful Commands

### Machine Setup

`mise bootstrap` is idempotent, so re-run it after any config change. `mise bootstrap status` and
`mise bootstrap --dry-run` show what would change. Each `bootstrap` task step is also its own task (`mise tasks ls`).

| File | Loaded |
| --- | --- |
| `config/mise/config.toml` | Always: tools, Homebrew packages and casks, App Store apps |
| `config/mise/config.personal.toml` | With `env = ["personal"]` in `config/mise/miserc.local.toml` |
| `config/mise/config.local.toml` | Always, if present: the work dotfiles' `mise.toml` |
| `config/mise/config.macos-x64.toml` | On Intel Macs, by `auto_env` in `config/mise/miserc.toml` |

Homebrew itself is never installed. On Apple Silicon, mise installs formulae and casks into `/opt/homebrew` itself. On
Intel, where mise's formula manager does not run, the Intel config installs MacPorts and installs the same packages
from it; casks and App Store apps work on both.

```bash
mise run update            # upgrade packages and tools
mise run cleanup           # preview removing packages no config declares
mise run cleanup -- --apply
```

Dotfiles are `[dotfile_groups.repo]` entries in `config/mise/config.toml`. `~/.claude/settings.json` and
`~/.pi/agent/settings.json` are merged rather than linked by the `post-dotfiles` hook: dotfiles win on conflicts, and
settings only the machine has are kept. Afterwards it runs the fish function `_link_dotfiles` if the per-host shell
config defines one, so private repos can link and merge on top.

### Agents

`agents/AGENTS.md` and `agents/skills/` are shared by Claude Code, pi, and anything reading `~/.agents/skills`.
`agents/agents/` holds Claude Code subagents; pi has none yet.

In pi, `opus`, `sonnet`, and `haiku` are virtual models from `agents/pi/extensions/tiers.ts`, which rotate per session
through whichever candidates the machine has credentials for and log each pick to `~/.pi/agent/tiers.jsonl`. Candidates
come from `~/.pi/agent/tiers.json`, copied from `agents/pi/tiers.json` so `_link_dotfiles` can replace it with
machine-specific models.
