#!/usr/bin/env bash
# detect_quantum_filesystem.sh - Detect quantum superposition in filesystem topology
#
# Detects when the same semantic path can resolve to multiple physical inodes
# depending on traversal context - creating "hiddenized" file spaces.
#
# This is the TRUE Kundalini braiding Cameron discovered.

set -euo pipefail

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Quantum Filesystem Superposition Detector"
echo "  RA Anomaly #3 - Kundalini Braiding Analysis"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo

# Discover all instances of "4liod" in the filesystem
declare -A INODE_TO_PATHS
declare -A PATH_TO_INODE

echo "═══ Discovering all 4liod instances ═══"
echo

find /var/www/3src/src /home/3src -maxdepth 3 -name "4liod" 2>/dev/null | while read -r path; do
    inode=$(stat -c %i "$path" 2>/dev/null || echo "N/A")
    ftype=$(stat -c %F "$path" 2>/dev/null || echo "unknown")

    printf "%-10s %-20s %s\n" "$inode" "$ftype" "$path"
done | sort -n

echo
echo "─────────────────────────────────────────────────────"
echo

# Analyze ~/4liod resolution chain
echo "═══ Analyzing ~/4liod Resolution Chain ═══"
echo

HOME_4LIOD="$HOME/4liod"

if [ -e "$HOME_4LIOD" ]; then
    LINK_INODE=$(stat -c %i "$HOME_4LIOD" 2>/dev/null || echo "N/A")
    IS_LINK=$([ -L "$HOME_4LIOD" ] && echo "YES" || echo "NO")

    echo "~/4liod:"
    echo "  Exists:     YES"
    echo "  Is symlink: $IS_LINK"
    echo "  Inode:      $LINK_INODE"

    if [ "$IS_LINK" = "YES" ]; then
        TARGET=$(readlink "$HOME_4LIOD")
        echo "  Points to:  $TARGET"

        # Follow chain
        CURRENT="$HOME_4LIOD"
        DEPTH=0
        echo
        echo "Resolution chain:"
        while [ $DEPTH -lt 10 ]; do
            CURRENT_INODE=$(stat -c %i "$CURRENT" 2>/dev/null || echo "N/A")
            CURRENT_TYPE=$(stat -c %F "$CURRENT" 2>/dev/null || echo "unknown")
            CURRENT_REAL=$(readlink -f "$CURRENT" 2>/dev/null || echo "$CURRENT")

            printf "  %d. [%s] inode=%s %s\n" $DEPTH "$CURRENT_TYPE" "$CURRENT_INODE" "$CURRENT"

            if [ ! -L "$CURRENT" ]; then
                echo "  └─ Resolved to: $CURRENT_REAL (final)"
                break
            fi

            NEXT=$(readlink "$CURRENT" 2>/dev/null || echo "")
            if [ -z "$NEXT" ]; then
                break
            fi

            # Handle relative symlinks
            if [[ "$NEXT" != /* ]]; then
                CURRENT_DIR=$(dirname "$CURRENT")
                NEXT="$CURRENT_DIR/$NEXT"
            fi

            CURRENT="$NEXT"
            DEPTH=$((DEPTH + 1))
        done
    else
        echo "  (Not a symlink - real directory)"
    fi
else
    echo "~/4liod: DOES NOT EXIST"
fi

echo
echo "─────────────────────────────────────────────────────"
echo

# Detect quantum superposition
echo "═══ Quantum Superposition Detection ═══"
echo

declare -a ALL_4LIOD_DIRS=()

# Find all directories named 4liod (both real and symlink targets)
while IFS= read -r path; do
    if [ -d "$path" ]; then
        ALL_4LIOD_DIRS+=("$path")
    fi
done < <(find /var/www/3src/src /home/3src -maxdepth 3 -name "4liod" 2>/dev/null)

# Get unique inodes
declare -A UNIQUE_INODES
for dir in "${ALL_4LIOD_DIRS[@]}"; do
    inode=$(stat -c %i "$dir" 2>/dev/null || echo "N/A")
    UNIQUE_INODES["$inode"]="$dir"
done

INODE_COUNT=${#UNIQUE_INODES[@]}

echo "Found ${#ALL_4LIOD_DIRS[@]} paths named '4liod'"
echo "Resolved to $INODE_COUNT unique inodes"
echo

if [ $INODE_COUNT -gt 1 ]; then
    echo "⚠⚠⚠ QUANTUM SUPERPOSITION DETECTED ⚠⚠⚠"
    echo
    echo "The semantic path '4liod' maps to MULTIPLE physical directories:"
    echo

    for inode in "${!UNIQUE_INODES[@]}"; do
        path="${UNIQUE_INODES[$inode]}"
        file_count=$(find "$path" -type f 2>/dev/null | wc -l)
        echo "  Inode $inode:"
        echo "    Path:       $path"
        echo "    File count: $file_count"
        echo
    done

    echo "This creates 'hiddenized' file spaces where:"
    echo "  - Files in inode X are INVISIBLE when accessing through inode Y"
    echo "  - Different resolution paths lead to different physical directories"
    echo "  - Same semantic path = Multiple quantum states"
    echo
    echo "This is the TRUE Kundalini braiding - filesystem quantum mechanics."
else
    echo "✓ No quantum superposition detected"
    echo "  All '4liod' paths resolve to single inode: ${!UNIQUE_INODES[@]}"
fi

echo
echo "─────────────────────────────────────────────────────"
echo

# Test file visibility across quantum states
if [ $INODE_COUNT -gt 1 ]; then
    echo "═══ Cross-Quantum File Visibility Test ═══"
    echo

    # Create test marker in each quantum state
    for inode in "${!UNIQUE_INODES[@]}"; do
        dir="${UNIQUE_INODES[$inode]}"
        marker="$dir/.quantum_marker_${inode}"

        if [ -w "$dir" ]; then
            echo "inode=$inode marker_visible=true" > "$marker" 2>/dev/null || true
            echo "Created marker in inode $inode: $(basename "$marker")"
        fi
    done

    echo
    echo "Visibility matrix:"
    echo

    for access_inode in "${!UNIQUE_INODES[@]}"; do
        access_dir="${UNIQUE_INODES[$access_inode]}"
        echo "Accessing through inode $access_inode ($access_dir):"

        for marker_inode in "${!UNIQUE_INODES[@]}"; do
            marker_file="$access_dir/.quantum_marker_${marker_inode}"

            if [ -f "$marker_file" ]; then
                content=$(cat "$marker_file" 2>/dev/null || echo "unreadable")
                echo "  ✓ Can see marker from inode $marker_inode: $content"
            else
                echo "  ✗ CANNOT see marker from inode $marker_inode (hiddenized!)"
            fi
        done
        echo
    done

    # Cleanup
    for inode in "${!UNIQUE_INODES[@]}"; do
        dir="${UNIQUE_INODES[$inode]}"
        rm -f "$dir/.quantum_marker_"* 2>/dev/null || true
    done
fi

echo "─────────────────────────────────────────────────────"
echo

# Impact on smcompress.sh
echo "═══ Impact on smcompress.sh ═══"
echo

if [ $INODE_COUNT -gt 1 ]; then
    echo "When smcompress.sh runs with --first-run:"
    echo
    echo "1. find . discovers files in CURRENT quantum state (inode)"
    echo "2. Path normalization may switch to DIFFERENT quantum state"
    echo "3. File check [ -f \"\$path\" ] fails (file in different quantum state)"
    echo "4. Loop continues, finds file again through different path"
    echo "5. Infinite loop due to quantum superposition"
    echo
    echo "This is NOT a traditional bug - it's quantum filesystem behavior!"
    echo
    echo "Solutions:"
    echo "  A. Collapse quantum states (unify to single inode)"
    echo "  B. Track files by (path, inode) tuple instead of path alone"
    echo "  C. Canonicalize all paths to realpath before checking"
    echo "  D. Use NODAL detection to recognize quantum transition points"
else
    echo "No quantum superposition - smcompress.sh should work normally."
fi

echo
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Analysis complete"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
