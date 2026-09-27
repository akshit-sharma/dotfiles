# ~/.bashrc.d/000_env.sh
# Core environment variables and standard XDG paths

export XDG_CONFIG_HOME="$HOME/.config"
export XDG_CACHE_HOME="$HOME/.cache"
export WORKON_HOME="$HOME/.virtualenvs"
export PROJECT_HOME="$HOME/Projects"
export VIRTUALENVWRAPPER_PYTHON=/usr/bin/python3

export NRF_HOME=/opt/nrf-command-line-tools
export ZEPHYR_BASE="$HOME/ncs/v3.3.0/zephyr"
export ZEPHYR_TOOLCHAIN_VARIANT=zephyr
export GNUARMEMB_TOOLCHAIN_PATH="$HOME/ncs/toolchains/7cbc0036f4"
export ZEPHYR_SDK_INSTALL_DIR="$GNUARMEMB_TOOLCHAIN_PATH/opt/zephyr-sdk"

export CLANGD_CACHE_PATH="$HOME/.cache/clangd"
export PYTHONPYCACHEPREFIX="$HOME/.cache/pycache"
export VCPKG_ROOT="$HOME/.local/share/vcpkg"

export SSH_AUTH_SOCK="${XDG_RUNTIME_DIR}/.ssh-agent.socket"

# Global History Configuration
export HISTCONTROL=ignorespace:ignoredups:erasedups
export HISTSIZE=10000
export HISTFILESIZE=10000
export HISTIGNORE='pass *'
