# Cache dircolors per TERM: its output is empty for terminals the file omits.
__load_dircolors() {
    local src="${HOME}/.dircolors/dircolors.256dark"
    local cache="${XDG_CACHE_HOME:-$HOME/.cache}/dircolors/${TERM:-none}.sh"
    if [ ! -s "$cache" ] || [ "$src" -nt "$cache" ]; then
        command mkdir -p "${cache%/*}"
        dircolors -b "$src" > "$cache.$$" && command mv -f "$cache.$$" "$cache"
    fi
    [ -s "$cache" ] && . "$cache"
}
__load_dircolors
unset -f __load_dircolors

# fzf
export FZF_DEFAULT_COMMAND='rg --files --hidden --glob "!.git"'
export FZF_DEFAULT_OPTS="--height 80% --reverse --border"
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_CTRL_T_OPTS="--preview 'bat --style=numbers --color=always --line-range :500 {}'"
