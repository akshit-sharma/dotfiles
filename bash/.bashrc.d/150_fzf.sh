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

    # Global workspace history search helper (fh / hfind)
    fh() {
        local query="$*"
        local hist_root="$HOME/.cache/bash_history"
        local main_hist="$HOME/.bash_history"

        local files=()
        if [[ -d "$hist_root" ]]; then
            while IFS= read -r -d '' file; do
                files+=("$file")
            done < <(find "$hist_root" -type f -name "*.sh" -print0 2>/dev/null)
        fi
        [[ -f "$main_hist" ]] && files+=("$main_hist")
        [[ -f "$HISTFILE" ]] && files+=("$HISTFILE")

        if [[ ${#files[@]} -eq 0 ]]; then
            echo "No history files found."
            return 0
        fi

        local selected
        selected=$(
            awk '
            FNR == 1 {
                fname = FILENAME
                sub(".*/.cache/bash_history/", "", fname)
                sub(".*/", "", fname)
            }
            {
                if ($0 !~ /^#/) {
                    printf "[%s]\t%s\n", fname, $0
                }
            }' "${files[@]}" 2>/dev/null \
            | awk '!seen[$0]++' \
            | fzf --prompt="Global History Search > " \
                  --query="$query" \
                  --height=50% \
                  --reverse \
                  --tiebreak=index \
                  --delimiter='\t' \
                  --with-nth=1.. \
                  --preview='echo {}' \
                  --preview-window=down:3:wrap
        )

        if [[ -n "$selected" ]]; then
            local cmd
            cmd=$(echo "$selected" | cut -f2-)
            if [[ -n "$READLINE_LINE" ]]; then
                READLINE_LINE="$cmd"
                READLINE_POINT=${#cmd}
            else
                echo "$cmd"
            fi
        fi
    }

    alias hfind='fh'

    if [[ $- == *i* ]]; then
        bind -x '"\e\C-r": fh' 2>/dev/null || true
    fi
fi

