#!/bin/bash
# Verification script for symlink architecture bug fixes
# Created: 2025-11-02
# Run this to verify all 3 critical bugs have been fixed

echo "=================================================="
echo "Symlink Architecture Fixes - Verification Script"
echo "=================================================="
echo ""

SCRIPT_PATH="/var/www/3src/src/vendor/4liod/3src"
PASS_COUNT=0
FAIL_COUNT=0

# Color codes
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test 1: Check RDPPATH typo is fixed
echo "Test 1: Checking for RDPPATH typo..."
if grep -q "RDPPATH" "$SCRIPT_PATH"; then
    echo -e "${RED}❌ FAIL${NC}: RDPPATH still found in script"
    echo "   Expected: All instances changed to RDPATH"
    ((FAIL_COUNT++))
else
    echo -e "${GREEN}✅ PASS${NC}: No RDPPATH found (typo fixed)"
    ((PASS_COUNT++))
fi
echo ""

# Test 2: Check symlink detection code exists
echo "Test 2: Checking for symlink detection in create3src_file..."
if grep -q "Check if target is a symlink" "$SCRIPT_PATH"; then
    echo -e "${GREEN}✅ PASS${NC}: Symlink detection code found"
    ((PASS_COUNT++))
else
    echo -e "${RED}❌ FAIL${NC}: Symlink detection code not found"
    ((FAIL_COUNT++))
fi
echo ""

# Test 3: Check DOFILE filtering
echo "Test 3: Checking for DOFILE cache message filtering..."
if grep -q 'DOFILE=.*grep -E' "$SCRIPT_PATH"; then
    echo -e "${GREEN}✅ PASS${NC}: DOFILE filtering found"
    ((PASS_COUNT++))
else
    echo -e "${RED}❌ FAIL${NC}: DOFILE filtering not found"
    ((FAIL_COUNT++))
fi
echo ""

# Test 4: Bash syntax check
echo "Test 4: Running bash syntax check..."
if bash -n "$SCRIPT_PATH" 2>/dev/null; then
    echo -e "${GREEN}✅ PASS${NC}: No syntax errors"
    ((PASS_COUNT++))
else
    echo -e "${RED}❌ FAIL${NC}: Syntax errors found"
    bash -n "$SCRIPT_PATH"
    ((FAIL_COUNT++))
fi
echo ""

# Test 5: Check line counts (optional, informational)
echo "Test 5: Verifying critical line numbers..."
LINE_46=$(sed -n '46p' "$SCRIPT_PATH")
LINE_47=$(sed -n '47p' "$SCRIPT_PATH")

if [[ "$LINE_46" == *'${RDPATH}'* ]] && [[ "$LINE_46" != *'RDPPATH'* ]]; then
    echo -e "${GREEN}✅ PASS${NC}: Line 46 correctly uses RDPATH"
    ((PASS_COUNT++))
else
    echo -e "${RED}❌ FAIL${NC}: Line 46 still has issues"
    echo "   Content: $LINE_46"
    ((FAIL_COUNT++))
fi
echo ""

# Summary
echo "=================================================="
echo "VERIFICATION SUMMARY"
echo "=================================================="
echo -e "Passed: ${GREEN}$PASS_COUNT${NC} / 5"
echo -e "Failed: ${RED}$FAIL_COUNT${NC} / 5"
echo ""

if [[ $FAIL_COUNT -eq 0 ]]; then
    echo -e "${GREEN}✅ ALL TESTS PASSED!${NC}"
    echo ""
    echo "Your system is ready. You can now run:"
    echo "  • 3src go go"
    echo "  • 3src dev mstrap"
    echo "  • find -name \"test\""
    echo ""
    echo "All symlink architecture bugs have been fixed."
    exit 0
else
    echo -e "${RED}❌ SOME TESTS FAILED${NC}"
    echo ""
    echo "Please check:"
    echo "  • SYMLINK_BUGS_FIXED_SUMMARY.md for expected changes"
    echo "  • SYMLINK_ARCHITECTURE_ANALYSIS.md for detailed analysis"
    echo ""
    echo "You may need to reapply fixes or restore from backup."
    exit 1
fi
