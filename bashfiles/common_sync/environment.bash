export PATH=${HOME}/.nix-profile/bin:${HOME}/.cargo/bin:${HOME}/.fzf/bin:${HOME}/.local/bin:$PATH

case ${OSTYPE} in
    darwin*)
        # if Mac OS
        # bash sets HOSTTYPE, zsh sets CPUTYPE
        MACHINE="${HOSTTYPE:-${CPUTYPE:-}}"
        if [ "${MACHINE}" = "arm64" ] || [ "${MACHINE}" = "aarch64" ]; then
            export HOMEBREW_PREFIX="/opt/homebrew"
            export HOMEBREW_CELLAR="/opt/homebrew/Cellar";
            export HOMEBREW_REPOSITORY="/opt/homebrew";
            export HOMEBREW_SHELLENV_PREFIX="/opt/homebrew";
            export PATH="/opt/homebrew/bin:/opt/homebrew/sbin${PATH+:$PATH}";
            export MANPATH="/opt/homebrew/share/man${MANPATH+:$MANPATH}";
            export INFOPATH="/opt/homebrew/share/info:${INFOPATH:-}";
            export HOMEBREW_OPT_DIR="${HOMEBREW_PREFIX}/opt"
        else
            export HOMEBREW_OPT_DIR="/usr/local/opt"
        fi

        PATH="${HOMEBREW_OPT_DIR}/coreutils/libexec/gnubin:$PATH"
        PATH="${HOMEBREW_OPT_DIR}/findutils/libexec/gnubin:$PATH"
        PATH="${HOMEBREW_OPT_DIR}/gnu-tar/libexec/gnubin:$PATH"
        PATH="${HOMEBREW_OPT_DIR}/gnu-sed/libexec/gnubin:$PATH"
        PATH="${HOMEBREW_OPT_DIR}/grep/libexec/gnubin:$PATH"
        PATH="${HOMEBREW_OPT_DIR}/gawk/libexec/gnubin:$PATH"

        MANPATH="${HOMEBREW_OPT_DIR}/coreutils/libexec/gnuman:$MANPATH"
        MANPATH="${HOMEBREW_OPT_DIR}/findutils/libexec/gnuman:$MANPATH"
        MANPATH="${HOMEBREW_OPT_DIR}/gnu-sed/libexec/gnuman:$MANPATH"
        MANPATH="${HOMEBREW_OPT_DIR}/gnu-tar/libexec/gnuman:$MANPATH"
        MANPATH="${HOMEBREW_OPT_DIR}/grep/libexec/gnuman:$MANPATH"
        MANPATH="${HOMEBREW_OPT_DIR}/gawk/libexec/gnuman:$MANPATH"
        ;;
    linux*)
        # if Linux OS
        export GOROOT="${HOME}/.go"
        export PATH=${GOROOT}/bin:${PATH}
        ;;
esac

# editor: mise provides nvim but is activated below, so look for its shim too
if command -v nvim > /dev/null 2>&1 || [ -x "${HOME}/.local/share/mise/shims/nvim" ]; then
    export EDITOR=nvim
else
    export EDITOR=vim
fi

# go
export GOPATH="${HOME}/go"
export GOBIN="${GOPATH}/bin"
export PATH=${GOPATH}/bin:${PATH}

# source-highlight
export LESSOPEN="| ${HOME}/.dotfiles/bashfiles/command/script/source-highlight/${OSTYPE}/lesspipej.sh %s"
export LESS="-j10 -R --no-init --quit-if-one-screen"

export IGNOREEOF=10

SHELL_LOCAL_DIR="${HOME}/.shell.local"
[ -d "${SHELL_LOCAL_DIR}" ] || mkdir -p "${SHELL_LOCAL_DIR}"
__source_shell_local() {
    # zsh aborts on a glob without matches unless null_glob is set
    [ -n "${ZSH_VERSION:-}" ] && setopt local_options null_glob
    for localShellFile in "${SHELL_LOCAL_DIR}"/*.sh; do
        [ -f "${localShellFile}" ] && source "${localShellFile}"
    done
}
__source_shell_local
unset -f __source_shell_local

# java: a temp dir agent sandboxes can write to (they allow /tmp/claude-*).
# After ~/.shell.local, which may set JAVA_TOOL_OPTIONS outright (fish shares
# those files, so they cannot append conditionally). /tmp is shared, so use it
# only when both levels are our own real directories.
JAVA_TMPDIR="/tmp/claude-${EUID}/java"
[ -d "$JAVA_TMPDIR" ] || (umask 077; mkdir -p "$JAVA_TMPDIR") 2>/dev/null
if [ ! -L "${JAVA_TMPDIR%/*}" ] && [ -O "${JAVA_TMPDIR%/*}" ] && [ ! -L "$JAVA_TMPDIR" ] && [ -O "$JAVA_TMPDIR" ]; then
    # In a background subshell: nothing below depends on it, so do not wait.
    (chmod 700 "${JAVA_TMPDIR%/*}" "$JAVA_TMPDIR" &)
    case " ${JAVA_TOOL_OPTIONS:-} " in
        *" -Djava.io.tmpdir="*) ;;
        *) export JAVA_TOOL_OPTIONS="-Djava.io.tmpdir=${JAVA_TMPDIR}${JAVA_TOOL_OPTIONS:+ $JAVA_TOOL_OPTIONS}" ;;
    esac
fi

# uv
export UV_EXCLUDE_NEWER="7 days"

# homebrew: verify bottle build provenance (GitHub Artifact Attestations)
export HOMEBREW_VERIFY_ATTESTATIONS=1

# Opt out of telemetry in tools that honor https://consoledonottrack.com
export DO_NOT_TRACK=1

# Claude Code: run its Bash tool in bash even when the login shell is zsh
if command -v bash > /dev/null 2>&1; then
    export CLAUDE_CODE_SHELL="$(command -v bash)"
fi

# pnpm global package bin dir (XDG-style, portable across macOS/Linux).
# Last on PATH: it also holds a pnpm, and the one mise pins must win.
export PNPM_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/pnpm"
case ":$PATH:" in
    *":$PNPM_HOME/bin:"*) ;;
    *) export PATH="$PATH:$PNPM_HOME/bin" ;;
esac

# mise: not in common_defer, which zsh runs only in shells that draw a prompt;
# the others need the tools as well.
# Must stay last so mise is the final thing that touches PATH.
if command -v mise > /dev/null 2>&1; then
    if [ -n "${ZSH_VERSION:-}" ] && [ -t 0 ] && [ -z "${ZSH_EXECUTION_STRING:-}" ] && command -v zsh-defer > /dev/null 2>&1; then
        # Activation is the slowest step, so run it once the prompt is up; the
        # shims cover commands typed before that. Only for shells that draw a
        # prompt: `zsh -i -c` never reaches the deferred part.
        # Queued twice to land behind everything else that is deferred: zsh-defer
        # handles pending input between tasks, so typing does not wait for mise.
        PATH="${HOME}/.local/share/mise/shims:${PATH}"
        zsh-defer -mp -c "zsh-defer -mp -c 'eval \"\$(mise activate zsh)\"'"
    elif [ -n "${ZSH_VERSION:-}" ]; then
        eval "$(mise activate zsh)"
    else
        eval "$(mise activate bash)"
    fi
fi
