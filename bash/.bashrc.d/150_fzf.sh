# ~/.bashrc.d/150_fzf.sh
# Global FZF configuration with Vim-like keybindings

if command -v fzf &>/dev/null; then
    # Bindings:
    #   alt-g       -> Go to first match (top of the list)
    #   alt-G       -> Go to last match (bottom of the list)
    #   alt-u       -> Scroll up half a page
    #   alt-d       -> Scroll down half a page
    #   alt-p       -> Scroll preview window up
    #   alt-n       -> Scroll preview window down
    # Clean up any inherited invalid bindings from the environment (e.g. from tmux server)
    FZF_DEFAULT_OPTS="${FZF_DEFAULT_OPTS//alt-shift-g/alt-G}"
    # Prevent duplicate bindings when sourcing ~/.bashrc multiple times
    if [[ ! "$FZF_DEFAULT_OPTS" =~ "alt-G:last" ]]; then
        export FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS --bind='alt-g:first,alt-G:last,alt-u:half-page-up,alt-d:half-page-down,alt-p:preview-up,alt-n:preview-down'"
    fi
fi
