#!/bin/bash

# Written by Evan Saltman
# 12-16-2026
# Usage: bash checkDredgeExist.sh
# Purpose: Checks if the dredge plan file exists and contains a populated row for $dredge.

if [[ -f "$plan_file" ]]; then
    echo "Using dredge plan file: $plan_file"
else
    echo "Dredge plan file not found: $plan_file" >&2
    exit 1
fi

# Skip header (line 1) and verify $dredge exists in column 1 with non-empty data
if tail -n +2 "$plan_file" | awk -F',' -v d="$dredge" '
    {
        gsub(/\r/, "")
        gsub(/^[[:space:]"]+|[[:space:]"]+$/, "", $1)
    }
    $1 ~ /^[0-9]+$/ && ($1 + 0) == (d + 0) {
        for (i = 2; i <= NF; i++) {
            gsub(/^[[:space:]"]+|[[:space:]"]+$/, "", $i)
            if ($i != "") { found = 1; exit }
        }
    }
    END { exit !found }
'; then
    echo "Dredge $dredge found in $plan_file."
else
    echo "Dredge $dredge not found (or row is empty) in $plan_file." >&2
    exit 1
fi