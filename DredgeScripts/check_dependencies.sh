#!/bin/bash

# Written by Evan Saltman
# 10-05-2026

# Script to check dependencies:
#       GMT Python MB-System (mbconfig) MATLAB parallel
# Usage: check_dependencies.sh [silent]

silent=false
if [ "$1" = "silent" ]; then
    silent=true
fi

info() {
    if [ "$silent" = false ]; then
        echo "$1"
    fi
}

failed=0

#for prog in python gmt mbinfo matlab parallel; do
for prog in python gmt; do
    if command -v "$prog" >/dev/null 2>&1; then
        case "$prog" in
            python)   info "Python: $(python --version 2>&1)" ;;
            gmt)      info "GMT: $(gmt --version)" ;;
            mbinfo)   info "MB-System: $(mbconfig)" ;;
            parallel) info "$(parallel --version | head -1)" ;;
            matlab)
                # 1. Resolve symlinks to find the true installation path (e.g., /usr/local/MATLAB/R2023a/bin/matlab)
                matlab_real=$(python -c "import os; print(os.path.realpath('$(command -v matlab)'))" 2>/dev/null)
                matlab_root=$(dirname "$(dirname "$matlab_real")")
                
                # 2. Parse the XML config file directly
                if [ -f "$matlab_root/VersionInfo.xml" ]; then
                    mat_ver=$(grep -m 1 "<release>" "$matlab_root/VersionInfo.xml" | sed -E 's/.*<release>(.*)<\/release>.*/\1/')
                    info "MATLAB: $mat_ver"
                else
                    # Fallback: Extract the version (e.g., R2023a) straight from the directory string
                    mat_ver=$(echo "$matlab_real" | grep -oE 'R20[0-9]{2}[ab]')
                    info "MATLAB: ${mat_ver:-FOUND}"
                fi
                ;;
        esac
    else
        echo "$prog: NOT FOUND" >&2
        failed=1
    fi
done

exit $failed