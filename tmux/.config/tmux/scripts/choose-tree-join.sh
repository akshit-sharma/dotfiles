#!/bin/bash
target="$1"
direction="$2"  # -h or -v

# If no .pane is present, assume .0
if [[ ! "$target" =~ \.[0-9]+$ ]]; then
  target="${target}.0"
fi

# If prefixed with = (like =existing-csm:3), remove it
target="${target#=}"


# Get metadata from target before joining
pane_id=$(tmux display-message -p -t "$target" "#{pane_id}")
window_index=$(tmux display-message -p -t "$target" "#{window_index}")
window_name=$(tmux display-message -p -t "$target" "#{window_name}")

# Save metadata as global variables
resolved_pane=$(tmux display-message -p -t "$target" "#{pane_id}")
tmux set-environment -g TMUX_LAST_JOINED_PANE "$resolved_pane"

tmux set-environment -g TMUX_LAST_ORIG_WIN_INDEX "$window_index"
tmux set-environment -g TMUX_LAST_ORIG_WIN_NAME "$window_name"

# Perform the join
tmux join-pane "$direction" -s "$target"
