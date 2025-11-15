#!/usr/bin/env bash
# tar_dedup.sh - Deduplicate files with identical content in tar/tar.gz archives
# Usage: ./tar_dedup.sh [OPTIONS] <archive.tar.gz>

set -euo pipefail

ARCHIVE=""
WORK_DIR=""
EXCLUDE_LIST=""
BATCH_MODE=0
AUTO_STRATEGY=""
declare -a SKIP_ROOT_PATHS=()
declare -a SKIP_CHILD_PATHS=()

usage() {
    cat <<EOF
Usage: $0 [OPTIONS] <archive.tar|archive.tar.gz>

Interactive or batch deduplication tool for tar archives.
Finds files with identical names (basename) and content,
then prompts user to select which path to keep (or uses auto-selection).

Options:
    --auto-shortest     Keep shortest path (non-interactive)
    --auto-longest      Keep longest path (non-interactive)
    --prefer PREFIX     Prefer paths starting with PREFIX (e.g., CORE/)
    --skip-all          Skip all duplicates (keep everything)
    -h, --help          Show this help

Interactive mode (default):
    $0 myarchive.tar.gz

Batch mode examples:
    $0 --auto-shortest myarchive.tar.gz
    $0 --prefer CORE/ myarchive.tar.gz
    $0 --skip-all myarchive.tar.gz
EOF
    exit 1
}

die() {
    echo "Error: $*" >&2
    cleanup
    exit 1
}

cleanup() {
    if [ -n "${WORK_DIR:-}" ] && [ -d "$WORK_DIR" ]; then
        rm -rf "$WORK_DIR"
    fi
    if [ -n "${EXCLUDE_LIST:-}" ] && [ -f "$EXCLUDE_LIST" ]; then
        rm -f "$EXCLUDE_LIST"
    fi
}

trap cleanup EXIT INT TERM

detect_tar_command() {
    local archive="$1"
    case "$archive" in
        *.tar.gz|*.tgz)
            echo "tar -tzf"
            ;;
        *.tar.bz2|*.tbz2|*.tbz)
            echo "tar -tjf"
            ;;
        *.tar.xz|*.txz)
            echo "tar -tJf"
            ;;
        *.tar)
            echo "tar -tf"
            ;;
        *)
            die "Unsupported archive format: $archive"
            ;;
    esac
}

detect_extract_command() {
    local archive="$1"
    case "$archive" in
        *.tar.gz|*.tgz)
            echo "tar -xzf"
            ;;
        *.tar.bz2|*.tbz2|*.tbz)
            echo "tar -xjf"
            ;;
        *.tar.xz|*.txz)
            echo "tar -xJf"
            ;;
        *.tar)
            echo "tar -xf"
            ;;
        *)
            die "Unsupported archive format: $archive"
            ;;
    esac
}

detect_create_command() {
    local archive="$1"
    case "$archive" in
        *.tar.gz|*.tgz)
            echo "tar -czf"
            ;;
        *.tar.bz2|*.tbz2|*.tbz)
            echo "tar -cjf"
            ;;
        *.tar.xz|*.txz)
            echo "tar -cJf"
            ;;
        *.tar)
            echo "tar -cf"
            ;;
        *)
            die "Unsupported archive format: $archive"
            ;;
    esac
}

get_file_hash() {
    local file="$1"
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$file" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$file" | awk '{print $1}'
    elif command -v md5sum >/dev/null 2>&1; then
        md5sum "$file" | awk '{print $1}'
    else
        die "No hash command available (sha256sum, shasum, or md5sum)"
    fi
}

auto_select_path() {
    local -n paths_ref=$1
    local strategy="$2"
    local prefer_prefix="${3:-}"

    case "$strategy" in
        shortest)
            # Keep shortest path
            local shortest_idx=0
            local shortest_len=${#paths_ref[0]}
            for i in "${!paths_ref[@]}"; do
                if [ ${#paths_ref[$i]} -lt $shortest_len ]; then
                    shortest_len=${#paths_ref[$i]}
                    shortest_idx=$i
                fi
            done
            echo "$shortest_idx"
            ;;
        longest)
            # Keep longest path
            local longest_idx=0
            local longest_len=${#paths_ref[0]}
            for i in "${!paths_ref[@]}"; do
                if [ ${#paths_ref[$i]} -gt $longest_len ]; then
                    longest_len=${#paths_ref[$i]}
                    longest_idx=$i
                fi
            done
            echo "$longest_idx"
            ;;
        prefer)
            # Prefer paths starting with prefix
            for i in "${!paths_ref[@]}"; do
                if [[ "${paths_ref[$i]}" == "$prefer_prefix"* ]]; then
                    echo "$i"
                    return
                fi
            done
            # Fallback to shortest if no match
            auto_select_path paths_ref "shortest"
            ;;
        *)
            echo "0"
            ;;
    esac
}

should_skip_group() {
    local -n paths_array=$1

    # Check if any path in this group matches skip rules
    for path in "${paths_array[@]}"; do
        # Check root path skips (e.g., "SPOKES/")
        for skip_root in "${SKIP_ROOT_PATHS[@]}"; do
            if [[ "$path" == "$skip_root"* ]]; then
                return 0  # Should skip
            fi
        done

        # Check child path skips (e.g., "SPOKES/1_THEORY/")
        for skip_child in "${SKIP_CHILD_PATHS[@]}"; do
            if [[ "$path" == "$skip_child"* ]]; then
                return 0  # Should skip
            fi
        done
    done

    return 1  # Don't skip
}

get_root_paths() {
    local -n paths_array=$1
    declare -A roots

    for path in "${paths_array[@]}"; do
        # Extract first directory component
        if [[ "$path" == */* ]]; then
            root="${path%%/*}/"
            roots["$root"]=1
        fi
    done

    # Return unique roots
    printf '%s\n' "${!roots[@]}"
}

get_child_paths() {
    local -n paths_array=$1
    local max_depth="${2:-2}"  # Default to 2 levels deep
    declare -A children

    for path in "${paths_array[@]}"; do
        # Extract path up to max_depth
        local parts=()
        IFS='/' read -ra parts <<< "$path"

        if [ ${#parts[@]} -ge $max_depth ]; then
            local child=""
            for ((i=0; i<max_depth; i++)); do
                child="${child}${parts[$i]}/"
            done
            children["$child"]=1
        fi
    done

    # Return unique children
    printf '%s\n' "${!children[@]}" | sort
}

# Parse command-line arguments
while [ $# -gt 0 ]; do
    case "$1" in
        --auto-shortest)
            BATCH_MODE=1
            AUTO_STRATEGY="shortest"
            shift
            ;;
        --auto-longest)
            BATCH_MODE=1
            AUTO_STRATEGY="longest"
            shift
            ;;
        --prefer)
            BATCH_MODE=1
            AUTO_STRATEGY="prefer"
            shift
            PREFER_PREFIX="${1:-}"
            [ -z "$PREFER_PREFIX" ] && die "--prefer requires a prefix argument"
            shift
            ;;
        --skip-all)
            BATCH_MODE=1
            AUTO_STRATEGY="skip"
            shift
            ;;
        -h|--help)
            usage
            ;;
        -*)
            die "Unknown option: $1"
            ;;
        *)
            ARCHIVE="$1"
            shift
            ;;
    esac
done

# Main script
[ -z "$ARCHIVE" ] && usage
[ ! -f "$ARCHIVE" ] && die "Archive not found: $ARCHIVE"

if [ "$BATCH_MODE" -eq 1 ]; then
    case "$AUTO_STRATEGY" in
        shortest) echo "Mode: Batch (auto-select shortest paths)";;
        longest) echo "Mode: Batch (auto-select longest paths)";;
        prefer) echo "Mode: Batch (prefer paths starting with: $PREFER_PREFIX)";;
        skip) echo "Mode: Batch (skip all - keep everything)";;
    esac
else
    echo "Mode: Interactive"
fi

echo "=== TAR Archive Deduplicator ==="
echo "Archive: $ARCHIVE"
echo ""

# Detect tar commands
LIST_CMD=$(detect_tar_command "$ARCHIVE")
EXTRACT_CMD=$(detect_extract_command "$ARCHIVE")
CREATE_CMD=$(detect_create_command "$ARCHIVE")

echo "[1/6] Listing archive contents..."
WORK_DIR=$(mktemp -d "/tmp/tar_dedup.XXXXXX")
FILELIST="$WORK_DIR/filelist.txt"
EXCLUDE_LIST="$WORK_DIR/exclude.txt"
touch "$EXCLUDE_LIST"

$LIST_CMD "$ARCHIVE" > "$FILELIST"
TOTAL_FILES=$(wc -l < "$FILELIST")
echo "      Total entries: $TOTAL_FILES"

echo "[2/6] Finding duplicate filenames..."
DUPLICATES="$WORK_DIR/duplicates.txt"
cat "$FILELIST" | grep -v '/$' | sed 's/.*\///' | sort | uniq -c | awk '$1 > 1 {print $2}' > "$DUPLICATES"
DUP_COUNT=$(wc -l < "$DUPLICATES")

if [ "$DUP_COUNT" -eq 0 ]; then
    echo "      No duplicate filenames found."
    exit 0
fi

echo "      Found $DUP_COUNT duplicate filenames"

echo "[3/6] Extracting archive to temporary workspace..."
EXTRACT_DIR="$WORK_DIR/extract"
mkdir -p "$EXTRACT_DIR"
$EXTRACT_CMD "$ARCHIVE" -C "$EXTRACT_DIR" 2>/dev/null || die "Failed to extract archive"

echo "[4/6] Analyzing duplicate files..."
declare -A FILES_TO_REMOVE
GROUPS_PROCESSED=0
IDENTICAL_GROUPS=0

while IFS= read -r basename; do
    # Find all paths with this basename
    PATHS=()
    while IFS= read -r path; do
        # Skip directories
        [ -d "$EXTRACT_DIR/$path" ] && continue
        if [ "$(basename "$path")" = "$basename" ]; then
            PATHS+=("$path")
        fi
    done < "$FILELIST"

    [ ${#PATHS[@]} -lt 2 ] && continue

    GROUPS_PROCESSED=$((GROUPS_PROCESSED + 1))

    # Calculate hashes for all instances
    declare -A PATH_HASHES
    declare -A HASH_PATHS
    ALL_IDENTICAL=1
    FIRST_HASH=""

    for path in "${PATHS[@]}"; do
        full_path="$EXTRACT_DIR/$path"
        if [ -f "$full_path" ]; then
            hash=$(get_file_hash "$full_path")
            PATH_HASHES["$path"]="$hash"

            if [ -z "$FIRST_HASH" ]; then
                FIRST_HASH="$hash"
            elif [ "$hash" != "$FIRST_HASH" ]; then
                ALL_IDENTICAL=0
            fi

            if [ -z "${HASH_PATHS[$hash]:-}" ]; then
                HASH_PATHS["$hash"]="$path"
            else
                HASH_PATHS["$hash"]="${HASH_PATHS[$hash]}"$'\n'"$path"
            fi
        fi
    done

    # If all identical, prompt user or auto-select
    if [ "$ALL_IDENTICAL" -eq 1 ] && [ ${#PATHS[@]} -gt 1 ]; then
        IDENTICAL_GROUPS=$((IDENTICAL_GROUPS + 1))

        # Check if this group should be auto-skipped
        if should_skip_group PATHS; then
            echo "[Group #$IDENTICAL_GROUPS: '$basename'] Auto-skipped (matching skip rule) - keeping all"
            continue
        fi

        echo ""
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "Duplicate group #$IDENTICAL_GROUPS: '$basename'"
        echo "All ${#PATHS[@]} instances have IDENTICAL content (hash: ${FIRST_HASH:0:12}...)"
        echo ""
        echo "Paths found:"
        for i in "${!PATHS[@]}"; do
            echo "  [$((i+1))] ${PATHS[$i]}"
        done

        # Batch mode or interactive
        if [ "$BATCH_MODE" -eq 1 ]; then
            if [ "$AUTO_STRATEGY" = "skip" ]; then
                echo "  → [Batch mode] Keeping all instances (skip)"
                continue
            fi

            KEEP_IDX=$(auto_select_path PATHS "$AUTO_STRATEGY" "${PREFER_PREFIX:-}")
            KEEP_PATH="${PATHS[$KEEP_IDX]}"
            echo "  → [Batch mode] Keeping: $KEEP_PATH"

            for path in "${PATHS[@]}"; do
                if [ "$path" != "$KEEP_PATH" ]; then
                    echo "$path" >> "$EXCLUDE_LIST"
                    FILES_TO_REMOVE["$path"]=1
                    echo "  → [Batch mode] Removing: $path"
                fi
            done
            continue
        fi

        echo ""
        echo "Options:"
        echo "  [1-${#PATHS[@]}] Keep this path (number)"
        echo "  [path] Keep this path (type partial path to match)"
        echo "  [a] Keep all (no deduplication)"
        echo "  [s] Skip this group"
        echo "  [sr] Skip all groups in a root path (e.g., SPOKES/)"
        echo "  [sc] Skip all groups in a child path (e.g., SPOKES/1_THEORY/)"

        while true; do
            read -p "Your choice: " choice < /dev/tty
            # Trim whitespace
            choice=$(echo "$choice" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')

            # Handle empty input
            if [ -z "$choice" ]; then
                echo "Invalid choice. Please enter 1-${#PATHS[@]}, a path, 'a', 's', 'sr', or 'sc'"
                continue
            fi

            # Convert to lowercase for command matching
            choice_lower=$(echo "$choice" | tr '[:upper:]' '[:lower:]')

            if [ "$choice_lower" = "a" ] || [ "$choice_lower" = "s" ]; then
                echo "  → Keeping all instances"
                break
            elif [ "$choice_lower" = "sr" ]; then
                # Skip root path
                mapfile -t ROOT_OPTIONS < <(get_root_paths PATHS)
                if [ ${#ROOT_OPTIONS[@]} -eq 0 ]; then
                    echo "No root paths found in this group"
                    continue
                fi

                echo "Select root path to skip all future groups in:"
                for i in "${!ROOT_OPTIONS[@]}"; do
                    echo "  [$((i+1))] ${ROOT_OPTIONS[$i]}"
                done
                read -p "Root path number (or 'c' to cancel): " root_choice < /dev/tty
                root_choice=$(echo "$root_choice" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')

                if [[ "$root_choice" =~ ^[0-9]+$ ]] && [ "$root_choice" -ge 1 ] && [ "$root_choice" -le ${#ROOT_OPTIONS[@]} ]; then
                    SELECTED_ROOT="${ROOT_OPTIONS[$((root_choice-1))]}"
                    SKIP_ROOT_PATHS+=("$SELECTED_ROOT")
                    echo "  → Will skip all future groups in: $SELECTED_ROOT"
                    echo "  → Keeping all instances in this group"
                    break
                else
                    echo "Cancelled."
                    continue
                fi
            elif [ "$choice_lower" = "sc" ]; then
                # Skip child path
                mapfile -t CHILD_OPTIONS < <(get_child_paths PATHS 2)
                if [ ${#CHILD_OPTIONS[@]} -eq 0 ]; then
                    echo "No child paths found in this group"
                    continue
                fi

                echo "Select child path to skip all future groups in:"
                for i in "${!CHILD_OPTIONS[@]}"; do
                    echo "  [$((i+1))] ${CHILD_OPTIONS[$i]}"
                done
                read -p "Child path number (or 'c' to cancel): " child_choice < /dev/tty
                child_choice=$(echo "$child_choice" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')

                if [[ "$child_choice" =~ ^[0-9]+$ ]] && [ "$child_choice" -ge 1 ] && [ "$child_choice" -le ${#CHILD_OPTIONS[@]} ]; then
                    SELECTED_CHILD="${CHILD_OPTIONS[$((child_choice-1))]}"
                    SKIP_CHILD_PATHS+=("$SELECTED_CHILD")
                    echo "  → Will skip all future groups in: $SELECTED_CHILD"
                    echo "  → Keeping all instances in this group"
                    break
                else
                    echo "Cancelled."
                    continue
                fi
            elif [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le ${#PATHS[@]} ]; then
                # Numeric choice
                KEEP_PATH="${PATHS[$((choice-1))]}"
                echo "  → Keeping: $KEEP_PATH"

                for path in "${PATHS[@]}"; do
                    if [ "$path" != "$KEEP_PATH" ]; then
                        echo "$path" >> "$EXCLUDE_LIST"
                        FILES_TO_REMOVE["$path"]=1
                        echo "  → Removing: $path"
                    fi
                done
                break
            else
                # Try to match as a path (case-insensitive substring match)
                MATCHED_PATHS=()
                for i in "${!PATHS[@]}"; do
                    path_lower=$(echo "${PATHS[$i]}" | tr '[:upper:]' '[:lower:]')
                    if [[ "$path_lower" == *"$choice_lower"* ]]; then
                        MATCHED_PATHS+=("$i")
                    fi
                done

                if [ ${#MATCHED_PATHS[@]} -eq 1 ]; then
                    # Exact match found
                    idx="${MATCHED_PATHS[0]}"
                    KEEP_PATH="${PATHS[$idx]}"
                    echo "  → Keeping: $KEEP_PATH"

                    for path in "${PATHS[@]}"; do
                        if [ "$path" != "$KEEP_PATH" ]; then
                            echo "$path" >> "$EXCLUDE_LIST"
                            FILES_TO_REMOVE["$path"]=1
                            echo "  → Removing: $path"
                        fi
                    done
                    break
                elif [ ${#MATCHED_PATHS[@]} -gt 1 ]; then
                    echo "Ambiguous match. Multiple paths contain '$choice':"
                    for idx in "${MATCHED_PATHS[@]}"; do
                        echo "  [$((idx+1))] ${PATHS[$idx]}"
                    done
                    echo "Please be more specific or use a number."
                else
                    echo "Invalid choice (received: '$choice'). Please enter:"
                    echo "  - A number (1-${#PATHS[@]})"
                    echo "  - Part of a path to match"
                    echo "  - 'a' to keep all"
                    echo "  - 's' to skip this group"
                    echo "  - 'sr' to skip all groups in a root path"
                    echo "  - 'sc' to skip all groups in a child path"
                fi
            fi
        done
    fi

    unset PATH_HASHES
    unset HASH_PATHS

done < "$DUPLICATES"

EXCLUDE_COUNT=$(wc -l < "$EXCLUDE_LIST")

echo ""
echo "[5/6] Summary:"
echo "      Duplicate filename groups: $GROUPS_PROCESSED"
echo "      Groups with identical content: $IDENTICAL_GROUPS"
echo "      Files marked for removal: $EXCLUDE_COUNT"
if [ ${#SKIP_ROOT_PATHS[@]} -gt 0 ]; then
    echo "      Root paths skipped: ${#SKIP_ROOT_PATHS[@]}"
    for path in "${SKIP_ROOT_PATHS[@]}"; do
        echo "        - $path"
    done
fi
if [ ${#SKIP_CHILD_PATHS[@]} -gt 0 ]; then
    echo "      Child paths skipped: ${#SKIP_CHILD_PATHS[@]}"
    for path in "${SKIP_CHILD_PATHS[@]}"; do
        echo "        - $path"
    done
fi

if [ "$EXCLUDE_COUNT" -eq 0 ]; then
    echo ""
    echo "No files to remove. Archive unchanged."
    exit 0
fi

echo ""
echo "[6/6] Creating deduplicated archive..."

# Create new archive name
ARCHIVE_DIR=$(dirname "$ARCHIVE")
ARCHIVE_BASE=$(basename "$ARCHIVE")
ARCHIVE_EXT=""
ARCHIVE_NAME="$ARCHIVE_BASE"

case "$ARCHIVE" in
    *.tar.gz) ARCHIVE_NAME="${ARCHIVE_BASE%.tar.gz}"; ARCHIVE_EXT=".tar.gz";;
    *.tgz) ARCHIVE_NAME="${ARCHIVE_BASE%.tgz}"; ARCHIVE_EXT=".tgz";;
    *.tar.bz2) ARCHIVE_NAME="${ARCHIVE_BASE%.tar.bz2}"; ARCHIVE_EXT=".tar.bz2";;
    *.tar.xz) ARCHIVE_NAME="${ARCHIVE_BASE%.tar.xz}"; ARCHIVE_EXT=".tar.xz";;
    *.tar) ARCHIVE_NAME="${ARCHIVE_BASE%.tar}"; ARCHIVE_EXT=".tar";;
esac

OUTPUT_ARCHIVE="$ARCHIVE_DIR/${ARCHIVE_NAME}_deduped${ARCHIVE_EXT}"

# Create file list excluding removed files
INCLUDE_LIST="$WORK_DIR/include.txt"
while IFS= read -r path; do
    if [ -z "${FILES_TO_REMOVE[$path]:-}" ]; then
        echo "$path" >> "$INCLUDE_LIST"
    fi
done < "$FILELIST"

# Create new archive
$CREATE_CMD "$OUTPUT_ARCHIVE" -C "$EXTRACT_DIR" -T "$INCLUDE_LIST" 2>/dev/null || die "Failed to create deduplicated archive"

ORIGINAL_SIZE=$(stat -c %s "$ARCHIVE" 2>/dev/null || stat -f %z "$ARCHIVE" 2>/dev/null || echo 0)
NEW_SIZE=$(stat -c %s "$OUTPUT_ARCHIVE" 2>/dev/null || stat -f %z "$OUTPUT_ARCHIVE" 2>/dev/null || echo 0)
SAVED=$((ORIGINAL_SIZE - NEW_SIZE))

echo ""
echo "✓ Deduplicated archive created: $OUTPUT_ARCHIVE"
echo "  Original size: $ORIGINAL_SIZE bytes"
echo "  New size: $NEW_SIZE bytes"
echo "  Space saved: $SAVED bytes"
echo ""
echo "To replace the original:"
echo "  mv \"$OUTPUT_ARCHIVE\" \"$ARCHIVE\""
