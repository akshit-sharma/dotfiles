# ~/.bashrc.d/050_git_prompt.sh
# Adds a visual indicator to the bash prompt if the current git repo has unresolved merge conflicts.

_git_conflict_prompt() {
    # Check if we are inside a git repository
    if git rev-parse --is-inside-work-tree &>/dev/null; then
        # Check if git status has unmerged paths (unmerged conflict codes: DD, AU, UD, UA, DU, AA, UU)
        if git status --porcelain 2>/dev/null | grep -q '^DD\|^AU\|^UD\|^UA\|^DU\|^AA\|^UU'; then
            echo -ne " \033[1;37;41m CONFLICT \033[0m"
        fi
    fi
}

# Update prompt (PS1) to evaluate the conflict indicator on every enter keypress
PS1='\[\033[01;32m\]\u\[\033[00m\]:\[\033[01;34m\]\W\[\033[00m\]$( _git_conflict_prompt )\$ '
