#!/bin/bash
# Test symlink exclusion in should_include_path()

# Create test directory structure
TEST_DIR=$(mktemp -d /tmp/symlink_test.XXXXXX)
cd "$TEST_DIR"

# Create files and directories
mkdir -p DOCS/internal
echo "content" > DOCS/internal/file.txt
echo "content" > regular_file.txt

# Create symlinks
ln -s DOCS/internal/file.txt symlinked_file.txt
ln -s DOCS symlinked_directory
ln -s /etc/passwd external_symlink.txt

# Source the function
source /var/www/3src/src/vendor/4liod/smcompress_scope_tags.sh

# Initialize scope arrays (empty = no filtering rules)
declare -g -A SCOPE_HIDDEN
declare -g -A SCOPE_NOT_HIDDEN
declare -g -A SCOPE_SANDBOX
declare -g -A SCOPE_PRIORITY

echo "=== Testing Symlink Exclusion ==="
echo

# Test 1: Regular file should be included
echo "Test 1: Regular file"
if should_include_path "regular_file.txt"; then
  echo "✅ Regular file included"
else
  echo "❌ Regular file excluded (WRONG!)"
fi
echo

# Test 2: Symlinked file should be excluded
echo "Test 2: Symlinked file (pointing to DOCS/internal/file.txt)"
if should_include_path "symlinked_file.txt"; then
  echo "❌ Symlinked file included (WRONG!)"
else
  echo "✅ Symlinked file excluded"
fi
echo

# Test 3: Symlinked directory should be excluded
echo "Test 3: Symlinked directory (pointing to DOCS)"
if should_include_path "symlinked_directory"; then
  echo "❌ Symlinked directory included (WRONG!)"
else
  echo "✅ Symlinked directory excluded"
fi
echo

# Test 4: External symlink should be excluded
echo "Test 4: External symlink (pointing to /etc/passwd)"
if should_include_path "external_symlink.txt"; then
  echo "❌ External symlink included (WRONG!)"
else
  echo "✅ External symlink excluded (security!)"
fi
echo

# Test 5: File INSIDE a regular directory (not symlinked parent)
echo "Test 5: Regular file in regular directory"
if should_include_path "DOCS/internal/file.txt"; then
  echo "✅ File in regular directory included"
else
  echo "❌ File excluded (WRONG!)"
fi
echo

# Test 6: Priority path that is a symlink (symlink check overrides priority)
echo "Test 6: Symlink marked as PRIORITY (symlink exclusion should win)"
SCOPE_PRIORITY["symlinked_file.txt"]=1
if should_include_path "symlinked_file.txt"; then
  echo "❌ Priority symlink included (SECURITY RISK!)"
else
  echo "✅ Priority symlink still excluded (security first!)"
fi
echo

# Test 7: Performance check - no scope rules configured
echo "Test 7: Symlink with no scope rules (should still be excluded)"
unset SCOPE_PRIORITY["symlinked_file.txt"]
if should_include_path "symlinked_file.txt"; then
  echo "❌ Symlink included when no scope rules (WRONG!)"
else
  echo "✅ Symlink excluded even with no scope rules"
fi

# Cleanup
cd /
rm -rf "$TEST_DIR"

echo
echo "=== All tests completed ==="
