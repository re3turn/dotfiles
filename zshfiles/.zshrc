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
    # The files the cache sources, so that a deleted plugin is installed again.
    local -a sourced
    [[ -r $cache ]] && sourced=(${(M)${(f)"$(<$cache)"}:#*source \"*\"})
    sourced=(${${sourced#*source \"}%\"})
    for dep in $dotfiles/zshfiles/sheldon/plugins.toml $lock \
        $dotfiles/bashfiles/common_{sync,defer} $dotfiles/zshfiles/{sync,defer} $sourced; do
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
unset REPLY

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
        compinit && touch ~/.zcompdump && zcompile ~/.zcompdump
    fi
}

# Cache `starship init zsh` with the path of the real binary: mise is activated
# after the first prompt, so `starship` is still its slower shim here. The lock
# file changes when mise upgrades starship.
() {
    local cache=${XDG_CACHE_HOME:-$HOME/.cache}/starship/init.zsh
    local config=${XDG_CONFIG_HOME:-$HOME/.config}
    local bin init
    [[ -r $cache ]] && read -r bin < $cache
    bin=${bin#\# }
    # Keep using a working cache if the regeneration below fails.
    [[ -x $bin ]] && REPLY=$cache
    # A cached shim means `mise which` failed last time, so try again.
    if [[ ! -x $bin || $bin == */mise/shims/* || $config/mise/mise.lock -nt $cache || $config/starship.toml -nt $cache ]]; then
        bin=$(mise which starship 2> /dev/null) || bin=${commands[starship]}
        [[ -x $bin ]] || return
        # starship writes the path it finds on PATH, not the one it was run as.
        init=$(PATH=${bin:h}:$PATH $bin init zsh --print-full-init) || return
        mkdir -p ${cache:h}
        {
            print -r -- "# $bin"
            # Store PROMPT2's value instead of the command that computes it. Under
            # TERM=dumb that value would be an error message, so override it.
            print -rl -- ${${(f)init}:#PROMPT2=*}
            print -r -- "PROMPT2=${(qq)$(TERM=xterm-256color STARSHIP_SHELL=zsh $bin prompt --continuation)}"
        } >| $cache.$$ && mv -f $cache.$$ $cache
    fi
    REPLY=$cache
}
[[ -r $REPLY ]] && source $REPLY
# starship.toml has no right_format; skip the process it would spawn per prompt.
unset RPROMPT
