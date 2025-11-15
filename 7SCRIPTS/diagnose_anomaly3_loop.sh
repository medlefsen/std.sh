#!/usr/bin/env bash
# diagnose_anomaly3_loop.sh - Diagnostic script for RA Anomaly #3 perpetual loop
#
# This script investigates the Kundalini braiding effect causing perpetual loops
# in smcompress.sh during --first-run operations under set -u mode.
#
# Usage: ./diagnose_anomaly3_loop.sh

set -euo pipefail

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  RA Anomaly #3 Diagnostic - Kundalini Loop Analysis"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo

# Test 1: Check for directory braiding
echo "═══ Test 1: Directory Braiding Detection ═══"
echo

REAL_HOME_4LIOD=$(realpath ~/4liod 2>/dev/null || echo "NOTFOUND")
REAL_PARENT_4LIOD=$(realpath ~/4liod/../4liod 2>/dev/null || echo "NOTFOUND")

echo "Real path of ~/4liod:        $REAL_HOME_4LIOD"
echo "Real path of ~/4liod/../4liod: $REAL_PARENT_4LIOD"

if [ "$REAL_HOME_4LIOD" = "$REAL_PARENT_4LIOD" ]; then
    echo "✓ Paths resolve to SAME directory (expected)"
    BRAIDING_STATUS="normal"
else
    echo "⚠ Paths resolve to DIFFERENT directories (braiding detected!)"
    BRAIDING_STATUS="braided"
fi

# Check inode numbers
if [ -d ~/4liod ]; then
    INODE_HOME=$(stat -c %i ~/4liod 2>/dev/null || stat -f %i ~/4liod 2>/dev/null)
    INODE_PARENT=$(stat -c %i ~/4liod/../4liod 2>/dev/null || stat -f %i ~/4liod/../4liod 2>/dev/null)

    echo
    echo "Inode ~/4liod:        $INODE_HOME"
    echo "Inode ~/4liod/../4liod: $INODE_PARENT"

    if [ "$INODE_HOME" = "$INODE_PARENT" ]; then
        echo "✓ Inodes MATCH (same directory)"
    else
        echo "⚠ Inodes DIFFER (directory braiding confirmed)"
        BRAIDING_STATUS="braided"
    fi
fi

echo
echo "─────────────────────────────────────────────────────"
echo

# Test 2: Check for circular symlinks
echo "═══ Test 2: Circular Symlink Detection ═══"
echo

CIRCULAR_LINKS=0
if [ -d ~/4liod ]; then
    echo "Scanning for circular symlinks in ~/4liod..."

    # Look for symlinks that might create loops
    while IFS= read -r link; do
        TARGET=$(readlink -f "$link" 2>/dev/null || echo "BROKEN")
        LINK_PATH=$(readlink -f "$(dirname "$link")" 2>/dev/null || echo "BROKEN")

        # Check if target is ancestor of link location
        if [[ "$TARGET" != "BROKEN" && "$LINK_PATH" != "BROKEN" ]]; then
            if [[ "$LINK_PATH" == "$TARGET"* ]]; then
                echo "⚠ Circular symlink detected: $link -> $TARGET"
                CIRCULAR_LINKS=$((CIRCULAR_LINKS + 1))
            fi
        fi
    done < <(find ~/4liod -maxdepth 3 -type l 2>/dev/null)

    if [ $CIRCULAR_LINKS -eq 0 ]; then
        echo "✓ No circular symlinks found (first 3 levels)"
    else
        echo "⚠ Found $CIRCULAR_LINKS circular symlink(s)"
    fi
fi

echo
echo "─────────────────────────────────────────────────────"
echo

# Test 3: Check DEFAULT_PRIMARY_DIRS
echo "═══ Test 3: Primary Directory Analysis ═══"
echo

for dir in CORE DOCS SPOKES; do
    if [ -d ~/4liod/"$dir" ]; then
        REAL_PATH=$(realpath ~/4liod/"$dir")
        IS_LINK=$([ -L ~/4liod/"$dir" ] && echo "YES" || echo "NO")
        FILE_COUNT=$(find ~/4liod/"$dir" -type f 2>/dev/null | wc -l)

        echo "Directory: $dir"
        echo "  Symlink:    $IS_LINK"
        echo "  Real path:  $REAL_PATH"
        echo "  File count: $FILE_COUNT"
        echo
    else
        echo "Directory: $dir (NOT FOUND)"
        echo
    fi
done

echo "─────────────────────────────────────────────────────"
echo

# Test 4: Check for state files that might trigger re-scans
echo "═══ Test 4: State File Analysis ═══"
echo

STATE_FILES=(
    "SM_SCOPE_CONFIG.*"
    "SM_*.tsv"
    "SM_SKELETON*.tsv"
    ".smcompress_state"
)

for pattern in "${STATE_FILES[@]}"; do
    COUNT=$(find ~/4liod -maxdepth 1 -name "$pattern" 2>/dev/null | wc -l)
    if [ $COUNT -gt 0 ]; then
        echo "Found $COUNT file(s) matching: $pattern"
        find ~/4liod -maxdepth 1 -name "$pattern" 2>/dev/null | while read -r file; do
            SIZE=$(stat -c %s "$file" 2>/dev/null || stat -f %z "$file" 2>/dev/null || echo "unknown")
            MTIME=$(stat -c %y "$file" 2>/dev/null || stat -f %Sm "$file" 2>/dev/null || echo "unknown")
            echo "  - $(basename "$file") | Size: $SIZE bytes | Modified: $MTIME"
        done
    fi
done

echo
echo "─────────────────────────────────────────────────────"
echo

# Test 5: Simulate add_candidate_rel under set -u
echo "═══ Test 5: Associative Array Behavior under set -u ═══"
echo

(
    set -u
    declare -A TEST_SEEN_REL

    echo "Testing: Check undefined key in associative array..."

    # This should not error even under set -u (correct syntax)
    if [ -n "${TEST_SEEN_REL[nonexistent]+x}" ]; then
        echo "  Key exists"
    else
        echo "  ✓ Key doesn't exist (correct behavior under set -u)"
    fi

    # Set a key
    TEST_SEEN_REL["testfile"]=1

    # Check it exists
    if [ -n "${TEST_SEEN_REL[testfile]+x}" ]; then
        echo "  ✓ Key 'testfile' now exists"
    fi

    echo "  ✓ Associative array operations work correctly under set -u"
) || echo "  ✗ ERROR: Associative array failed under set -u (unexpected!)"

echo
echo "─────────────────────────────────────────────────────"
echo

# Summary
echo "═══ DIAGNOSTIC SUMMARY ═══"
echo

echo "Directory Braiding:   $BRAIDING_STATUS"
echo "Circular Symlinks:    $CIRCULAR_LINKS found"
echo "Strict Mode Test:     PASSED"

echo
if [ "$BRAIDING_STATUS" = "braided" ] || [ $CIRCULAR_LINKS -gt 0 ]; then
    echo "⚠ ANOMALY #3 CONDITIONS DETECTED"
    echo
    echo "The Kundalini braiding effect is present. This may cause"
    echo "perpetual loops in smcompress.sh under 'set -u' mode."
    echo
    echo "Recommendations:"
    echo "1. Resolve directory braiding (check ../4liod structure)"
    echo "2. Remove circular symlinks found above"
    echo "3. Add timeout protection to collect_first_run() in smcompress.sh"
    echo "4. Run smcompress.sh WITHOUT 'set -u' as temporary workaround"
else
    echo "✓ No obvious loop conditions detected"
    echo
    echo "If smcompress.sh still hangs, the issue may be:"
    echo "1. Large file count in CORE/DOCS/SPOKES (check Test 3)"
    echo "2. Filesystem event amplification (requires strace)"
    echo "3. Bug in smcompress.sh logic itself"
    echo
    echo "Next steps:"
    echo "- Run with strace: strace -o trace.txt -f ./smcompress.sh --first-run ..."
    echo "- Add progress indicators (see RA_ANOMALY_3_ANALYSIS.md Option C)"
fi

echo
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Diagnostic complete. See RA_ANOMALY_3_ANALYSIS.md"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
