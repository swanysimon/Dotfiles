# Simon's Dotfiles

**Do not blindly copy-paste from this repository! I break things all the time.** End of 2026 example: full switch from
Brewfile to mise-en-place for package management to better support my old Intel MacBook Pro.

- [GitLab](https://gitlab.com/swanysimon/dotfiles)

- [GitHub mirror](https://github.com/swanysimon/dotfiles)

## Philosophy

- One tool sets up the machine. [mise](https://mise.jdx.dev) installs tools, packages, and apps, links the dotfiles, and
  applies macOS defaults. A single script exists only to get mise onto a new machine: [./bootstrap](./bootstrap).
- Everything is declared and safe to re-run. Change the config, run `mise bootstrap` again.
- Each tool is configured in one place, and linked into place rather than copied.
- Private configuration stays private. A work or personal machine layers its own config on top of this repository
  without forking it.

## New Machine Setup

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
   mkdir -pv ~/code  # or wherever
   git clone git@gitlab.com:swanysimon/dotfiles.git ~/code/dotfiles
   cd ~/code/dotfiles
   ```

5. Personal machine only: select the personal config. The file is gitignored

   ```bash
   echo 'env = ["personal"]' > config/mise/miserc.local.toml
   ```

6. Private or work machine only: clone the private configuration, then link its mise config in. The link is gitignored,
   and mise loads it on top of this repository's config

   ```bash
   ln -s ~/path/to/private-dotfiles/mise.toml config/mise/mise.local.toml
   ```

7. Bootstrap. Arguments go to `mise bootstrap`, e.g. `--yes` to skip prompts

   ```bash
   ./bootstrap
   ```

8. Authenticate the GitHub CLI, then finish the steps that need it

   ```bash
   gh auth login
   mise bootstrap
   ```

9. Track the clone with jj, which bootstrap installed

   ```bash
   jj git init --colocate
   ```
