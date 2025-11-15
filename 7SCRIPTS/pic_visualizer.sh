#!/bin/bash
# pic_visualizer.sh - PIC System Visualization & Analysis Tool
# Visualizes the Precursor-Intermediary-Contemporary version tree

set -euo pipefail

PIC_ROOT="/home/cam/4liod/PIC"

# Colors
ROOT_COLOR='\033[0;34m'      # Blue for ROOT (pre)
BRANCH_COLOR='\033[0;35m'    # Magenta for BRANCH (int)
LEAF_COLOR='\033[0;32m'      # Green for LEAF (con)
NC='\033[0m'

visualize_pic_tree() {
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║           PIC System - Evolutionary Tree Visualization         ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    # Find all base file names (without PIC suffix)
    local base_files=$(find "$PIC_ROOT" -type f 2>/dev/null | \
        sed -E 's/\.(pre|int|con)-v[0-9]+\././g' | \
        xargs -n1 basename | \
        sort -u)

    echo "$base_files" | while read -r base_file; do
        local name="${base_file%.*}"
        local ext="${base_file##*.}"

        echo ""
        echo "📄 $base_file"
        echo "   │"

        # Check for pre versions (ROOT)
        local pre_versions=$(find "$PIC_ROOT/pre" -name "${name}.pre-v*.${ext}" 2>/dev/null | sort)
        if [ -n "$pre_versions" ]; then
            echo "   ├─ ROOT (Precursors - discarded/obsolete)"
            echo "$pre_versions" | while read -r pre_file; do
                local version=$(basename "$pre_file" | sed -E 's/.*\.pre-v([0-9]+)\..*/\1/')
                local size=$(stat -c%s "$pre_file" 2>/dev/null | numfmt --to=iec-i --suffix=B 2>/dev/null || echo "?")
                local mtime=$(stat -c%y "$pre_file" 2>/dev/null | cut -d' ' -f1)
                echo -e "   │  └─ ${ROOT_COLOR}pre-v${version}${NC} ($size, $mtime)"
            done
        fi

        # Check for int versions (BRANCH)
        local int_versions=$(find "$PIC_ROOT/int" -name "${name}.int-v*.${ext}" 2>/dev/null | sort)
        if [ -n "$int_versions" ]; then
            echo "   ├─ BRANCH (Intermediaries - absorbed/merged)"
            echo "$int_versions" | while read -r int_file; do
                local version=$(basename "$int_file" | sed -E 's/.*\.int-v([0-9]+)\..*/\1/')
                local size=$(stat -c%s "$int_file" 2>/dev/null | numfmt --to=iec-i --suffix=B 2>/dev/null || echo "?")
                local mtime=$(stat -c%y "$int_file" 2>/dev/null | cut -d' ' -f1)
                echo -e "   │  └─ ${BRANCH_COLOR}int-v${version}${NC} ($size, $mtime)"
            done
        fi

        # Check for con versions (LEAF)
        local con_versions=$(find "$PIC_ROOT/con" -name "${name}.con-v*.${ext}" 2>/dev/null | sort)
        if [ -n "$con_versions" ]; then
            echo "   └─ LEAF (Contemporary - current/active)"
            echo "$con_versions" | while read -r con_file; do
                local version=$(basename "$con_file" | sed -E 's/.*\.con-v([0-9]+)\..*/\1/')
                local size=$(stat -c%s "$con_file" 2>/dev/null | numfmt --to=iec-i --suffix=B 2>/dev/null || echo "?")
                local mtime=$(stat -c%y "$con_file" 2>/dev/null | cut -d' ' -f1)
                echo -e "      └─ ${LEAF_COLOR}con-v${version}${NC} ($size, $mtime)"
            done
        fi
    done

    echo ""
    echo "════════════════════════════════════════════════════════════════"
}

show_statistics() {
    echo ""
    echo "PIC System Statistics"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""

    local count_pre=$(find "$PIC_ROOT/pre" -type f 2>/dev/null | wc -l)
    local count_int=$(find "$PIC_ROOT/int" -type f 2>/dev/null | wc -l)
    local count_con=$(find "$PIC_ROOT/con" -type f 2>/dev/null | wc -l)
    local total=$((count_pre + count_int + count_con))

    local size_pre=$(du -sh "$PIC_ROOT/pre" 2>/dev/null | cut -f1 || echo "0")
    local size_int=$(du -sh "$PIC_ROOT/int" 2>/dev/null | cut -f1 || echo "0")
    local size_con=$(du -sh "$PIC_ROOT/con" 2>/dev/null | cut -f1 || echo "0")

    printf "%-25s %5s files   %8s\n" "Precursors (ROOT):" "$count_pre" "$size_pre"
    printf "%-25s %5s files   %8s\n" "Intermediaries (BRANCH):" "$count_int" "$size_int"
    printf "%-25s %5s files   %8s\n" "Contemporary (LEAF):" "$count_con" "$size_con"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    printf "%-25s %5s files\n" "TOTAL:" "$total"
    echo ""
}

compare_versions() {
    local basename="$1"

    echo ""
    echo "Comparing versions of: $basename"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

    # Find all versions
    local pre_file=$(find "$PIC_ROOT/pre" -name "${basename%.*}.pre-v*.${basename##*.}" 2>/dev/null | head -1)
    local int_file=$(find "$PIC_ROOT/int" -name "${basename%.*}.int-v*.${basename##*.}" 2>/dev/null | head -1)
    local con_file=$(find "$PIC_ROOT/con" -name "${basename%.*}.con-v*.${basename##*.}" 2>/dev/null | head -1)

    if [ -z "$pre_file" ] && [ -z "$int_file" ] && [ -z "$con_file" ]; then
        echo "No versions found for: $basename"
        return 1
    fi

    # Compare pre → int
    if [ -n "$pre_file" ] && [ -n "$int_file" ]; then
        echo ""
        echo "┌─ pre → int Evolution"
        echo "│"
        local diff_count=$(diff "$pre_file" "$int_file" 2>/dev/null | wc -l)
        local lines_pre=$(wc -l < "$pre_file" 2>/dev/null || echo "0")
        local lines_int=$(wc -l < "$int_file" 2>/dev/null || echo "0")
        local change_pct=$(( diff_count * 100 / (lines_pre + 1) ))

        echo "│  Differences: $diff_count lines ($change_pct% change)"
        echo "│  Lines: pre=$lines_pre → int=$lines_int"
        echo "│"
        echo "│  Sample diff (first 20 lines):"
        diff "$pre_file" "$int_file" 2>/dev/null | head -20 | sed 's/^/│  /'
    fi

    # Compare int → con
    if [ -n "$int_file" ] && [ -n "$con_file" ]; then
        echo ""
        echo "┌─ int → con Evolution"
        echo "│"
        local diff_count=$(diff "$int_file" "$con_file" 2>/dev/null | wc -l)
        local lines_int=$(wc -l < "$int_file" 2>/dev/null || echo "0")
        local lines_con=$(wc -l < "$con_file" 2>/dev/null || echo "0")
        local change_pct=$(( diff_count * 100 / (lines_int + 1) ))

        echo "│  Differences: $diff_count lines ($change_pct% change)"
        echo "│  Lines: int=$lines_int → con=$lines_con"
        echo "│"
        echo "│  Sample diff (first 20 lines):"
        diff "$int_file" "$con_file" 2>/dev/null | head -20 | sed 's/^/│  /'
    fi

    # Compare pre → con (full evolution)
    if [ -n "$pre_file" ] && [ -n "$con_file" ]; then
        echo ""
        echo "┌─ pre → con Total Evolution"
        echo "│"
        local diff_count=$(diff "$pre_file" "$con_file" 2>/dev/null | wc -l)
        local lines_pre=$(wc -l < "$pre_file" 2>/dev/null || echo "0")
        local lines_con=$(wc -l < "$con_file" 2>/dev/null || echo "0")
        local change_pct=$(( diff_count * 100 / (lines_pre + 1) ))

        echo "│  Total differences: $diff_count lines ($change_pct% total change)"
        echo "│  Lines: pre=$lines_pre → con=$lines_con"
        echo "│  Evolution trajectory: ROOT → BRANCH → LEAF"
    fi

    echo ""
}

list_files_by_type() {
    local type="$1"

    local dir=""
    local description=""

    case "$type" in
        pre)
            dir="$PIC_ROOT/pre"
            description="Precursors (ROOT - discarded/obsolete)"
            ;;
        int)
            dir="$PIC_ROOT/int"
            description="Intermediaries (BRANCH - absorbed/merged)"
            ;;
        con)
            dir="$PIC_ROOT/con"
            description="Contemporary (LEAF - current/active)"
            ;;
        *)
            echo "Invalid type: $type (use: pre, int, or con)"
            return 1
            ;;
    esac

    echo ""
    echo "$description"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""

    if [ ! -d "$dir" ]; then
        echo "Directory not found: $dir"
        return 1
    fi

    printf "%-40s %10s %12s\n" "File" "Size" "Modified"
    echo "────────────────────────────────────────────────────────────────"

    find "$dir" -type f 2>/dev/null | sort | while read -r file; do
        local basename=$(basename "$file")
        local size=$(stat -c%s "$file" 2>/dev/null | numfmt --to=iec-i --suffix=B 2>/dev/null || echo "?")
        local mtime=$(stat -c%y "$file" 2>/dev/null | cut -d' ' -f1)

        printf "%-40s %10s %12s\n" "$basename" "$size" "$mtime"
    done

    echo ""
}

# Main menu
case "${1:-}" in
    --tree)
        visualize_pic_tree
        show_statistics
        ;;
    --stats)
        show_statistics
        ;;
    --compare)
        shift
        if [ -z "${1:-}" ]; then
            echo "Usage: $0 --compare <filename>"
            exit 1
        fi
        compare_versions "$1"
        ;;
    --list)
        shift
        if [ -z "${1:-}" ]; then
            echo "Usage: $0 --list {pre|int|con}"
            exit 1
        fi
        list_files_by_type "$1"
        ;;
    --help)
        cat <<HELP
PIC System Visualizer - Evolutionary Tree Analysis

Usage: $0 [OPTION]

Options:
  --tree              Show evolutionary tree visualization (default)
  --stats             Show statistics only
  --compare <file>    Compare all versions of a file
  --list {pre|int|con} List files in specified PIC level
  --help              Show this help

Examples:
  $0 --tree                    # Full tree view
  $0 --compare owns.3src       # Compare all owns.3src versions
  $0 --list con                # List contemporary (active) files

PIC Levels:
  pre - Precursor (ROOT)       Discarded/obsolete versions
  int - Intermediate (BRANCH)  Absorbed/merged versions
  con - Contemporary (LEAF)    Current/active versions

HELP
        ;;
    *)
        visualize_pic_tree
        show_statistics
        ;;
esac
