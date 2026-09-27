# ~/.bashrc.d/030_lazy_loaders.sh
# Lazy loading and autocompletion hooks for toolchains (NVM, Virtualenvwrapper, LuaRocks, GCloud, TWK)

# Virtualenvwrapper lazy loader
if [[ -f "$HOME/.local/bin/virtualenvwrapper_lazy.sh" ]]; then
    source "$HOME/.local/bin/virtualenvwrapper_lazy.sh"
fi

# NVM init
if [[ -f "/usr/share/nvm/init-nvm.sh" ]]; then
    source "/usr/share/nvm/init-nvm.sh"
fi

# LuaRocks binary path
if command -v luarocks &>/dev/null; then
    eval "$(luarocks path --bin 2>/dev/null)"
fi

# Google Cloud SDK
if [[ -f "$HOME/Softwares/google-cloud-sdk/path.bash.inc" ]]; then
    source "$HOME/Softwares/google-cloud-sdk/path.bash.inc"
fi
if [[ -f "$HOME/Softwares/google-cloud-sdk/completion.bash.inc" ]]; then
    source "$HOME/Softwares/google-cloud-sdk/completion.bash.inc"
fi

# Autocompletion for twk / tmux_workon
_twk_complete() {
    local cur_word="${COMP_WORDS[COMP_CWORD]}"
    local prev_word="${COMP_WORDS[COMP_CWORD-1]}"

    local venvs=""
    if [[ -d "$HOME/.virtualenvs" ]]; then
        venvs=$(ls "$HOME/.virtualenvs" 2>/dev/null)
    fi

    if [[ "$prev_word" == "-e" ]]; then
        COMPREPLY=($(compgen -W "$venvs" -- "$cur_word"))
    elif [[ "$prev_word" == "-w" ]]; then
        COMPREPLY=($(compgen -o plusdirs -d -- "$cur_word"))
    fi
}

complete -F _twk_complete twk
complete -F _twk_complete tmux_workon
complete -F _twk_complete tmux-work
