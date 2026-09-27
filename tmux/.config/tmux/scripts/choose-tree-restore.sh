#!/bin/bash

set -x  # Trace commands

# Check environment
echo "TMUX_LAST_JOINED_PANE=$TMUX_LAST_JOINED_PANE"
echo "TMUX_LAST_ORIG_WIN_INDEX=$TMUX_LAST_ORIG_WIN_INDEX"
echo "TMUX_LAST_ORIG_WIN_NAME=$TMUX_LAST_ORIG_WIN_NAME"

if [ -n "$TMUX_LAST_JOINED_PANE" ] && [ -n "$TMUX_LAST_ORIG_WIN_INDEX" ] && [ -n "$TMUX_LAST_ORIG_WIN_NAME" ]; then
  tmux display-message "Restoring to original window"
  tmux break-pane -t "$TMUX_LAST_JOINED_PANE" -d
  tmux move-window -s "$TMUX_LAST_JOINED_PANE" -t "$TMUX_LAST_ORIG_WIN_INDEX"
  tmux rename-window -t "$TMUX_LAST_ORIG_WIN_INDEX" "$TMUX_LAST_ORIG_WIN_NAME"
  tmux set-environment -gu TMUX_LAST_JOINED_PANE
  tmux set-environment -gu TMUX_LAST_ORIG_WIN_INDEX
  tmux set-environment -gu TMUX_LAST_ORIG_WIN_NAME
else
  tmux display-message "Fallback: restoring current pane"
  pane_id=$(tmux display-message -p "#{pane_id}")
  new_index=$(tmux list-windows | wc -l)
  tmux break-pane -t "$pane_id" -d
  tmux move-window -s "$pane_id" -t "$new_index"
  tmux rename-window -t "$new_index" "restored"
  tmux display-message "Restored pane to window $new_index (no metadata found)"
fi

