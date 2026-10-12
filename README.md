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

4. Install [Homebrew](https://brew.sh/), then dependencies needed for bootstrapping

   ```bash
   brew install fish gh jq jujutsu swanysimon/tap/mise-bin
   ```

5. Add fish shell to `/etc/shells`

   ```bash
   grep -qx "$(brew --prefix)/bin/fish" /etc/shells \
       || echo  "$(brew --prefix)/bin/fish" | sudo tee -a /etc/shells
   ```

6. Authenticate the `gh` CLI

   ```bash
   gh auth login
   ```

7. Clone this repository

   ```bash
   mkdir -pv ~/code
   cd ~/code
   jj git clone git@gitlab.com:swanysimon/dotfiles.git
   cd dotfiles

   # make sure the repository is registered when the symlinking happens
   mv ~/.config/jj/repos config/jj
   ```

8. Place config files in the right place. This command is destructive

   ```bash
   bin/link-dotfiles
   ```

9. Set up global Brewfile pointing to dotfiles

   ```bash
   # this is just an example from my current personal laptop
   echo 'ENV["BREW_MACHINE"] = "personal"' > ~/.Brewfile
   echo "instance_eval File.read(\"$(realpath Brewfile)\")" >> ~/.Brewfile
   ```

10. Only now: set fish as default shell

    ```bash
    chsh -s "$(brew --prefix)/bin/fish"
    ```

11. Bootstrap

    ```bash
    mise run setup
    ```

## Extensions

I do my best to make these configurations usable on any machine, which sometimes involves a plugin system of sorts.

### Git Settings

`~/.gitconfig.work` loads after my user and email is configured for easy modification.

### Shell Functions

`$XDG_DATA_HOME/fish/config.(hostname -s).fish` loads immediately after defining the XDG directories.

## Helpful Commands

Prompts before replacing or deleting anything already in place. `~/.claude/settings.json` and
`~/.pi/agent/settings.json` are merged rather than linked, so machine-local edits stay out of the repo. Afterwards it
runs the fish function `_link_dotfiles` if the per-host shell config defines one, so private repos can link and merge on
top.

### Machine Setup

`mise run setup` installs the Brewfile, links the dotfiles, then runs every post-install step: mise tools, `gh`
extensions, Neovim plugins and treesitter parsers, pi extensions and model catalogs, and the macOS defaults. Each of
those is also its own task (`mise tasks ls`), so a single piece can be re-run on its own.

The very first run on a new machine still needs `bin/link-dotfiles` by hand, since the tasks live in
`~/.config/mise/config.toml` and only exist once `~/.config` points at this repo.

### Agents

`agents/AGENTS.md` and `agents/skills/` are shared by Claude Code, pi, and anything reading `~/.agents/skills`.
`agents/agents/` holds Claude Code subagents; pi has none yet.

In pi, `opus`, `sonnet`, and `haiku` are virtual models from `agents/pi/extensions/tiers.ts`, which rotate per session
through whichever candidates the machine has credentials for and log each pick to `~/.pi/agent/tiers.jsonl`. Candidates
come from `~/.pi/agent/tiers.json`, copied from `agents/pi/tiers.json` so `_link_dotfiles` can replace it with
machine-specific models.
