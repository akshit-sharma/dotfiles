# ~/.bashrc - Interactive Bash Configuration

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

# Source system-wide bash defaults if available
if [[ -f /etc/bashrc ]]; then
  source /etc/bashrc
elif [[ -f /etc/bash.bashrc ]]; then
  source /etc/bash.bashrc
fi

# Enable system bash completion if available
if ! shopt -oq posix; then
  if [[ -f /usr/share/bash-completion/bash_completion ]]; then
    source /usr/share/bash-completion/bash_completion
  elif [[ -f /etc/bash_completion ]]; then
    source /etc/bash_completion
  fi
fi

# Source modular user configurations from ~/.bashrc.d/
if [[ -d "$HOME/.bashrc.d" ]]; then
  for file in "$HOME/.bashrc.d"/[0-9][0-9][0-9]_*.sh; do
    if [[ -f "$file" ]]; then
      source "$file"
    fi
  done
  unset file
fi

# Source unversioned machine-specific config if present
if [[ -f "$HOME/.bashrc.local" ]]; then
  source "$HOME/.bashrc.local"
fi

# =============================================================================
# Auto-generated & Installed Tool Configurations
# (Installers such as nvm, cargo, pyenv, conda, sdkman append below)
# =============================================================================

