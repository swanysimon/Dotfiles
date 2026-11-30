set -U fish_greeting ""

fish_add_path \
    # intended for these dotfiles bin/ directory
    ~/.bin  \
    ~/.local/bin \
    /opt/homebrew/bin \
    /opt/homebrew/sbin \
    /opt/local/bin \
    /opt/local/sbin \
    /usr/local/bin \
    /usr/local/sbin

set_if_absent XDG_CACHE_HOME ~/.cache
set_if_absent XDG_CONFIG_HOME ~/.config
set_if_absent XDG_DATA_HOME ~/.local/share
set_if_absent CODEDIR ~/code

if test -r $XDG_DATA_HOME/fish/config.(hostname -s).fish
    source $XDG_DATA_HOME/fish/config.(hostname -s).fish
end

mkdir -p $CODEDIR


# >>> mise:activate >>> managed by mise — do not edit between markers
if status is-interactive
    mise activate fish | source
else
    mise activate fish --shims | source
end
# <<< mise:activate <<<


if status is-interactive
    set_if_absent EDITOR nvim
    set_if_absent LESS -FR -+X

    abbr edit $EDITOR
    abbr vi nvim
    abbr vim nvim

    abbr finagle $EDITOR ~/.finagle

    abbr less less -r

    abbr ls ls -hF
    abbr la ls -A
    abbr ll ls -l
    abbr lla ll -A

    abbr cp cp -vi
    abbr mv mv -vi
    abbr rm rm -vi
    abbr mkdir mkdir -pv

    abbr g git

    abbr code cd $CODEDIR
end

if type -p rustup &>/dev/null
    fish_add_path --append ~/.cargo/bin
end

if type -p colima &>/dev/null
    set_if_absent DOCKER_HOST unix://$XDG_CONFIG_HOME/colima/docker.sock
end

if test -r $XDG_CONFIG_HOME/ripgrep/ripgreprc
    set_if_absent RIPGREP_CONFIG_PATH $XDG_CONFIG_HOME/ripgrep/ripgreprc
end

if type -p pspg &>/dev/null
    set_if_absent PSQL_PAGER pspg
end
