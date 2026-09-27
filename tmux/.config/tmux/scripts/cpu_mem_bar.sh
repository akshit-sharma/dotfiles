#!/bin/bash

# Bar settings
BAR_LENGTH=10  # Length of the visual bar
FULL_CHAR="█"  # Character for used portion
EMPTY_CHAR="░" # Character for unused portion

# Get CPU usage
CPU_USAGE=$(grep 'cpu ' /proc/stat | awk '{usage=($2+$4)*100/($2+$4+$5); printf "%.0f", usage}')
CPU_BAR=$(
    printf "%-${BAR_LENGTH}s" $(seq -s "$FULL_CHAR" 0 $((CPU_USAGE * BAR_LENGTH / 100)))
    printf "%-${BAR_LENGTH}s" "" | tr " " "$EMPTY_CHAR"
)

# Get memory usage
MEM_INFO=$(free | awk '/Mem:/ {print $3 " " $2}')
MEM_USED=$(echo "$MEM_INFO" | cut -d' ' -f1)
MEM_TOTAL=$(echo "$MEM_INFO" | cut -d' ' -f2)
MEM_PERCENT=$((MEM_USED * 100 / MEM_TOTAL))
MEM_BAR=$(
    printf "%-${BAR_LENGTH}s" $(seq -s "$FULL_CHAR" 0 $((MEM_PERCENT * BAR_LENGTH / 100)))
    printf "%-${BAR_LENGTH}s" "" | tr " " "$EMPTY_CHAR"
)

# Output numbers and bars
echo "CPU: ${CPU_USAGE}% [$CPU_BAR] | Mem: ${MEM_PERCENT}% [$MEM_BAR]"
