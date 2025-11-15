#!/bin/bash
# fix_encoding_iconv.sh - Fix double-encoded UTF-8 files
# This fixes files that were written as UTF-8 but interpreted as latin1

set -euo pipefail

ROOT_DIR="${1:-/home/cam/4liod/CORE}"
DRY_RUN="${2:-false}"
BACKUP_DIR="${ROOT_DIR}/.encoding_backups_$(date +%Y%m%d_%H%M%S)"

GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
NC='\033[0m'

total=0
fixed=0
skipped=0

echo -e "${CYAN}[INFO]${NC} Processing: $ROOT_DIR"
echo -e "${CYAN}[INFO]${NC} Dry run: $DRY_RUN"

if [[ "$DRY_RUN" == "false" ]]; then
    mkdir -p "$BACKUP_DIR"
    echo -e "${CYAN}[INFO]${NC} Backup: $BACKUP_DIR"
fi

echo ""

# Function to check if file has encoding issues
has_encoding_issues() {
    local file="$1"
    # Check for common mojibake patterns
    if grep -q $'Ã\|â\|ð' "$file" 2>/dev/null; then
        return 0  # Has issues
    fi
    return 1  # No issues
}

# Function to fix a single file
fix_file() {
    local file="$1"
    local temp_file="${file}.encoding_temp"

    if ! has_encoding_issues "$file"; then
        return 1  # Skip, no issues
    fi

    if [[ "$DRY_RUN" == "true" ]]; then
        echo -e "${YELLOW}[DRY-RUN]${NC} Would fix: $file"
        return 0
    fi

    # Create backup
    local rel_path="${file#$ROOT_DIR/}"
    local backup_path="$BACKUP_DIR/$rel_path"
    mkdir -p "$(dirname "$backup_path")"
    cp "$file" "$backup_path"

    # The trick: treat the UTF-8 file as if it were latin1, then convert to UTF-8
    # This reverses the double-encoding
    if iconv -f UTF-8 -t LATIN1 "$file" 2>/dev/null | iconv -f UTF-8 -t UTF-8 > "$temp_file" 2>/dev/null; then
        mv "$temp_file" "$file"
        echo -e "${GREEN}[FIXED]${NC} $file"
        return 0
    else
        # If that doesn't work, try without the intermediate step
        rm -f "$temp_file"
        return 1
    fi
}

# Find and process files
find "$ROOT_DIR" -type f \( -name "*.3src" -o -name "*.4liod" -o -name "*.sh" -o -name "*.md" -o -name "*.inc" \) \
    ! -path "*/.encoding_backups_*" \
    ! -name ".*" | while read -r file; do

    ((total++))

    if fix_file "$file"; then
        ((fixed++))
    else
        ((skipped++))
    fi

    # Progress
    if (( total % 50 == 0 )); then
        echo -e "${CYAN}[PROGRESS]${NC} Processed: $total files..."
    fi
done

echo ""
echo -e "${CYAN}[SUMMARY]${NC}"
echo "  Total files: $total"
echo "  Fixed: $fixed"
echo "  Skipped: $skipped"

if [[ "$DRY_RUN" == "false" && -d "$BACKUP_DIR" ]]; then
    echo "  Backup: $BACKUP_DIR"
fi

echo ""
