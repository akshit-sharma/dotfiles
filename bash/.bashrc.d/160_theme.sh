# ~/.bashrc.d/160_theme.sh
# Theme management environment and aliases

# Source cached theme environment variables (BAT_THEME, DELTA_FEATURES, etc.)
if [[ -f "$HOME/.config/theme/env.sh" ]]; then
    source "$HOME/.config/theme/env.sh"
fi

# Convenient aliases (without cluttering t<tab>)
alias theme="theme-toggle"
alias toggle-theme="theme-toggle"

# Bash Autocompletion for theme-toggle, toggle-theme, and theme
_theme_toggle_completions() {
    local cur="${COMP_WORDS[COMP_CWORD]}"
    local commands="light dark system toggle cycle status"

    if [[ ${COMP_CWORD} -eq 1 ]]; then
        COMPREPLY=( $(compgen -W "${commands}" -- "${cur}") )
    fi
}

complete -F _theme_toggle_completions theme-toggle
complete -F _theme_toggle_completions toggle-theme
complete -F _theme_toggle_completions theme
