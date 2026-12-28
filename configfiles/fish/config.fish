set FISH_ROOT ~/.config/fish

source $FISH_ROOT/setting/environment.fish
source $FISH_ROOT/setting/command.fish
source $FISH_ROOT/setting/abbreviations.fish
source $FISH_ROOT/setting/keybind.fish

for filePath in $FISH_ROOT/setting/local/*.fish
    source $filePath
end

set -l cache_dir $HOME/.cache
set -q XDG_CACHE_HOME; and set cache_dir $XDG_CACHE_HOME

# Cache dircolors per TERM: its output is empty for terminals the file omits.
set -l dircolors_src ~/.dircolors/dircolors.256dark
set -l dircolors_cache $cache_dir/dircolors/$TERM.csh
if not test -s $dircolors_cache; or test $dircolors_src -nt $dircolors_cache
    mkdir -p $cache_dir/dircolors
    dircolors -c $dircolors_src >$dircolors_cache.$fish_pid
    and command mv -f $dircolors_cache.$fish_pid $dircolors_cache
end
test -s $dircolors_cache; and source $dircolors_cache

# Cache `starship init fish`. mise is active by now, so starship resolves to the
# real binary, whose path includes the version: comparing it with the first line
# of the cache detects upgrades.
if set -l starship (command -s starship)
    set -l starship_cache $cache_dir/starship/init.fish
    set -l cached
    test -r $starship_cache; and read cached <$starship_cache
    if test "$cached" != "# $starship"; or test $starship -nt $starship_cache
        mkdir -p $cache_dir/starship
        begin
            echo "# $starship"
            starship init fish --print-full-init
        end >$starship_cache.$fish_pid
        and command mv -f $starship_cache.$fish_pid $starship_cache
    end
    test -r $starship_cache; and source $starship_cache
end
# starship.toml has no right_format; skip the process it would spawn per prompt.
function fish_right_prompt
end

# Drop duplicate PATH entries, keeping the first occurrence so precedence is
# preserved - the same thing `typeset -U path` does in .zshrc. fish has no
# built-in equivalent, and ~/.shell.local/*.sh appends unconditionally, so a
# fish started from inside another shell would re-append what it inherited.
# Must stay last: mise activate (via setting/command.fish) is the final thing
# that touches PATH.
set -l __uniq_path
for __p in $PATH
    contains -- $__p $__uniq_path; or set -a __uniq_path $__p
end
set -gx PATH $__uniq_path
