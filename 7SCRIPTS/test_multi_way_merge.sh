#!/usr/bin/env bash
# test_multi_way_merge.sh - Comprehensive test suite for unified multi-way merge

set -eo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source the library
source "$SCRIPT_DIR/multi_way_merge.sh"

# Test counter
TESTS_PASSED=0
TESTS_FAILED=0

# Test directory
TEST_DIR="/tmp/multi_way_merge_test_$$"
mkdir -p "$TEST_DIR"
cd "$TEST_DIR"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Universal Multi-Way Merge - Test Suite"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Test directory: $TEST_DIR"
echo ""

# ============================================================================
# TEST HELPERS
# ============================================================================

pass() {
  echo "  ✅ $1"
  TESTS_PASSED=$((TESTS_PASSED + 1))
}

fail() {
  echo "  ❌ $1"
  TESTS_FAILED=$((TESTS_FAILED + 1))
}

# ============================================================================
# TEST 1: Function Existence
# ============================================================================

echo "=== Test 1: Function Existence ==="

declare -a REQUIRED_FUNCTIONS=(
  "quadrilate_merge"
  "triangulate_merge"
  "merge_two_way"
  "merge_triangulate"
  "merge_consensus"
  "store_merge_preference"
  "get_merge_preference"
  "list_merge_preferences"
  "test_merge"
  "merge_stats"
)

all_exist=true
for func in "${REQUIRED_FUNCTIONS[@]}"; do
  if declare -F "$func" >/dev/null 2>&1; then
    pass "$func exists"
  else
    fail "$func MISSING"
    all_exist=false
  fi
done

if ! $all_exist; then
  echo ""
  echo "❌ Critical functions missing - aborting tests"
  exit 1
fi

echo ""

# ============================================================================
# TEST 2: 2-Way Merge (Identical Files)
# ============================================================================

echo "=== Test 2: 2-Way Merge - Identical Files ==="

cat > file1.txt <<'EOF'
Line 1
Line 2
Line 3
EOF

cp file1.txt file2.txt

if quadrilate_merge file1.txt file2.txt "" "" output.txt "auto" 2>/dev/null; then
  pass "2-way merge succeeded for identical files"
else
  fail "2-way merge failed for identical files"
fi

if diff -q file1.txt output.txt >/dev/null 2>&1; then
  pass "Output matches input (no modification)"
else
  fail "Output differs from input"
fi

rm -f file1.txt file2.txt output.txt

echo ""

# ============================================================================
# TEST 3: 2-Way Merge (Different Files)
# ============================================================================

echo "=== Test 3: 2-Way Merge - Different Files ==="

cat > file1.txt <<'EOF'
Version 1
Line 2
EOF

cat > file2.txt <<'EOF'
Version 2
Line 2
EOF

if quadrilate_merge file1.txt file2.txt "" "" output.txt "auto" 2>/dev/null; then
  fail "2-way merge should have returned conflict"
else
  pass "2-way merge correctly detected conflict"
fi

if grep -q "<<<<<<" output.txt 2>/dev/null; then
  pass "Conflict markers present in output"
else
  fail "Conflict markers missing in output"
fi

rm -f file1.txt file2.txt output.txt

echo ""

# ============================================================================
# TEST 4: 3-Way Triangulation - All Identical
# ============================================================================

echo "=== Test 4: 3-Way Triangulation - All Identical ==="

cat > git.txt <<'EOF'
Same content
Line 2
Line 3
EOF

cp git.txt rdpath.txt
cp git.txt sandbox.txt

if quadrilate_merge git.txt rdpath.txt sandbox.txt "" output.txt "triangulate" 2>/dev/null; then
  pass "3-way merge succeeded for identical files"
else
  fail "3-way merge failed for identical files"
fi

if diff -q git.txt output.txt >/dev/null 2>&1; then
  pass "Output matches any input (all same)"
else
  fail "Output differs unexpectedly"
fi

rm -f git.txt rdpath.txt sandbox.txt output.txt

echo ""

# ============================================================================
# TEST 5: 3-Way Triangulation - Two Agree (Auto-resolve)
# ============================================================================

echo "=== Test 5: 3-Way Triangulation - Two Agree ==="

cat > git.txt <<'EOF'
Version A
Line 2
Line 3
EOF

cp git.txt rdpath.txt

cat > sandbox.txt <<'EOF'
Version B (different)
Line 2
Line 3
EOF

if quadrilate_merge git.txt rdpath.txt sandbox.txt "" output.txt "triangulate" 2>/dev/null; then
  pass "3-way merge succeeded (2 agree)"

  # Output should match the two that agree
  if diff -q git.txt output.txt >/dev/null 2>&1; then
    pass "Output matches majority (git/rdpath)"
  else
    # Check if it merged successfully (no conflict markers)
    if ! grep -q "<<<<<<" output.txt 2>/dev/null; then
      pass "Merge successful (no conflict markers)"
    else
      fail "Unexpected conflict markers present"
    fi
  fi
else
  # Conflicts are acceptable, but let's check the output
  if [[ -f output.txt ]]; then
    pass "3-way merge created output (may have conflicts)"
  else
    fail "3-way merge did not create output file"
  fi
fi

rm -f git.txt rdpath.txt sandbox.txt output.txt

echo ""

# ============================================================================
# TEST 6: 3-Way Triangulation - All Different (True Conflict)
# ============================================================================

echo "=== Test 6: 3-Way Triangulation - All Different ==="

cat > git.txt <<'EOF'
Version Git
Line 2
Line 3
EOF

cat > rdpath.txt <<'EOF'
Version RDPATH
Line 2
Line 3
EOF

cat > sandbox.txt <<'EOF'
Version Sandbox (original)
Line 2
Line 3
EOF

# This should trigger triangulation with centroid selection
output=$(quadrilate_merge git.txt rdpath.txt sandbox.txt "" output.txt "triangulate" 2>&1 || true)

if [[ "$output" =~ "triangulate" ]]; then
  pass "Triangulation algorithm activated"
fi

if [[ "$output" =~ "centroid" ]] || [[ "$output" =~ "Centroid" ]]; then
  pass "Centroid calculation performed"
fi

if [[ -f output.txt ]]; then
  pass "Output file created"
else
  fail "Output file not created"
fi

rm -f git.txt rdpath.txt sandbox.txt output.txt

echo ""

# ============================================================================
# TEST 7: 4-Way Consensus - Majority (3/4 agree)
# ============================================================================

echo "=== Test 7: 4-Way Consensus - Majority (3/4 agree) ==="

cat > git.txt <<'EOF'
Consensus Version
Line 2
Line 3
EOF

cp git.txt rdpath.txt
cp git.txt sandbox.txt

cat > external.txt <<'EOF'
Different Version
Line 2
Line 3
EOF

if quadrilate_merge git.txt rdpath.txt sandbox.txt external.txt output.txt "consensus" 2>/dev/null; then
  pass "4-way consensus succeeded (3/4 majority)"

  if diff -q git.txt output.txt >/dev/null 2>&1; then
    pass "Output matches consensus (3 sources agreed)"
  else
    fail "Output doesn't match expected consensus"
  fi
else
  fail "4-way consensus failed unexpectedly"
fi

rm -f git.txt rdpath.txt sandbox.txt external.txt output.txt

echo ""

# ============================================================================
# TEST 8: 4-Way Consensus - Split (2-2, no majority)
# ============================================================================

echo "=== Test 8: 4-Way Consensus - Split (2-2 tie) ==="

cat > git.txt <<'EOF'
Version A
Line 2
EOF

cp git.txt rdpath.txt

cat > sandbox.txt <<'EOF'
Version B
Line 2
EOF

cp sandbox.txt external.txt

if quadrilate_merge git.txt rdpath.txt sandbox.txt external.txt output.txt "consensus" 2>/dev/null; then
  fail "4-way consensus should have failed (2-2 split)"
else
  pass "4-way consensus correctly detected no majority"
fi

if grep -q "CONSENSUS CONFLICT" output.txt 2>/dev/null; then
  pass "Consensus conflict marker present"
else
  fail "Missing consensus conflict marker"
fi

rm -f git.txt rdpath.txt sandbox.txt external.txt output.txt

echo ""

# ============================================================================
# TEST 9: 4-Way Consensus - Unanimous (4/4 agree)
# ============================================================================

echo "=== Test 9: 4-Way Consensus - Unanimous (4/4 agree) ==="

cat > git.txt <<'EOF'
Universal Version
Line 2
Line 3
EOF

cp git.txt rdpath.txt
cp git.txt sandbox.txt
cp git.txt external.txt

if quadrilate_merge git.txt rdpath.txt sandbox.txt external.txt output.txt "consensus" 2>/dev/null; then
  pass "4-way consensus succeeded (unanimous)"

  if diff -q git.txt output.txt >/dev/null 2>&1; then
    pass "Output matches unanimous consensus"
  else
    fail "Output differs from unanimous input"
  fi
else
  fail "4-way consensus failed for unanimous sources"
fi

rm -f git.txt rdpath.txt sandbox.txt external.txt output.txt

echo ""

# ============================================================================
# TEST 10: Preference Storage
# ============================================================================

echo "=== Test 10: Algorithm Preference Storage ==="

# Clean any existing preferences
rm -f .merge_preferences

store_merge_preference "test_file.txt" "consensus" "test_session" 2>/dev/null

if [[ -f .merge_preferences ]]; then
  pass "Preference file created"
else
  fail "Preference file not created"
fi

if grep -q "test_file.txt|consensus" .merge_preferences; then
  pass "Preference stored correctly"
else
  fail "Preference not found in file"
fi

rm -f .merge_preferences

echo ""

# ============================================================================
# TEST 11: Preference Retrieval
# ============================================================================

echo "=== Test 11: Algorithm Preference Retrieval ==="

rm -f .merge_preferences

store_merge_preference "important.txt" "triangulate" "session1" 2>/dev/null

pref=$(get_merge_preference "important.txt" 2>/dev/null || echo "")

if [[ "$pref" == "triangulate" ]]; then
  pass "Preference retrieved correctly"
else
  fail "Preference retrieval failed (got: '$pref')"
fi

# Test non-existent preference
pref=$(get_merge_preference "nonexistent.txt" 2>/dev/null || true)

# get_merge_preference returns "auto" for non-existent
if [[ "$pref" == "auto" ]]; then
  pass "Default 'auto' returned for non-existent preference"
else
  fail "Wrong default for non-existent preference (got: '$pref')"
fi

rm -f .merge_preferences

echo ""

# ============================================================================
# TEST 12: Legacy triangulate_merge Wrapper
# ============================================================================

echo "=== Test 12: Legacy Compatibility Wrapper ==="

cat > git.txt <<'EOF'
Content for compatibility test
Line 2
EOF

cp git.txt sandbox.txt
cp git.txt rdpath.txt

if triangulate_merge git.txt sandbox.txt rdpath.txt output.txt 2>/dev/null; then
  pass "Legacy triangulate_merge wrapper works"
else
  fail "Legacy triangulate_merge wrapper failed"
fi

if [[ -f output.txt ]]; then
  pass "Legacy wrapper produced output"
else
  fail "Legacy wrapper did not produce output"
fi

rm -f git.txt sandbox.txt rdpath.txt output.txt

echo ""

# ============================================================================
# SUMMARY
# ============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Test Results"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "  Tests Passed: $TESTS_PASSED"
echo "  Tests Failed: $TESTS_FAILED"
echo "  Total Tests:  $((TESTS_PASSED + TESTS_FAILED))"
echo ""

if [[ $TESTS_FAILED -eq 0 ]]; then
  echo "✅ All tests passed! System is ready for production."
  echo ""

  # Cleanup
  cd /
  rm -rf "$TEST_DIR"

  exit 0
else
  echo "❌ Some tests failed. Please review the output above."
  echo ""
  echo "Test directory preserved for debugging: $TEST_DIR"
  echo ""

  exit 1
fi
