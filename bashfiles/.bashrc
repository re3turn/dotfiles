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

# After common_sync, which activates mise: starship is then on PATH as the real
# binary rather than the slower mise shim.
eval "$(starship init bash --print-full-init)"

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
