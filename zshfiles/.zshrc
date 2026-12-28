# Drop duplicate PATH entries. zsh keeps the first occurrence, so precedence
# is preserved, and everything sourced below inherits the behaviour. Without
# this, macOS' path_helper, brew shellenv in common_sync/environment.bash and
# ~/.cargo/env each add entries the others already provided.
typeset -U path PATH

[ -d /opt/homebrew/bin ] && PATH="$PATH:/opt/homebrew/bin"
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

# Cache the output of `sheldon source`. Regenerate it when the config or lock
# file changes, or when a file is added to or removed from a sourced directory.
() {
    local dotfiles=$HOME/.dotfiles
    local cache=${XDG_CACHE_HOME:-$HOME/.cache}/sheldon/zsh.zsh
    local lock=${XDG_DATA_HOME:-$HOME/.local/share}/sheldon/plugins.lock
    local dep
    for dep in $dotfiles/zshfiles/sheldon/plugins.toml $lock \
        $dotfiles/bashfiles/common_{sync,defer} $dotfiles/zshfiles/{sync,defer}; do
        [[ -e $dep && $cache -nt $dep ]] && continue
        # sheldon is installed by mise, which is not active yet in a cold shell.
        local sheldon=${commands[sheldon]:-$HOME/.local/share/mise/shims/sheldon}
        mkdir -p ${cache:h}
        if $sheldon --config-dir $dotfiles/zshfiles/sheldon source >| $cache.$$; then
            mv -f $cache.$$ $cache
        else
            rm -f $cache.$$
        fi
        break
    done
    REPLY=$cache
}
[[ -r $REPLY ]] && source $REPLY

########################################
# zcompile
if [ ! -f "${HOME}/.zshrc.zwc" -o "${HOME}/.zshrc" -nt "${HOME}/.zshrc.zwc" ]; then
    zcompile "${HOME}/.zshrc"
fi
# The following lines have been added by Docker Desktop to enable Docker CLI completions.
fpath=($HOME/.docker/completions $fpath)
autoload -Uz compinit
# Scan fpath for new or insecure completion files once a day; use the dump as is
# otherwise. compinit leaves an up-to-date dump untouched, hence the touch.
() {
    local fresh=(~/.zcompdump(N.mh-24))
    if (( $#fresh )); then
        compinit -C
    else
        compinit && touch ~/.zcompdump
    fi
}

eval "$(starship init zsh)"

# pnpm global package bin dir (XDG-style, portable across macOS/Linux)
export PNPM_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
