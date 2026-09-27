# ~/.bashrc - Clean modular entrypoint

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

# Source all modular scripts in ~/.bashrc.d/ in numeric order
if [[ -d "$HOME/.bashrc.d" ]]; then
  for file in "$HOME/.bashrc.d"/[0-9][0-9][0-9]_*.sh; do
    if [[ -f "$file" ]]; then
      source "$file"
    fi
  done
  unset file
fi
