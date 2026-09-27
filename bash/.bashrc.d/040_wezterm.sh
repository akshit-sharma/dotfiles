# ~/.bashrc.d/040_wezterm.sh
# WezTerm terminal integration helpers (wssh and smart ssh wrapper)

if [ "$TERM_PROGRAM" = "WezTerm" ]; then
    wssh () {
        if [[ $# -ne 0 ]] ; then
            wezterm cli spawn --domain-name SSH:$@
        else
            wssh $(cat ~/.ssh/config 2> /dev/null \
                | grep -i '^host ' \
                | grep -v '[*?]' \
                | awk '{for (i = 2; i <= NF; i++) print $1 " " $i}' \
                | awk '{if (length($2) > 0) {print $2}}' \
                | sort -u \
                | fzf)
        fi
    }

    ssh() {
        if [ $# -eq 1 ]; then
            local host="$1"
            local config=$(ssh -G "$host" 2>/dev/null)

            local target_host=$(awk '/^hostname / {print $2}' <<< "$config")
            local target_user=$(awk '/^user / {print $2}' <<< "$config")
            local target_port=$(awk '/^port / {print $2}' <<< "$config")

            if [[ -n "$target_host" ]] && nc -z -w2 "$target_host" "${target_port:-22}" 2> /dev/null; then
                local ssh_command="ssh ${target_user:+${target_user}@}${target_host} ${target_port:+-p ${target_port}}"
                wezterm cli spawn -- bash -c "echo -ne '\033]0;ssh:$target_host \007';$ssh_command; read"
            else
                wezterm cli spawn -- bash -c "echo -ne '\033]0;ssh:$1 via jumpbox\007';ssh $1; read"
            fi
        else
            command ssh "$@"
        fi
    }
fi
