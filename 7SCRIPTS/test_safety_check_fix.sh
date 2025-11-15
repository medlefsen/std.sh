#!/usr/bin/env bash
# test_safety_check_fix.sh - Verify safety check fix

set -eo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source the safety functions
source "$SCRIPT_DIR/live_directory_safety.sh"

# Test counter
TESTS_PASSED=0
TESTS_FAILED=0

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Safety Check Fix - Test Suite"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

pass() {
  echo "  ✅ $1"
  TESTS_PASSED=$((TESTS_PASSED + 1))
}

fail() {
  echo "  ❌ $1"
  TESTS_FAILED=$((TESTS_FAILED + 1))
}

# ============================================================================
# TEST 1: Verify /tmp detection (may be DANGER_CURRENT if we're in /tmp)
# ============================================================================

echo "=== Test 1: System /tmp Detection ==="

current_dir=$(pwd)
status=$(detect_live_directory "/tmp" || true)

# If we're running from /tmp, it will be DANGER_CURRENT
if [[ "$current_dir" == "/tmp" ]]; then
  if [[ "$status" == "DANGER_CURRENT" ]]; then
    pass "/tmp correctly detected as DANGER_CURRENT (we're in /tmp)"
  else
    fail "/tmp should be DANGER_CURRENT when running from /tmp, got: $status"
  fi
else
  # If running from elsewhere, /tmp is WARNING_EXTERNAL
  if [[ "$status" == "WARNING_EXTERNAL" ]]; then
    pass "/tmp correctly detected as WARNING_EXTERNAL"
  else
    fail "/tmp should be WARNING_EXTERNAL, got: $status"
  fi
fi

echo ""

# ============================================================================
# TEST 2: Verify new directory is SAFE_NEW
# ============================================================================

echo "=== Test 2: New Directory Detection ==="

TEST_DIR="/tmp/test_safety_$$_nonexistent"
status=$(detect_live_directory "$TEST_DIR" || true)
if [[ "$status" == "SAFE_NEW" ]]; then
  pass "Nonexistent directory correctly detected as SAFE_NEW"
else
  fail "Nonexistent directory should be SAFE_NEW, got: $status"
fi

echo ""

# ============================================================================
# TEST 3: Create managed directory and verify SAFE_MANAGED
# ============================================================================

echo "=== Test 3: Managed Directory Creation ==="

TEST_DIR="/tmp/test_safety_$$_managed"
create_managed_directory "$TEST_DIR" "test_session" 2>/dev/null

if [[ -f "$TEST_DIR/.sbmerge_managed" ]]; then
  pass "Managed marker file created"
else
  fail "Managed marker file not created"
fi

status=$(detect_live_directory "$TEST_DIR" || true)
if [[ "$status" == "SAFE_MANAGED" ]]; then
  pass "Managed directory correctly detected as SAFE_MANAGED"
else
  fail "Managed directory should be SAFE_MANAGED, got: $status"
fi

# Cleanup
rm -rf "$TEST_DIR"

echo ""

# ============================================================================
# TEST 4: Verify unmanaged existing directory is WARNING_EXTERNAL
# ============================================================================

echo "=== Test 4: Unmanaged Existing Directory ==="

TEST_DIR="/tmp/test_safety_$$_unmanaged"
mkdir -p "$TEST_DIR"

status=$(detect_live_directory "$TEST_DIR" || true)
if [[ "$status" == "WARNING_EXTERNAL" ]]; then
  pass "Unmanaged existing directory correctly detected as WARNING_EXTERNAL"
else
  fail "Unmanaged existing directory should be WARNING_EXTERNAL, got: $status"
fi

# Cleanup
rm -rf "$TEST_DIR"

echo ""

# ============================================================================
# TEST 5: Simulate the fix scenario
# ============================================================================

echo "=== Test 5: Fix Scenario Simulation ==="

# Simulate what the fixed code does:
# 1. Create directory (like mktemp -d)
TEST_DIR="/tmp/sandbox_repo_test_$$"
mkdir -p "$TEST_DIR"

# 2. Mark as managed (the FIX)
create_managed_directory "$TEST_DIR" "test_session" 2>/dev/null

# 3. Safety check (should be SAFE_MANAGED)
status=$(detect_live_directory "$TEST_DIR" || true)
if [[ "$status" == "SAFE_MANAGED" ]]; then
  pass "Fix scenario: Directory correctly marked and detected as SAFE_MANAGED"
else
  fail "Fix scenario: Expected SAFE_MANAGED, got: $status"
fi

# Cleanup
rm -rf "$TEST_DIR"

echo ""

# ============================================================================
# TEST 6: Verify marker file contains expected metadata
# ============================================================================

echo "=== Test 6: Marker File Metadata ==="

TEST_DIR="/tmp/test_safety_$$_metadata"
create_managed_directory "$TEST_DIR" "test_session_123" 2>/dev/null

marker_file="$TEST_DIR/.sbmerge_managed"

if grep -q "Session: test_session_123" "$marker_file"; then
  pass "Marker file contains session name"
else
  fail "Marker file missing session name"
fi

if grep -q "User: $(whoami)" "$marker_file"; then
  pass "Marker file contains username"
else
  fail "Marker file missing username"
fi

if grep -q "Created:" "$marker_file"; then
  pass "Marker file contains creation timestamp"
else
  fail "Marker file missing timestamp"
fi

# Cleanup
rm -rf "$TEST_DIR"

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
  echo "✅ All tests passed! Safety check fix is working correctly."
  echo ""
  exit 0
else
  echo "❌ Some tests failed. Please review the output above."
  echo ""
  exit 1
fi
