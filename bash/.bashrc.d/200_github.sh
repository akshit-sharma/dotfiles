# ~/.bashrc.d/200_github.sh
# GitHub CLI (gh) helpers & fzf integrations with autocomplete and inline help.

if command -v gh &>/dev/null; then

    # Tell gh to open Neovim and force markdown syntax highlighting for issue/PR editing
    export GH_EDITOR="nvim -c 'set filetype=markdown'"

    # Dynamically detect terminal theme (Light vs Dark) and configure GLAMOUR_STYLE
    _detect_glamour_style() {
        # If user explicitly set GLAMOUR_STYLE to light or dark, honor it
        if [[ -n "$GLAMOUR_STYLE" && "$GLAMOUR_STYLE" != "auto" ]]; then
            export GLAMOUR_STYLE
            return
        fi

        # 1. Check WezTerm config if present
        local wez_conf="$HOME/.config/wezterm/wezterm.lua"
        if [[ -f "$wez_conf" ]]; then
            local active_scheme
            active_scheme=$(grep -E '^\s*color_scheme\s*=' "$wez_conf" 2>/dev/null | tail -n 1 | sed -E 's/.*"([^"]+)".*/\1/')
            case "$active_scheme" in
                *Latte*|*Light*|*Dawn*|*Day*|*SolarizedLight*|*latte*|*light*)
                    export GLAMOUR_STYLE="light"
                    return
                    ;;
                *Mocha*|*Macchiato*|*Frappe*|*Dark*|*Dracula*|*Night*|*Moon*|*mocha*|*dark*)
                    export GLAMOUR_STYLE="dark"
                    return
                    ;;
            esac
        fi

        # 2. Check system desktop theme
        if command -v gsettings &>/dev/null; then
            local sys_theme
            sys_theme=$(gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null)
            if [[ "$sys_theme" == *"'prefer-light'"* ]]; then
                export GLAMOUR_STYLE="light"
                return
            elif [[ "$sys_theme" == *"'prefer-dark'"* ]]; then
                export GLAMOUR_STYLE="dark"
                return
            fi
        fi

        # 3. Check COLORFGBG environment variable
        if [[ "$COLORFGBG" == *";15" || "$COLORFGBG" == *";7" ]]; then
            export GLAMOUR_STYLE="light"
            return
        elif [[ "$COLORFGBG" == *";0" ]]; then
            export GLAMOUR_STYLE="dark"
            return
        fi

        # Default fallback based on common light themes
        export GLAMOUR_STYLE="light"
    }

    _detect_glamour_style

    # 1. Print help text for github commands
    gh-help() {
        echo -e "\033[1;36mGitHub Command Line Helpers\033[0m"
        echo -e "==========================="
        echo -e "Type \033[1;32mgh-issue\033[0m, \033[1;32mgh-pr\033[0m, \033[1;32mgh-milestone\033[0m, or \033[1;32mgh-project\033[0m and press \033[1;33m[Tab]\033[0m to see subcommands."
        echo ""
        echo -e "\033[1;34mgh-issue [subcommand]\033[0m"
        echo -e "  \033[1;32m(no args)\033[0m    Runs interactive fuzzy issue browser (using fzf)"
        echo -e "  \033[1;32mlist\033[0m         Lists open issues"
        echo -e "  \033[1;32mview <id>\033[0m    Views issue details and comments"
        echo -e "  \033[1;32mcreate\033[0m       Creates a new issue"
        echo -e "  \033[1;32mcomment <id>\033[0m Adds a comment to issue <id>"
        echo -e "  \033[1;32medit <id>\033[0m    Edits issue <id> metadata/body"
        echo -e "  \033[1;32mdevelop <id>\033[0m Creates/checks out a linked branch for issue <id>"
        echo -e "  \033[1;32mclose <id>\033[0m   Closes issue <id>"
        echo -e "  \033[1;32mreopen <id>\033[0m  Reopens issue <id>"
        echo -e "  \033[1;32m<id>\033[0m         Shortcut to view issue <id>"
        echo ""
        echo -e "\033[1;34mgh-commit [options] [message]\033[0m"
        echo -e "  \033[1;32m(no args)\033[0m    Fuzzy-selects issue to link and commits"
        echo -e "  \033[1;32m-c, -f, --close <id>\033[0m Links & closes issue when merged (Fixes #<id>)"
        echo -e "  \033[1;32m-t, --track <id>\033[0m     Links & tracks issue without closing (Ref #<id>)"
        echo ""
        echo -e "\033[1;34mgh-pr [subcommand]\033[0m"
        echo -e "  \033[1;32m(no args)\033[0m    Runs interactive fuzzy PR checkout browser"
        echo -e "  \033[1;32mlist\033[0m         Lists open pull requests"
        echo -e "  \033[1;32mview <id>\033[0m    Views PR details"
        echo -e "  \033[1;32mcreate\033[0m       Creates a PR with linked issues"
        echo -e "  \033[1;32mcheckout <id>\033[0m  Checks out a PR's branch"
        echo -e "  \033[1;32m<id>\033[0m         Shortcut to view PR <id>"
        echo ""
        echo -e "\033[1;34mgh-milestone [subcommand]\033[0m"
        echo -e "  \033[1;32mlist\033[0m         Lists milestones in the current repository"
        echo -e "  \033[1;32mview <id>\033[0m    Views milestone details and associated issues"
        echo -e "  \033[1;32mcreate <title> [desc] [due]\033[0m Creates a milestone"
        echo -e "  \033[1;32mclose <id>\033[0m   Closes milestone <id>"
        echo -e "  \033[1;32mreopen <id>\033[0m  Reopens milestone <id>"
        echo -e "  \033[1;32mdelete <id>\033[0m  Deletes milestone <id>"
        echo ""
        echo -e "\033[1;34mgh-project [subcommand]\033[0m"
        echo -e "  \033[1;32mlist\033[0m         Lists projects for the current repository owner"
        echo -e "  \033[1;32mview <id>\033[0m    Views project details"
        echo -e "  \033[1;32mcreate <title>\033[0m Creates a new project"
    }

    # 2. Main issue helper command
    gh-issue() {
        _detect_glamour_style
        local cmd="${1:-}"
        case "$cmd" in
            -h|--help)
                echo -e "\033[1;34mUsage:\033[0m gh-issue [subcommand]"
                echo ""
                echo -e "Subcommands:"
                echo -e "  \033[1;32m(no args)\033[0m    Runs interactive fuzzy issue browser (using fzf)"
                echo -e "  \033[1;32mlist\033[0m         Lists open issues"
                echo -e "  \033[1;32mview <id>\033[0m    Views issue details and comments"
                echo -e "  \033[1;32mcreate\033[0m       Creates a new issue"
                echo -e "  \033[1;32mcomment <id>\033[0m Adds a comment to issue <id>"
                echo -e "  \033[1;32medit <id>\033[0m    Edits issue <id> metadata/body"
                echo -e "  \033[1;32mdevelop <id>\033[0m Creates/checks out a linked branch for issue <id>"
                echo -e "  \033[1;32mclose <id>\033[0m   Closes issue <id>"
                echo -e "  \033[1;32mreopen <id>\033[0m  Reopens issue <id>"
                echo -e "  \033[1;32m<id>\033[0m         Shortcut to view issue <id>"
                return 0
                ;;
            list)
                shift
                gh issue list "$@"
                ;;
            view)
                shift
                if [[ -z "$1" ]]; then
                    echo "Usage: gh-issue view <issue-number>"
                else
                    gh issue view "$@"
                fi
                ;;
            create)
                shift
                if [[ -z "$1" ]]; then
                    echo "Usage: gh-issue create \"Title\" [\"Description\"]"
                else
                    gh issue create --title "$1" --body "${2:-}"
                fi
                ;;
            develop|start|branch)
                shift
                if [[ -z "$1" ]]; then
                    echo "Usage: gh-issue develop <issue-number> [branch-name]"
                else
                    local iss="$1"
                    local bname="${2:-}"
                    if [[ -n "$bname" ]]; then
                        gh issue develop "$iss" --name "$bname" --checkout
                    else
                        gh issue develop "$iss" --checkout
                    fi
                fi
                ;;
            comment)
                shift
                if [[ -z "$1" ]]; then
                    echo "Usage: gh-issue comment <issue-number>"
                else
                    # By default, gh CLI opens the configured text editor for the comment body
                    gh issue comment "$@"
                fi
                ;;
            edit)
                shift
                if [[ -z "$1" ]]; then
                    echo "Usage: gh-issue edit <issue-number>"
                else
                    # Opens interactive metadata editor (title, body, labels, etc.)
                    gh issue edit "$@"
                fi
                ;;
            close)
                shift
                if [[ -z "$1" ]]; then
                    echo "Usage: gh-issue close <issue-number>"
                else
                    gh issue close "$@"
                fi
                ;;
            reopen)
                shift
                if [[ -z "$1" ]]; then
                    echo "Usage: gh-issue reopen <issue-number>"
                else
                    gh issue reopen "$@"
                fi
                ;;
            interactive)
                shift
                _gh_issue_interactive "$@"
                ;;
            "")
                _gh_issue_interactive
                ;;
            * )
                # If first arg is a number, view it!
                if [[ "$cmd" =~ ^[0-9]+$ ]]; then
                    gh issue view "$@"
                else
                    echo "Unknown subcommand: $cmd"
                    echo "Type 'gh-help' for usage."
                fi
                ;;
        esac
    }

    # Helper function for interactive issue search
    _gh_issue_interactive() {
        _detect_glamour_style
        if command -v fzf &>/dev/null; then
            local issue=$(gh issue list --limit 100 "$@" | fzf \
                --header "Select an Issue to View (Ctrl+C to exit)" \
                --preview "GLAMOUR_STYLE=$GLAMOUR_STYLE gh issue view {1}" \
                --preview-window="right:60%:wrap")
            if [[ -n "$issue" ]]; then
                local issue_num=$(echo "$issue" | awk '{print $1}')
                gh issue view "$issue_num" --comments
            fi
        else
            gh issue list "$@"
        fi
    }

    # 3. Commit helper to link issues to git commits
    gh-commit() {
        _detect_glamour_style
        if ! git rev-parse --is-inside-work-tree &>/dev/null; then
            echo "Error: Not inside a git repository."
            return 1
        fi

        # Help check
        for arg in "$@"; do
            if [[ "$arg" == "-h" || "$arg" == "--help" ]]; then
                echo -e "\033[1;34mUsage:\033[0m gh-commit [options] [message]"
                echo ""
                echo -e "Options:"
                echo -e "  \033[1;32m-c, --close, -f, --fix <id>\033[0m   Link and close issue <id> when merged (Fixes #<id>)"
                echo -e "  \033[1;32m-t, --track, --ref <id>\033[0m       Link and track issue <id> without closing (Ref #<id>)"
                echo -e "  \033[1;32m-i, --issue <id>\033[0m               Associate with issue <id> (uses default close/track mode)"
                echo -e "  \033[1;32m-m, --message <msg>\033[0m           Commit message"
                echo -e "  \033[1;32m-h, --help\033[0m                    Show this help message"
                echo ""
                echo -e "If no message is provided, you will be prompted for one."
                echo -e "If no issue is specified, you can select one interactively using fzf."
                return 0
            fi
        done

        # Staged changes check
        if git diff --cached --quiet; then
            if ! git diff --quiet || [[ -n "$(git status --porcelain 2>/dev/null)" ]]; then
                echo -e "\033[1;31mError:\033[0m No changes staged for commit."
                echo -e "Use \033[1;32mgit add <file>\033[0m to stage your changes first."
            else
                echo -e "\033[1;33mWorking tree clean.\033[0m Nothing to commit."
            fi
            return 1
        fi

        local mode="fix"
        local issue_num=""
        local message=""

        while [[ $# -gt 0 ]]; do
            case "$1" in
                -c|--close|-f|--fix|--resolve|--resolves)
                    mode="fix"
                    if [[ -n "${2:-}" && "$2" =~ ^[0-9]+$ ]]; then
                        issue_num="$2"
                        shift 2
                    else
                        shift
                    fi
                    ;;
                -t|--track|-w|--wip|--ref)
                    mode="ref"
                    if [[ -n "${2:-}" && "$2" =~ ^[0-9]+$ ]]; then
                        issue_num="$2"
                        shift 2
                    else
                        shift
                    fi
                    ;;
                -i|--issue)
                    if [[ -n "${2:-}" && "$2" =~ ^[0-9]+$ ]]; then
                        issue_num="$2"
                        shift 2
                    else
                        shift
                    fi
                    ;;
                -m|--message)
                    message="$2"
                    shift 2
                    ;;
                *)
                    if [[ -z "$message" ]]; then
                        message="$1"
                    else
                        message="$message $1"
                    fi
                    shift
                    ;;
            esac
        done

        # Check if current branch hints at an issue number
        local branch_issue=""
        local curr_branch
        curr_branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
        if [[ "$curr_branch" =~ ([0-9]+) ]]; then
            branch_issue="${BASH_REMATCH[1]}"
        fi

        # If issue number not explicitly provided, prompt or use fzf
        if [[ -z "$issue_num" ]]; then
            if command -v fzf &>/dev/null; then
                local fzf_hdr="Select Issue to link (ESC to skip issue linking)"
                if [[ -n "$branch_issue" ]]; then
                    fzf_hdr="Select Issue (Branch suggests #$branch_issue | ESC to skip)"
                fi
                local selected
                selected=$(gh issue list --limit 100 2>/dev/null | fzf \
                    --header "$fzf_hdr" \
                    --preview "GLAMOUR_STYLE=$GLAMOUR_STYLE gh issue view {1}" \
                    --preview-window="right:60%:wrap")
                if [[ -n "$selected" ]]; then
                    issue_num=$(echo "$selected" | awk '{print $1}')
                elif [[ -n "$branch_issue" ]]; then
                    read -r -p "Link to branch issue #$branch_issue? [Y/n/skip]: " ans
                    if [[ "$ans" =~ ^[Yy] || -z "$ans" ]]; then
                        issue_num="$branch_issue"
                    fi
                fi
            elif [[ -n "$branch_issue" ]]; then
                read -r -p "Link to branch issue #$branch_issue? [Y/n/skip]: " ans
                if [[ "$ans" =~ ^[Yy] || -z "$ans" ]]; then
                    issue_num="$branch_issue"
                fi
            fi
        fi

        # Format issue reference tag
        local link_str=""
        if [[ -n "$issue_num" ]]; then
            if [[ "$mode" == "ref" ]]; then
                link_str="Ref #$issue_num"
            else
                link_str="Fixes #$issue_num"
            fi
        fi

        # If commit message is empty, prompt for it
        if [[ -z "$message" ]]; then
            echo -e "\033[1;36mLinking:\033[0m ${link_str:-None}"
            read -r -p "Commit message: " message
            if [[ -z "$message" ]]; then
                echo "Aborted: Empty commit message."
                return 1
            fi
        fi

        local full_msg="$message"
        if [[ -n "$link_str" && "$full_msg" != *"$issue_num"* ]]; then
            full_msg="$message ($link_str)"
        fi

        echo -e "\033[1;32m[git commit]\033[0m $full_msg"
        git commit -m "$full_msg"
    }

    # 4. Main PR helper command
    gh-pr() {
        _detect_glamour_style
        local cmd="${1:-}"
        case "$cmd" in
            -h|--help)
                echo -e "\033[1;34mUsage:\033[0m gh-pr [subcommand]"
                echo ""
                echo -e "Subcommands:"
                echo -e "  \033[1;32m(no args)\033[0m    Runs interactive fuzzy PR checkout browser"
                echo -e "  \033[1;32mlist\033[0m         Lists open pull requests"
                echo -e "  \033[1;32mview <id>\033[0m    Views PR details"
                echo -e "  \033[1;32mcreate\033[0m       Creates a PR with linked issues"
                echo -e "  \033[1;32mcheckout <id>\033[0m  Checks out a PR's branch"
                echo -e "  \033[1;32m<id>\033[0m         Shortcut to view PR <id>"
                return 0
                ;;
            list)
                shift
                gh pr list "$@"
                ;;
            view)
                shift
                if [[ -z "$1" ]]; then
                    echo "Usage: gh-pr view <pr-number>"
                else
                    gh pr view "$@"
                fi
                ;;
            create)
                shift
                # If fzf available and user didn't specify --body, offer to link issues
                local extra_args=("$@")
                if [[ "$*" != *"--body"* && "$*" != *"-b "* ]] && command -v fzf &>/dev/null; then
                    local sel_issue
                    sel_issue=$(gh issue list --limit 100 2>/dev/null | fzf \
                        --header "Link an Issue to this PR (ESC to skip)" \
                        --preview "GLAMOUR_STYLE=$GLAMOUR_STYLE gh issue view {1}" \
                        --preview-window="right:60%:wrap")
                    if [[ -n "$sel_issue" ]]; then
                        local inum
                        inum=$(echo "$sel_issue" | awk '{print $1}')
                        echo -e "\033[1;32mLinked issue #$inum to PR description\033[0m"
                        extra_args+=(--body "Closes #$inum")
                    fi
                fi
                gh pr create "${extra_args[@]}"
                ;;
            checkout)
                shift
                if [[ -z "$1" ]]; then
                    echo "Usage: gh-pr checkout <pr-number>"
                else
                    gh pr checkout "$@"
                fi
                ;;
            interactive)
                shift
                _gh_pr_interactive "$@"
                ;;
            "")
                _gh_pr_interactive
                ;;
            *)
                # If first arg is a number, view it!
                if [[ "$cmd" =~ ^[0-9]+$ ]]; then
                    gh pr view "$@"
                else
                    echo "Unknown subcommand: $cmd"
                    echo "Type 'gh-help' for usage."
                fi
                ;;
        esac
    }

    # Helper function for interactive PR search
    _gh_pr_interactive() {
        _detect_glamour_style
        if command -v fzf &>/dev/null; then
            local pr=$(gh pr list --limit 100 "$@" | fzf \
                --header "Select a PR to Checkout (Ctrl+C to exit)" \
                --preview "GLAMOUR_STYLE=$GLAMOUR_STYLE gh pr view {1}" \
                --preview-window="right:60%:wrap")
            if [[ -n "$pr" ]]; then
                local pr_num=$(echo "$pr" | awk '{print $1}')
                gh pr checkout "$pr_num"
            fi
        else
            gh pr list "$@"
        fi
    }

    # 5. Milestone helper command
    gh-milestone() {
        _detect_glamour_style
        local cmd="${1:-}"
        case "$cmd" in
            -h|--help)
                echo -e "\033[1;34mUsage:\033[0m gh-milestone [subcommand]"
                echo ""
                echo -e "Subcommands:"
                echo -e "  \033[1;32mlist\033[0m         Lists milestones in the current repository"
                echo -e "  \033[1;32mview <id>\033[0m    Views milestone details and associated issues"
                echo -e "  \033[1;32mcreate <title> [desc] [due]\033[0m Creates a milestone"
                echo -e "  \033[1;32mclose <id>\033[0m   Closes milestone <id>"
                echo -e "  \033[1;32mreopen <id>\033[0m  Reopens milestone <id>"
                echo -e "  \033[1;32mdelete <id>\033[0m  Deletes milestone <id>"
                return 0
                ;;
            list)
                shift
                # List open milestones by default. Accept other gh api options (e.g. -F state=all)
                gh api repos/:owner/:repo/milestones "$@" --jq '.[] | "\(.number)\t\(.title)\t\(.state)\t\(.due_on // "no due date")"' 2>/dev/null | column -t -s $'\t'
                ;;
            create)
                shift
                if [[ -z "$1" ]]; then
                    echo "Usage: gh-milestone create \"Title\" [\"Description\"] [\"Due Date (YYYY-MM-DD)\"]"
                else
                    local title="$1"
                    local body="${2:-}"
                    local due="${3:-}"
                    local params=(-f title="$title")
                    if [[ -n "$body" ]]; then
                        params+=(-f description="$body")
                    fi
                    if [[ -n "$due" ]]; then
                        if [[ ! "$due" =~ T ]]; then
                            due="${due}T23:59:59Z"
                        fi
                        params+=(-f due_on="$due")
                    fi
                    gh api --method POST repos/:owner/:repo/milestones "${params[@]}" --jq '"Created milestone #\(.number): \(.title)"'
                fi
                ;;
            close)
                shift
                if [[ -z "$1" ]]; then
                    echo "Usage: gh-milestone close <milestone-number>"
                else
                    gh api --method PATCH repos/:owner/:repo/milestones/"$1" -f state=closed --jq '"Closed milestone #\(.number): \(.title)"'
                fi
                ;;
            reopen)
                shift
                if [[ -z "$1" ]]; then
                    echo "Usage: gh-milestone reopen <milestone-number>"
                else
                    gh api --method PATCH repos/:owner/:repo/milestones/"$1" -f state=open --jq '"Reopened milestone #\(.number): \(.title)"'
                fi
                ;;
            delete)
                shift
                if [[ -z "$1" ]]; then
                    echo "Usage: gh-milestone delete <milestone-number>"
                else
                    gh api --method DELETE repos/:owner/:repo/milestones/"$1" && echo "Deleted milestone #$1"
                fi
                ;;
            view)
                shift
                if [[ -z "$1" ]]; then
                    echo "Usage: gh-milestone view <milestone-number>"
                else
                    local ms
                    ms=$(gh api repos/:owner/:repo/milestones/"$1")
                    local title
                    title=$(echo "$ms" | jq -r '.title')
                    local state
                    state=$(echo "$ms" | jq -r '.state')
                    local desc
                    desc=$(echo "$ms" | jq -r '.description // ""')
                    local due
                    due=$(echo "$ms" | jq -r '.due_on // "no due date"')
                    
                    echo -e "\033[1;36mMilestone #$1: $title\033[0m [\033[1;32m$state\033[0m]"
                    echo -e "Due: $due"
                    if [[ -n "$desc" ]]; then
                        echo -e "\n$desc"
                    fi
                    echo -e "\n\033[1;34mAssociated Issues:\033[0m"
                    gh issue list --milestone "$title"
                fi
                ;;
            *)
                echo "Unknown subcommand: $cmd"
                echo "Type 'gh-help' for usage."
                ;;
        esac
    }

    # 5. Project helper command
    gh-project() {
        _detect_glamour_style
        local cmd="${1:-}"
        case "$cmd" in
            -h|--help)
                echo -e "\033[1;34mUsage:\033[0m gh-project [subcommand]"
                echo ""
                echo -e "Subcommands:"
                echo -e "  \033[1;32mlist\033[0m         Lists projects for the current repository owner"
                echo -e "  \033[1;32mview <id>\033[0m    Views project details"
                echo -e "  \033[1;32mcreate <title>\033[0m Creates a new project"
                return 0
                ;;
            list)
                shift
                if [[ "$*" != *"--owner"* ]]; then
                    local owner
                    owner=$(gh repo view --json owner --jq '.owner.login' 2>/dev/null)
                    if [[ -n "$owner" ]]; then
                        gh project list --owner "$owner" "$@"
                    else
                        gh project list "$@"
                    fi
                else
                    gh project list "$@"
                fi
                ;;
            view)
                shift
                if [[ -z "$1" ]]; then
                    echo "Usage: gh-project view <project-number>"
                else
                    if [[ "$*" != *"--owner"* ]]; then
                        local owner
                        owner=$(gh repo view --json owner --jq '.owner.login' 2>/dev/null)
                        if [[ -n "$owner" ]]; then
                            gh project view "$1" --owner "$owner" "${@:2}"
                        else
                            gh project view "$@"
                        fi
                    else
                        gh project view "$@"
                    fi
                fi
                ;;
            create)
                shift
                if [[ -z "$1" ]]; then
                    echo "Usage: gh-project create \"Title\""
                else
                    local title="$1"
                    shift
                    if [[ "$*" != *"--owner"* ]]; then
                        local owner
                        owner=$(gh repo view --json owner --jq '.owner.login' 2>/dev/null)
                        if [[ -n "$owner" ]]; then
                            gh project create --owner "$owner" --title "$title" "$@"
                        else
                            gh project create --title "$title" "$@"
                        fi
                    else
                        gh project create --title "$title" "$@"
                    fi
                fi
                ;;
            *)
                gh project "$@"
                ;;
        esac
    }

    # Autocomplete functions
    _gh_issue_complete() {
        local cur="${COMP_WORDS[COMP_CWORD]}"
        local opts="list view create develop start comment edit close reopen interactive"
        if [[ "$COMP_CWORD" -eq 1 ]]; then
            COMPREPLY=( $(compgen -W "$opts" -- "$cur") )
        fi
    }

    _gh_pr_complete() {
        local cur="${COMP_WORDS[COMP_CWORD]}"
        local opts="list view create checkout interactive"
        if [[ "$COMP_CWORD" -eq 1 ]]; then
            COMPREPLY=( $(compgen -W "$opts" -- "$cur") )
        fi
    }

    _gh_commit_complete() {
        local cur="${COMP_WORDS[COMP_CWORD]}"
        local opts="-c --close -f --fix -t --track -w --wip --ref -i --issue -m --message"
        if [[ "$cur" == -* ]]; then
            COMPREPLY=( $(compgen -W "$opts" -- "$cur") )
        fi
    }

    _gh_milestone_complete() {
        local cur="${COMP_WORDS[COMP_CWORD]}"
        local opts="list create close reopen delete view"
        if [[ "$COMP_CWORD" -eq 1 ]]; then
            COMPREPLY=( $(compgen -W "$opts" -- "$cur") )
        fi
    }

    _gh_project_complete() {
        local cur="${COMP_WORDS[COMP_CWORD]}"
        local opts="list view create"
        if [[ "$COMP_CWORD" -eq 1 ]]; then
            COMPREPLY=( $(compgen -W "$opts" -- "$cur") )
        fi
    }

    complete -F _gh_issue_complete gh-issue
    complete -F _gh_pr_complete gh-pr
    complete -F _gh_commit_complete gh-commit
    complete -F _gh_milestone_complete gh-milestone
    complete -F _gh_project_complete gh-project
fi
