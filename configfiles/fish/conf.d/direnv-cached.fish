# Load `direnv hook fish` from a cache. fish reads conf.d in name order, so this
# runs before the fish-direnv plugin's halostatue_fish_direnv.fish, which skips
# its own `direnv hook` once __direnv_export_eval exists.
#
# The cache is named after the resolved binary path, which includes the version
# under Homebrew, so an upgrade creates a new one.
if status is-interactive; and set -l direnv (command -s direnv)
    set -l cache_dir $HOME/.cache
    set -q XDG_CACHE_HOME; and set cache_dir $XDG_CACHE_HOME
    set -l cache $cache_dir/fish/direnv-hook(path resolve $direnv | string replace -a / -).fish
    if not test -s $cache; or test $direnv -nt $cache
        mkdir -p $cache_dir/fish
        direnv hook fish >$cache.$fish_pid
        and mv -f $cache.$fish_pid $cache
    end
    test -s $cache; and source $cache
end
