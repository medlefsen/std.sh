#!/bin/bash
# Test the discovery loop in isolation

set -eo pipefail

PROJECT_ROOT="/home/cam/4liod"
FOUNDATION_REGISTRY="/tmp/test_foundation.registry"

cat > "$FOUNDATION_REGISTRY" << 'HEADER'
# Test Registry
HEADER

declare -A discovered_scripts
declare -A PRIORITY_MAP
PRIORITY_MAP["${PROJECT_ROOT}/CORE"]=1

total_discovered=0
search_path="${PROJECT_ROOT}/CORE"
priority=1

echo "Testing discovery loop..."
echo "Search path: $search_path"

# Use temporary file instead of process substitution
TEMP_FILE="/tmp/found_files_$$"
find "$search_path" -maxdepth 1 -type f \( -name "*.3src" -o -name "*.sh" \) 2>/dev/null > "$TEMP_FILE"

file_count=0
while IFS= read -r script_path; do
    file_count=$((file_count + 1))

    if [[ $((file_count % 50)) -eq 0 ]]; then
        echo "  Processed $file_count files..."
    fi

    script_name="$(basename "$script_path")"
    symlink_path="${PROJECT_ROOT}/${script_name}"

    # Skip if already discovered
    if [[ -n "${discovered_scripts[$script_name]:-}" ]]; then
        continue
    fi

    # Add to registry
    discovered_scripts[$script_name]="$script_path"
    echo "${script_name}|${priority}|${script_path}|${symlink_path}|DISCOVERED" >> "$FOUNDATION_REGISTRY"
    total_discovered=$((total_discovered + 1))

done < "$TEMP_FILE"

rm -f "$TEMP_FILE"

echo "Complete! Found $file_count files, discovered $total_discovered unique"
echo "Registry lines: $(wc -l < "$FOUNDATION_REGISTRY")"
head -20 "$FOUNDATION_REGISTRY"
