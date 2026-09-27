# ~/.bashrc.d/110_tmux_status.sh
# Real-time command status reporting for tmux statusline indicators.

if [[ -n "$TMUX" ]]; then
    _tmux_cmd_socket="${TMUX%%,*}"
    _tmux_pane_id="${TMUX_PANE:-}"

    _tmux_cmd_preexec() {
        if [[ -n "$_tmux_cmd_socket" && -n "$_tmux_pane_id" ]]; then
            tmux -S "$_tmux_cmd_socket" set-option -p -t "$_tmux_pane_id" @cmd_status "running" 2>/dev/null
        else
            tmux set-option -p @cmd_status "running" 2>/dev/null
        fi
        return 0
    }

    _tmux_cmd_precmd() {
        local exit_code=$?
        if [[ -n "$_tmux_cmd_socket" && -n "$_tmux_pane_id" ]]; then
            if [[ $exit_code -eq 0 ]]; then
                tmux -S "$_tmux_cmd_socket" set-option -p -t "$_tmux_pane_id" @cmd_status "done" 2>/dev/null
                tmux -S "$_tmux_cmd_socket" set-option -p -u -t "$_tmux_pane_id" @cmd_exit_code 2>/dev/null
            else
                tmux -S "$_tmux_cmd_socket" set-option -p -t "$_tmux_pane_id" @cmd_status "error" 2>/dev/null
                tmux -S "$_tmux_cmd_socket" set-option -p -t "$_tmux_pane_id" @cmd_exit_code "$exit_code" 2>/dev/null
            fi
        else
            if [[ $exit_code -eq 0 ]]; then
                tmux set-option -p @cmd_status "done" 2>/dev/null
                tmux set-option -p -u @cmd_exit_code 2>/dev/null
            else
                tmux set-option -p @cmd_status "error" 2>/dev/null
                tmux set-option -p @cmd_exit_code "$exit_code" 2>/dev/null
            fi
        fi
    }

    # Set initial status for newly opened panes
    if [[ -n "$_tmux_cmd_socket" && -n "$_tmux_pane_id" ]]; then
        tmux -S "$_tmux_cmd_socket" set-option -p -t "$_tmux_pane_id" @cmd_status "done" 2>/dev/null
    else
        tmux set-option -p @cmd_status "done" 2>/dev/null
    fi

    # PS0 is expanded immediately after a command is read and before it is executed
    PS0='\[$(_tmux_cmd_preexec)\]'"$PS0"

    # Add precmd hook to PROMPT_COMMAND
    if [[ -z "$PROMPT_COMMAND" ]]; then
        PROMPT_COMMAND="_tmux_cmd_precmd"
    elif [[ "$PROMPT_COMMAND" != *"_tmux_cmd_precmd"* ]]; then
        PROMPT_COMMAND="_tmux_cmd_precmd; $PROMPT_COMMAND"
    fi
fi
