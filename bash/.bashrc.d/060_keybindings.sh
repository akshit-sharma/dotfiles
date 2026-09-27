# ~/.bashrc.d/060_keybindings.sh
# Interactive Readline Keybindings (Bash inside & outside tmux)

if [[ $- == *i* ]]; then
    # Alt-k / Alt-K -> Previous command in history (Up Arrow)
    bind '"\ek": previous-history' 2>/dev/null
    bind '"\eK": previous-history' 2>/dev/null
    bind '"\M-k": previous-history' 2>/dev/null
    bind '"\M-K": previous-history' 2>/dev/null

    # Alt-j / Alt-J -> Next command in history (Down Arrow)
    bind '"\ej": next-history' 2>/dev/null
    bind '"\eJ": next-history' 2>/dev/null
    bind '"\M-j": next-history' 2>/dev/null
    bind '"\M-J": next-history' 2>/dev/null
fi

