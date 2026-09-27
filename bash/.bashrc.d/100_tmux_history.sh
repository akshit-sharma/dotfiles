# ~/.bashrc.d/100_tmux_history.sh
# Directory-and-tab-specific bash history management for tmux windows.

if [[ -n "$TMUX" ]]; then
    # Ensure standard history variables are set inside tmux
    export HISTSIZE=10000
    export HISTFILESIZE=10000
    export HISTCONTROL=ignorespace:ignoredups:erasedups
    export HISTIGNORE='pass *'

    SESSION_NAME=$(tmux display-message -p '#S' 2>/dev/null)
    WINDOW_INDEX=$(tmux display-message -p '#I' 2>/dev/null)

    if [[ -n "$SESSION_NAME" && -n "$WINDOW_INDEX" ]]; then
        # Map window 1-5 to 1-5, and 6+ to n
        if [[ "$WINDOW_INDEX" -ge 1 && "$WINDOW_INDEX" -le 5 ]]; then
            SUFFIX="$WINDOW_INDEX"
        else
            SUFFIX="n"
        fi

        HIST_DIR="$HOME/.bash_history.d"
        mkdir -p "$HIST_DIR"
        export HISTFILE="${HIST_DIR}/${SESSION_NAME}.${SUFFIX}.sh"

        # Append to the history file and clear/re-read to ensure sync
        shopt -s histappend
        history -c
        history -r
    fi
fi
