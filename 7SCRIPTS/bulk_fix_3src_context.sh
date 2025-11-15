#!/bin/bash
# Bulk fix for 3SRC_CONTEXT → SRC_CONTEXT variable name issue
# Variable names in bash cannot start with a digit
#
# Usage:
#   ./bulk_fix_3src_context.sh [target_directory]
#
# If no directory specified, uses current directory

set -euo pipefail

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

TARGET_DIR="${1:-.}"
DRY_RUN="${DRY_RUN:-0}"

echo -e "${BLUE}╔════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║  Bulk Fix: 3SRC_CONTEXT → SRC_CONTEXT                         ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}Target directory:${NC} $TARGET_DIR"
echo ""

# Validate target directory
if [[ ! -d "$TARGET_DIR" ]]; then
    echo -e "${RED}Error: Directory '$TARGET_DIR' not found${NC}"
    exit 1
fi

# Exclusion patterns (paths to skip)
EXCLUDE_PATTERNS=(
    "*/ARCHIVE/*"
    "*/.encoding_backups_*/*"
    "*/backup_*/*"
    "*/.git/*"
    "*/workspace_*/*"
    "*.backup*"
    "*.old"
    "*~"
    "*/PIC/pre/*"
    "*/PIC/int/*"
)

# File patterns to process
FILE_PATTERNS=(
    "*.3src"
    "*.4liod"
    "*.sh"
    "do.3src"
)

echo -e "${BLUE}Scanning for files with 3SRC_CONTEXT...${NC}"
echo ""

# Build find command with exclusions
FIND_CMD="find \"$TARGET_DIR\" -type f \("

# Add file patterns
for i in "${!FILE_PATTERNS[@]}"; do
    if [[ $i -gt 0 ]]; then
        FIND_CMD+=" -o"
    fi
    FIND_CMD+=" -name \"${FILE_PATTERNS[$i]}\""
done
FIND_CMD+=" \)"

# Add exclusions
for pattern in "${EXCLUDE_PATTERNS[@]}"; do
    FIND_CMD+=" ! -path \"$pattern\""
done

# Find files containing 3SRC_CONTEXT
FILES_TO_FIX=()
while IFS= read -r -d '' file; do
    if grep -q '3SRC_CONTEXT' "$file" 2>/dev/null; then
        FILES_TO_FIX+=("$file")
    fi
done < <(eval "$FIND_CMD -print0" 2>/dev/null)

if [[ ${#FILES_TO_FIX[@]} -eq 0 ]]; then
    echo -e "${GREEN}✓ No files need fixing (all clean!)${NC}"
    exit 0
fi

echo -e "${YELLOW}Found ${#FILES_TO_FIX[@]} file(s) to fix:${NC}"
echo ""

# Show files to be fixed
for file in "${FILES_TO_FIX[@]}"; do
    count=$(grep -c '3SRC_CONTEXT' "$file" || true)
    echo -e "  ${BLUE}→${NC} $file ${YELLOW}($count occurrence(s))${NC}"
done

echo ""

if [[ "$DRY_RUN" == "1" ]]; then
    echo -e "${YELLOW}DRY RUN MODE - No changes will be made${NC}"
    echo -e "${YELLOW}Set DRY_RUN=0 to apply changes${NC}"
    exit 0
fi

# Ask for confirmation
read -p "Apply fixes to these files? [y/N] " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${RED}Aborted by user${NC}"
    exit 1
fi

echo ""
echo -e "${BLUE}Applying fixes...${NC}"
echo ""

FIXED_COUNT=0
ERROR_COUNT=0

for file in "${FILES_TO_FIX[@]}"; do
    echo -n "  Processing: $(basename "$file")... "

    # Create backup
    cp "$file" "$file.bak.3src_context" 2>/dev/null || true

    # Apply sed replacements
    if sed -i \
        -e 's/\bexport 3SRC_CONTEXT=/export SRC_CONTEXT=/g' \
        -e 's/\${SRC_CONTEXT:-}/${SRC_CONTEXT:-}/g' \
        -e 's/\$SRC_CONTEXT/$SRC_CONTEXT/g' \
        "$file" 2>/dev/null; then

        # Verify the fix
        if ! grep -q '3SRC_CONTEXT' "$file" 2>/dev/null; then
            echo -e "${GREEN}✓ Fixed${NC}"
            ((FIXED_COUNT++))
            # Remove backup if successful
            rm -f "$file.bak.3src_context"
        else
            echo -e "${YELLOW}⚠ Partial (some instances remain)${NC}"
            ((FIXED_COUNT++))
        fi
    else
        echo -e "${RED}✗ Error${NC}"
        ((ERROR_COUNT++))
        # Restore backup on error
        if [[ -f "$file.bak.3src_context" ]]; then
            mv "$file.bak.3src_context" "$file"
        fi
    fi
done

echo ""
echo -e "${BLUE}╔════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║  Summary                                                       ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════════╝${NC}"
echo -e "${GREEN}  ✓ Fixed:${NC} $FIXED_COUNT file(s)"
if [[ $ERROR_COUNT -gt 0 ]]; then
    echo -e "${RED}  ✗ Errors:${NC} $ERROR_COUNT file(s)"
fi
echo ""

# Verify no instances remain (in fixed files)
REMAINING=$(find "$TARGET_DIR" -type f \( -name "*.3src" -o -name "*.4liod" -o -name "*.sh" \) \
    ! -path "*/ARCHIVE/*" \
    ! -path "*/.encoding_backups_*/*" \
    ! -path "*/backup_*/*" \
    ! -name "*.bak.*" \
    -exec grep -l '3SRC_CONTEXT' {} \; 2>/dev/null | wc -l)

if [[ $REMAINING -gt 0 ]]; then
    echo -e "${YELLOW}⚠ Note: $REMAINING active file(s) still contain 3SRC_CONTEXT${NC}"
    echo -e "${YELLOW}  (May be in comments, documentation, or excluded paths)${NC}"
else
    echo -e "${GREEN}✓ All active files successfully updated!${NC}"
fi

echo ""
echo -e "${BLUE}Done!${NC}"
