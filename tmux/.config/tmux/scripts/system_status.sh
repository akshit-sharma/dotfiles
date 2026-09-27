#!/bin/bash

# Memory usage
mem_total=$(free -m | awk '/^Mem:/ {print $2}')
mem_used=$(free -m | awk '/^Mem:/ {print $3}')

# CPU usage percentage
cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print $2 + $4}')

# CPU usage bar graph
cpu_bar=$(echo "$cpu_usage" | awk '{
    n = int($1 / 10)
    bar = ""
    for (i = 0; i < n; i++) {
        bar = bar "|"
    }
    for (i = n; i < 10; i++) {
        bar = bar " "
    }
    print "[" bar "]"
}')

# Load averages
load_avg=$(uptime | awk -F'load average:' '{print $2}')

# Print system status with tmux-friendly colors
echo "#[fg=yellow,bold]$mem_used#[default]/#[fg=blue,bold]$mem_total MB#[default] #[fg=green,bold]$cpu_bar#[default] #[fg=red,bold]$cpu_usage%#[default] #[fg=orange,bold]$load_avg#[default]"
