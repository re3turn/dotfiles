[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

# lesspipej.sh lives in a directory named after this value, so drop any suffix
# such as "-gnu" or a version number.
case $OSTYPE in
    darwin*) OSTYPE=darwin ;;
    linux*) OSTYPE=linux ;;
esac
export OSTYPE

# Not sheldon: it keeps one data directory shared by all configs and removes
# plugins the current config does not list, and bash has no remote plugins.
for __dir in common_sync common_defer sync defer; do
    for __file in "$HOME/.dotfiles/bashfiles/$__dir"/*.bash; do
        . "$__file"
    done
done
unset __dir __file

# Cache `starship init bash`. After common_sync, which activates mise: starship is
# then on PATH as the real binary, whose path includes the version, so comparing
# it with the first line of the cache detects upgrades.
__starship_init() {
    local cache="${XDG_CACHE_HOME:-$HOME/.cache}/starship/init.bash"
    local config="${XDG_CONFIG_HOME:-$HOME/.config}/starship.toml"
    local bin cached='' init ps2
    bin=$(type -P starship) || return
    [ -r "$cache" ] && IFS= read -r cached < "$cache"
    if [ "$cached" != "# $bin" ] || [ "$bin" -nt "$cache" ] || [ "$config" -nt "$cache" ]; then
        init=$(starship init bash --print-full-init) || return
        # TERM=dumb would store an error message as the continuation prompt.
        ps2=$(TERM=xterm-256color STARSHIP_SHELL=bash starship prompt --continuation)
        command mkdir -p "${cache%/*}"
        {
            printf '# %s\n' "$bin"
            # Store PS2's value instead of the command that computes it. Leave the
            # start time empty, since it only times the shell's own startup, but
            # keep it set: starship's PS0 timer does not run while it is unset.
            printf '%s\n' "$init" | command grep -vE '^(PS2|STARSHIP_START_TIME)='
            printf 'STARSHIP_START_TIME=\nPS2=%q\n' "$ps2"
        } > "$cache.$$" && command mv -f "$cache.$$" "$cache"
    fi
    . "$cache"
}
__starship_init
unset -f __starship_init

# Drop duplicate PATH entries, keeping the first occurrence so precedence is
# preserved - what `typeset -U path` does in .zshrc and the loop at the end of
# fish's config.fish. bash has no built-in equivalent.
# Splitting on IFS=: only, so directories containing spaces survive intact.
# Must stay last: mise activate, reached through common_sync, is the
# final thing that touches PATH.
__dedup_path() {
    local IFS=: dir out=
    for dir in $PATH; do
        case ":$out:" in
            *":$dir:"*) ;;
            *) out="${out:+$out:}$dir" ;;
        esac
    done
    PATH=$out
}
__dedup_path
unset -f __dedup_path
