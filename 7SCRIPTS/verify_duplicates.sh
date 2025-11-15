#!/bin/bash
# verify_duplicates.sh - Safe verification before any deletions
# Part of ROMiii-ALIOD structure audit - Phase 1
# NO DELETIONS PERFORMED - Only analysis

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() { echo -e "${GREEN}[VERIFY]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*"; }
info() { echo -e "${BLUE}[INFO]${NC} $*"; }

cd /home/cam/4liod

REPORT="/tmp/duplication_verification_$(date +%Y%m%d_%H%M%S).txt"

log "Starting safe duplication verification..."
log "Report will be saved to: $REPORT"

{
echo "# ROMiii-ALIOD Duplication Verification Report"
echo "# Generated: $(date)"
echo "# Directory: $(pwd)"
echo ""

# ============================================================================
echo "## 1. VERIFYING src/ DIRECTORY DUPLICATION"
echo "============================================================================"
echo ""

if [ -d "src/mnt_collection" ] && [ -d "src/docs" ]; then
    echo "### Comparing: src/mnt_collection/ vs src/docs/"
    if diff -rq src/mnt_collection/ src/docs/ > /tmp/diff_src_docs.txt 2>&1; then
        echo "✅ IDENTICAL - Safe to delete src/docs/"
        echo ""
    else
        echo "⚠️  DIFFERENCES FOUND:"
        cat /tmp/diff_src_docs.txt
        echo ""
        echo "❌ NOT SAFE TO DELETE - Manual review required"
        echo ""
    fi
else
    echo "⚠️  One or both directories not found"
    [ ! -d "src/mnt_collection" ] && echo "  Missing: src/mnt_collection/"
    [ ! -d "src/docs" ] && echo "  Missing: src/docs/"
fi

echo ""

if [ -d "src/mnt_collection" ] && [ -d "1R/3SRC/phase/src/mnt_collection" ]; then
    echo "### Comparing: src/mnt_collection/ vs 1R/3SRC/phase/src/mnt_collection/"
    if diff -rq src/mnt_collection/ 1R/3SRC/phase/src/mnt_collection/ > /tmp/diff_phase_mnt.txt 2>&1; then
        echo "✅ IDENTICAL - Safe to delete 1R/3SRC/phase/src/mnt_collection/"
        echo ""
    else
        echo "⚠️  DIFFERENCES FOUND:"
        cat /tmp/diff_phase_mnt.txt
        echo ""
        echo "❌ NOT SAFE TO DELETE - Manual review required"
        echo ""
    fi
else
    echo "⚠️  One or both directories not found"
    [ ! -d "src/mnt_collection" ] && echo "  Missing: src/mnt_collection/"
    [ ! -d "1R/3SRC/phase/src/mnt_collection" ] && echo "  Missing: 1R/3SRC/phase/src/mnt_collection/"
fi

echo ""

if [ -d "src/docs" ] && [ -d "1R/3SRC/phase/src/docs" ]; then
    echo "### Comparing: src/docs/ vs 1R/3SRC/phase/src/docs/"
    if diff -rq src/docs/ 1R/3SRC/phase/src/docs/ > /tmp/diff_phase_docs.txt 2>&1; then
        echo "✅ IDENTICAL - Safe to delete 1R/3SRC/phase/src/docs/"
        echo ""
    else
        echo "⚠️  DIFFERENCES FOUND:"
        cat /tmp/diff_phase_docs.txt
        echo ""
        echo "❌ NOT SAFE TO DELETE - Manual review required"
        echo ""
    fi
else
    echo "⚠️  One or both directories not found"
fi

echo ""
echo "### Space Analysis:"
if [ -d "src/docs" ]; then
    echo "  src/docs/ size: $(du -sh src/docs/ 2>/dev/null | cut -f1)"
fi
if [ -d "1R/3SRC/phase/src" ]; then
    echo "  1R/3SRC/phase/src/ size: $(du -sh 1R/3SRC/phase/src/ 2>/dev/null | cut -f1)"
fi

# ============================================================================
echo ""
echo "## 2. VERIFYING arc/spark/src/ MARKDOWN DUPLICATES"
echo "============================================================================"
echo ""

cd arc/spark/src/

if [ -f "documented_centric_main_menu_program.md" ] && [ -f "markdown document.md" ]; then
    echo "### Comparing: documented_centric_main_menu_program.md vs 'markdown document.md'"
    if diff -q "documented_centric_main_menu_program.md" "markdown document.md" > /dev/null 2>&1; then
        echo "✅ IDENTICAL - Safe to delete 'markdown document.md'"
        echo "  Size: $(stat -c%s "markdown document.md" 2>/dev/null || echo "unknown") bytes"
    else
        echo "⚠️  DIFFERENCES FOUND - NOT SAFE TO DELETE"
    fi
else
    echo "⚠️  Files not found"
fi

echo ""

if [ -f "documented_centric_main_menu_program.md" ] && [ -f "markdown_document.md" ]; then
    echo "### Comparing: documented_centric_main_menu_program.md vs markdown_document.md"
    if diff -q "documented_centric_main_menu_program.md" "markdown_document.md" > /dev/null 2>&1; then
        echo "✅ IDENTICAL - Safe to delete markdown_document.md"
        echo "  Size: $(stat -c%s "markdown_document.md" 2>/dev/null || echo "unknown") bytes"
    else
        echo "⚠️  DIFFERENCES FOUND - NOT SAFE TO DELETE"
    fi
else
    echo "⚠️  Files not found"
fi

echo ""

if [ -f "software-documentation.md" ] && [ -f "software-documentation (1).md" ]; then
    echo "### Comparing: software-documentation.md vs 'software-documentation (1).md'"
    if diff -q "software-documentation.md" "software-documentation (1).md" > /dev/null 2>&1; then
        echo "✅ IDENTICAL - Safe to delete 'software-documentation (1).md'"
        echo "  Size: $(stat -c%s "software-documentation (1).md" 2>/dev/null || echo "unknown") bytes"
    else
        echo "⚠️  DIFFERENCES FOUND - NOT SAFE TO DELETE"
    fi
else
    echo "⚠️  Files not found"
fi

cd - > /dev/null

# ============================================================================
echo ""
echo "## 3. VERIFYING TIMESTAMPED REPORTS"
echo "============================================================================"
echo ""

cd 1R/3SRC/

echo "### path_fixes_report_*.md files:"
PATH_FIXES_COUNT=$(ls path_fixes_report_*.md 2>/dev/null | wc -l || echo "0")
echo "  Total found: $PATH_FIXES_COUNT"

if [ "$PATH_FIXES_COUNT" -gt 0 ]; then
    echo "  Checking if all are identical..."
    UNIQUE_MD5=$(md5sum path_fixes_report_*.md 2>/dev/null | awk '{print $1}' | sort -u | wc -l)
    if [ "$UNIQUE_MD5" -eq 1 ]; then
        echo "  ✅ ALL IDENTICAL (MD5 match)"
        LATEST=$(ls -t path_fixes_report_*.md | head -1)
        echo "  Keep: $LATEST"
        echo "  Can delete: $(($PATH_FIXES_COUNT - 1)) files"
        echo "  Space savings: $(du -sh path_fixes_report_*.md 2>/dev/null | tail -1 | cut -f1)"
    else
        echo "  ⚠️  DIFFERENCES FOUND - $UNIQUE_MD5 unique versions"
        echo "  NOT SAFE TO DELETE - Manual review required"
    fi
fi

echo ""

echo "### symlinks_report_*.md files:"
SYMLINKS_COUNT=$(ls symlinks_report_*.md 2>/dev/null | wc -l || echo "0")
echo "  Total found: $SYMLINKS_COUNT"

if [ "$SYMLINKS_COUNT" -gt 0 ]; then
    echo "  Checking if all are identical..."
    UNIQUE_MD5=$(md5sum symlinks_report_*.md 2>/dev/null | awk '{print $1}' | sort -u | wc -l)
    if [ "$UNIQUE_MD5" -eq 1 ]; then
        echo "  ✅ ALL IDENTICAL (MD5 match)"
        LATEST=$(ls -t symlinks_report_*.md | head -1)
        echo "  Keep: $LATEST"
        echo "  Can delete: $(($SYMLINKS_COUNT - 1)) files"
        echo "  Space savings: $(du -sh symlinks_report_*.md 2>/dev/null | tail -1 | cut -f1)"
    else
        echo "  ⚠️  DIFFERENCES FOUND - $UNIQUE_MD5 unique versions"
        echo "  NOT SAFE TO DELETE - Manual review required"
    fi
fi

echo ""

echo "### repair_plan_*.md files:"
REPAIR_COUNT=$(ls repair_plan_*.md 2>/dev/null | wc -l || echo "0")
echo "  Total found: $REPAIR_COUNT"

if [ "$REPAIR_COUNT" -gt 0 ]; then
    echo "  Checking if all are identical..."
    UNIQUE_MD5=$(md5sum repair_plan_*.md 2>/dev/null | awk '{print $1}' | sort -u | wc -l)
    if [ "$UNIQUE_MD5" -eq 1 ]; then
        echo "  ✅ ALL IDENTICAL (MD5 match)"
        LATEST=$(ls -t repair_plan_*.md | head -1)
        echo "  Keep: $LATEST"
        echo "  Can delete: $(($REPAIR_COUNT - 1)) files"
    else
        echo "  ⚠️  DIFFERENCES FOUND - $UNIQUE_MD5 unique versions"
        echo "  NOT SAFE TO DELETE - Manual review required"
    fi
fi

cd - > /dev/null

# ============================================================================
echo ""
echo "## 4. SUMMARY & RECOMMENDATIONS"
echo "============================================================================"
echo ""

echo "### Safe to Delete (after archival):"
echo ""
echo "If verification passed above, these can be safely removed:"
echo ""
echo "1. src/docs/                          [if identical to src/mnt_collection/]"
echo "2. 1R/3SRC/phase/src/                 [if identical to src/mnt_collection/]"
echo "3. arc/spark/src/'markdown document.md'   [if identical]"
echo "4. arc/spark/src/markdown_document.md     [if identical]"
echo "5. arc/spark/src/'software-documentation (1).md'  [if identical]"
echo "6. 1R/3SRC/path_fixes_report_* (keep latest only)"
echo "7. 1R/3SRC/symlinks_report_* (keep latest only)"
echo "8. 1R/3SRC/repair_plan_* (keep latest only)"
echo ""

echo "### Estimated Space Savings:"
echo ""
SPACE_DOCS=$(du -sh src/docs 2>/dev/null | cut -f1 || echo "N/A")
SPACE_PHASE=$(du -sh 1R/3SRC/phase/src 2>/dev/null | cut -f1 || echo "N/A")
SPACE_REPORTS=$(du -sh 1R/3SRC/*_report_*.md 1R/3SRC/repair_plan_*.md 2>/dev/null | tail -1 | cut -f1 || echo "N/A")

echo "  src/docs/: $SPACE_DOCS"
echo "  1R/3SRC/phase/src/: $SPACE_PHASE"
echo "  Timestamped reports: $SPACE_REPORTS"
echo "  arc/spark/src duplicates: ~72 KB"
echo ""

echo "### Next Steps:"
echo ""
echo "1. Review this report carefully"
echo "2. If all verifications passed (✅), proceed to Phase 2: safe_archive.sh"
echo "3. If warnings (⚠️) found, investigate manually before proceeding"
echo "4. Never delete without archival backup first"
echo ""

echo "============================================================================"
echo "Report saved to: $REPORT"
echo "============================================================================"

} | tee "$REPORT"

log "Verification complete!"
log "Review report at: $REPORT"

# Return exit code based on whether any warnings were found
if grep -q "⚠️" "$REPORT" || grep -q "❌" "$REPORT"; then
    warn "Warnings or errors found - manual review required before deletion"
    exit 1
else
    log "All verifications passed - safe to proceed to archival phase"
    exit 0
fi
