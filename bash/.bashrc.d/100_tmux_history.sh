# ~/.bashrc.d/100_tmux_history.sh
# Dynamic Workspace & Tab-Specific Bash History Management

# Global history settings
export HISTSIZE=50000
export HISTFILESIZE=100000
export HISTCONTROL=ignorespace:ignoredups:erasedups
export HISTIGNORE='pass *:exit:clear'

# Append history immediately on execution
shopt -s histappend
if [[ "$PROMPT_COMMAND" != *"history -a"* ]]; then
    PROMPT_COMMAND="history -a${PROMPT_COMMAND:+; $PROMPT_COMMAND}"
fi

# Migration helper for legacy ~/.bash_history.d
_migrate_legacy_history() {
    local legacy_dir="$HOME/.bash_history.d"
    local new_root="$HOME/.cache/bash_history/workspaces"
    if [[ -d "$legacy_dir" ]]; then
        for legacy_file in "$legacy_dir"/*.sh; do
            [[ -f "$legacy_file" ]] || continue
            local base
            base=$(basename "$legacy_file")
            local session_name="${base%%.*}"
            local rest="${base#*.}"
            local target_dir="$new_root/$session_name"
            mkdir -p "$target_dir"
            if [[ ! -f "$target_dir/w${rest}" ]]; then
                cp "$legacy_file" "$target_dir/w${rest}" 2>/dev/null || true
            fi
        done
    fi
}
_migrate_legacy_history

# Context 1: Inside Tmux (Workspace + Window / Pane history)
if [[ -n "$TMUX" ]]; then
    SESSION_NAME=$(tmux display-message -p '#S' 2>/dev/null)
    WINDOW_INDEX=$(tmux display-message -p '#I' 2>/dev/null)
    WINDOW_NAME=$(tmux display-message -p '#W' 2>/dev/null)
    PANE_INDEX=$(tmux display-message -p '#P' 2>/dev/null)

    if [[ -n "$SESSION_NAME" ]]; then
        SAFE_SESSION=$(echo "$SESSION_NAME" | tr ' /' '__' | tr -cd '[:alnum:]_-')
        SAFE_WINDOW=$(echo "${WINDOW_NAME:-win}" | tr ' /' '__' | tr -cd '[:alnum:]_-')
        
        HIST_BASE_DIR="$HOME/.cache/bash_history/workspaces/$SAFE_SESSION"
        mkdir -p "$HIST_BASE_DIR"

        # Tab-level isolation by default, pane-level if TMUX_PANE_HISTORY=1
        if [[ "${TMUX_PANE_HISTORY:-0}" == "1" ]]; then
            HISTFILE="${HIST_BASE_DIR}/w${WINDOW_INDEX}_${SAFE_WINDOW}_p${PANE_INDEX}.sh"
        else
            HISTFILE="${HIST_BASE_DIR}/w${WINDOW_INDEX}_${SAFE_WINDOW}.sh"
        fi
        export HISTFILE

        history -c
        [[ -f "$HISTFILE" ]] && history -r
    fi

# Context 2: Outside Tmux (Directory / Workspace history)
else
    _update_dir_workspace_history() {
        local target_dir=""
        if command -v git &>/dev/null; then
            target_dir=$(git rev-parse --show-toplevel 2>/dev/null)
        fi
        target_dir="${target_dir:-$PWD}"
        
        local dir_slug
        dir_slug=$(echo "$target_dir" | tr '/' '_' | tr -cd '[:alnum:]_-')
        
        local hist_dir="$HOME/.cache/bash_history/dirs"
        mkdir -p "$hist_dir"
        
        local new_histfile="${hist_dir}/${dir_slug}.sh"
        
        if [[ "$HISTFILE" != "$new_histfile" ]]; then
            [[ -n "$HISTFILE" ]] && history -a
            export HISTFILE="$new_histfile"
            history -c
            [[ -f "$HISTFILE" ]] && history -r
        fi
    }

    _update_dir_workspace_history

    _workspace_pwd_hook() {
        if [[ "$PWD" != "${_LAST_WORKSPACE_PWD:-}" ]]; then
            _LAST_WORKSPACE_PWD="$PWD"
            _update_dir_workspace_history
        fi
    }

    if [[ "$PROMPT_COMMAND" != *"_workspace_pwd_hook"* ]]; then
        PROMPT_COMMAND="_workspace_pwd_hook${PROMPT_COMMAND:+; $PROMPT_COMMAND}"
    fi
fi

