####
# This should be a general purpose Brewfile to be used across all machines. If
# a package is truly undesirable on a work machine, it should be moved into the
# block at the bottom of this file.
#
# In general, a global ~/.Brewfile should be configured and the following lines
# added to the top of the file to correctly incorporpate the packages in this
# file. Unfortunately $CODEDIR does not propagate to whatever shell homebrew
# executes with
#
# ```ruby
# ENV["BREW_MACHINE"] = "work"
# instance_eval File.read(ENV["HOME"] + "/code/dotfiles/Brewfile")
# ```
####

# my stuff
tap "swanysimon/tap", trusted: true

# general tools
brew "fontconfig"
brew "mas"
cask "claude"
cask "epk/epk/font-sf-mono-nerd-font", trusted: true
cask "ghostty"
cask "hammerspoon"
cask "logi-options+"
cask "slack"
mas "AdGuard for Safari", id: 1440147259
mas "Instapaper", id: 288545208
mas "Keynote", id: 361285480
mas "Numbers", id: 361304891
mas "Pages", id: 361309726
mas "SocialFocus: Hide Distractions", id: 1661093205

# password manager
brew "proton-pass-cli"
cask "proton-pass"
mas "Proton Pass for Safari", id: 6502835663

# core command line utilities
brew "bat"
brew "coreutils"
brew "fish"
brew "fzf"
brew "git"
brew "git-delta"
brew "gpg"
brew "imagemagick"
brew "jq"
brew "jujutsu"
brew "less"  # default MacOS pager missing some flags I want in my git pager
brew "mdlint"
brew "ripgrep"
brew "tree"
brew "tree-sitter-cli"
brew "uv"
brew "vscode-langservers-extracted"
brew "watch"
brew "yaml-language-server"
brew "yq"
brew "zellij"
cask "claude-code"

# dependencies that manage other dependencies; `mise run setup` does the post-install work
brew "gh"
brew "mise-bin"
brew "neovim"
brew "pi-coding-agent"

# only for personal machine
if ENV["BREW_MACHINE"] == "personal" then
  cask "proton-mail-bridge"
  cask "protonvpn"
  cask "signal"
  cask "transmission"
  cask "vlc"
  cask "whatsapp"
  cask "xld"

  # programming specific to personal machines
  brew "rust-analyzer"
  brew "rustup"
  cask "rustrover"
  cask "webstorm"

  # atreus keyboard configuration
  cask "chrysalis"
end
