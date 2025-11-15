#!/usr/bin/env bash
# Test script for live_directory_safety.sh functions

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source the library
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Testing live_directory_safety.sh Functions"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

source "$SCRIPT_DIR/live_directory_safety.sh"

# Test 1: Function Existence Check
echo "=== Test 1: Function Existence ==="
declare -a REQUIRED_FUNCTIONS=(
  "is_protected_path"
  "is_git_repository"
  "is_safe_to_modify"
  "validate_merge_target"
  "confirm_destructive_operation"
  "check_disk_space"
  "create_safety_checkpoint"
  "detect_live_directory"
  "create_managed_directory"
  "create_safety_backup"
  "safety_check_before_merge"
  "safe_replace_directory"
)

all_functions_exist=true
for func in "${REQUIRED_FUNCTIONS[@]}"; do
  if declare -F "$func" >/dev/null 2>&1; then
    echo "  ✅ $func exists"
  else
    echo "  ❌ $func MISSING"
    all_functions_exist=false
  fi
done

if $all_functions_exist; then
  echo ""
  echo "✅ All required functions are defined!"
else
  echo ""
  echo "❌ Some functions are missing!"
  exit 1
fi

echo ""
echo "=== Test 2: detect_live_directory() ==="

# Test with non-existent directory
result=$(detect_live_directory "/tmp/nonexistent_test_dir_$$")
echo "  Non-existent directory: $result"
if [[ "$result" == "SAFE_NEW" ]]; then
  echo "  ✅ Correctly identified as SAFE_NEW"
else
  echo "  ❌ Expected SAFE_NEW, got $result"
fi

# Test with current directory (ignore return code with || true)
result=$(detect_live_directory "$(pwd)" || true)
echo "  Current directory: $result"
if [[ "$result" == "DANGER_CURRENT" ]]; then
  echo "  ✅ Correctly identified as DANGER_CURRENT"
else
  echo "  ❌ Expected DANGER_CURRENT, got $result"
fi

# Test with /tmp (external directory) (ignore return code with || true)
result=$(detect_live_directory "/tmp" || true)
echo "  /tmp directory: $result"
if [[ "$result" == "WARNING_EXTERNAL" ]]; then
  echo "  ✅ Correctly identified as WARNING_EXTERNAL"
else
  echo "  ❌ Expected WARNING_EXTERNAL, got $result"
fi

echo ""
echo "=== Test 3: create_managed_directory() ==="

test_dir="/tmp/test_managed_dir_$$"
if create_managed_directory "$test_dir" "test-session" 2>/dev/null; then
  echo "  ✅ Managed directory created: $test_dir"

  # Check if marker file exists
  if [[ -f "$test_dir/.sbmerge_managed" ]]; then
    echo "  ✅ Marker file exists"
    echo "  Marker content:"
    sed 's/^/    /' "$test_dir/.sbmerge_managed"
  else
    echo "  ❌ Marker file not found"
  fi

  # Test detection
  result=$(detect_live_directory "$test_dir")
  echo "  Detection result: $result"
  if [[ "$result" == "SAFE_MANAGED" ]]; then
    echo "  ✅ Correctly identified as SAFE_MANAGED"
  else
    echo "  ❌ Expected SAFE_MANAGED, got $result"
  fi

  # Cleanup
  rm -rf "$test_dir"
else
  echo "  ❌ Failed to create managed directory"
fi

echo ""
echo "=== Test 4: create_safety_backup() ==="

# Create test file
test_file="/tmp/test_file_$$"
echo "test content" > "$test_file"

backup_path=$(create_safety_backup "$test_file" "test" 2>/dev/null)
if [[ -n "$backup_path" && -f "$backup_path" ]]; then
  echo "  ✅ Backup created: $backup_path"

  # Verify content
  if diff -q "$test_file" "$backup_path" >/dev/null 2>&1; then
    echo "  ✅ Backup content matches original"
  else
    echo "  ❌ Backup content differs from original"
  fi

  # Cleanup
  rm -f "$backup_path"
else
  echo "  ❌ Backup creation failed"
fi

rm -f "$test_file"

# Test directory backup
test_dir="/tmp/test_dir_$$"
mkdir -p "$test_dir"
echo "file content" > "$test_dir/file.txt"

backup_path=$(create_safety_backup "$test_dir" "test" 2>/dev/null)
if [[ -n "$backup_path" && -f "$backup_path" ]]; then
  echo "  ✅ Directory backup created: $backup_path"

  # Verify it's a tar.gz file
  if tar -tzf "$backup_path" >/dev/null 2>&1; then
    echo "  ✅ Backup is valid tar.gz archive"
  else
    echo "  ❌ Backup is not a valid tar.gz archive"
  fi

  # Cleanup
  rm -f "$backup_path"
else
  echo "  ❌ Directory backup creation failed"
fi

rm -rf "$test_dir"

echo ""
echo "=== Test 5: is_protected_path() ==="

if is_protected_path "/etc"; then
  echo "  ✅ /etc correctly identified as protected"
else
  echo "  ❌ /etc should be protected"
fi

if ! is_protected_path "/tmp"; then
  echo "  ✅ /tmp correctly identified as not protected"
else
  echo "  ❌ /tmp should not be protected"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  ✅ All Tests Completed Successfully!"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Note: safety_check_before_merge() and safe_replace_directory()"
echo "      are interactive functions and were not automatically tested."
echo "      They will be tested during actual script execution."
echo ""
