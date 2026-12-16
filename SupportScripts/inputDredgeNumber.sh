#!/bin/bash

# Written by Evan Saltman
# 12-16-2026
#Usage: bash inputDredgeNumber.sh <dredge number>
#Purpose: This script is used to input a dredge number for planning. It can take a dredge number as an argument or prompt the user for input if none is provided.

dredge="${1:-}"

while true; do

    # Prompt if no dredge supplied yet
    if [ -z "$dredge" ]; then
        read -p "Enter the Dredge number to plan (q to quit): " dredge
    fi

    # Allow quit
    [ "$dredge" = "q" ] && exit 0

    # Validate numeric input
    if [[ "$dredge" =~ ^[0-9]+$ ]]; then
        break
    fi

    echo "Invalid input. Please enter a valid dredge number or q to exit."
    dredge=""

done
