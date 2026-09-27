#!/usr/bin/env bash
# Fast git branch module for tmux status line (only shows when inside a git repo)

target_path="${1:-$PWD}"
if [[ -d "$target_path" ]]; then
    branch=$(git -C "$target_path" branch --show-current 2>/dev/null)
    if [[ -n "$branch" ]]; then
        if [[ ${#branch} -gt 18 ]]; then
            branch="${branch:0:15}..."
        fi
        echo "#[fg=#ca9ee6]  $branch #[fg=#737994]|"
    fi
fi
