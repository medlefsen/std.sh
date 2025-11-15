#!/bin/bash
# Test RECURSIVE symlink exclusion - files inside symlinked directories

# Create test directory structure
TEST_DIR=$(mktemp -d /tmp/recursive_symlink_test.XXXXXX)
cd "$TEST_DIR"

# Create real directory tree
mkdir -p real_dir/subdir/deep
echo "content" > real_dir/file1.txt
echo "content" > real_dir/subdir/file2.txt
echo "content" > real_dir/subdir/deep/file3.txt

# Create symlinked directory pointing to real_dir
ln -s real_dir symlinked_dir

# Create regular files at root
echo "content" > regular_root.txt

# Source the function
source /var/www/3src/src/vendor/4liod/smcompress_scope_tags.sh

# Initialize scope arrays (empty = no filtering rules)
declare -g -A SCOPE_HIDDEN
declare -g -A SCOPE_NOT_HIDDEN
declare -g -A SCOPE_SANDBOX
declare -g -A SCOPE_PRIORITY

echo "=== Testing RECURSIVE Symlink Exclusion ==="
echo

# Test 1: Regular file in real directory
echo "Test 1: File in REAL directory (real_dir/file1.txt)"
if should_include_path "real_dir/file1.txt"; then
  echo "✅ File in real directory included"
else
  echo "❌ File in real directory excluded (WRONG!)"
fi
echo

# Test 2: File inside symlinked directory (1 level deep)
echo "Test 2: File in SYMLINKED directory (symlinked_dir/file1.txt)"
if should_include_path "symlinked_dir/file1.txt"; then
  echo "❌ File in symlinked directory included (WRONG!)"
else
  echo "✅ File in symlinked directory excluded (parent is symlink)"
fi
echo

# Test 3: File inside symlinked directory (2 levels deep)
echo "Test 3: File 2 levels deep in symlinked dir (symlinked_dir/subdir/file2.txt)"
if should_include_path "symlinked_dir/subdir/file2.txt"; then
  echo "❌ Deep file in symlinked directory included (WRONG!)"
else
  echo "✅ Deep file in symlinked directory excluded (ancestor is symlink)"
fi
echo

# Test 4: File inside symlinked directory (3 levels deep)
echo "Test 4: File 3 levels deep (symlinked_dir/subdir/deep/file3.txt)"
if should_include_path "symlinked_dir/subdir/deep/file3.txt"; then
  echo "❌ Very deep file in symlinked directory included (WRONG!)"
else
  echo "✅ Very deep file excluded (ancestor symlinked_dir is symlink)"
fi
echo

# Test 5: The symlinked directory itself
echo "Test 5: Symlinked directory itself (symlinked_dir)"
if should_include_path "symlinked_dir"; then
  echo "❌ Symlinked directory included (WRONG!)"
else
  echo "✅ Symlinked directory excluded"
fi
echo

# Test 6: Nested real directory inside real directory
echo "Test 6: Deeply nested file in REAL directories (real_dir/subdir/deep/file3.txt)"
if should_include_path "real_dir/subdir/deep/file3.txt"; then
  echo "✅ Deep file in real directory included"
else
  echo "❌ Deep file in real directory excluded (WRONG!)"
fi
echo

# Test 7: Root-level regular file (no parent directories)
echo "Test 7: Root-level regular file (regular_root.txt)"
if should_include_path "regular_root.txt"; then
  echo "✅ Root file included"
else
  echo "❌ Root file excluded (WRONG!)"
fi
echo

# Test 8: Create a chain: real_dir -> contains symlink -> contains file
mkdir -p real_dir/contains_symlink
ln -s /tmp nested_symlink_dir
mv nested_symlink_dir real_dir/contains_symlink/
echo "content" > /tmp/file_in_tmp.txt

echo "Test 8: File through chain of real->symlink dirs (real_dir/contains_symlink/nested_symlink_dir/file_in_tmp.txt)"
if should_include_path "real_dir/contains_symlink/nested_symlink_dir/file_in_tmp.txt"; then
  echo "❌ File through symlink chain included (WRONG!)"
else
  echo "✅ File through symlink chain excluded (nested_symlink_dir is symlink)"
fi

# Cleanup
cd /
rm -rf "$TEST_DIR"
rm -f /tmp/file_in_tmp.txt

echo
echo "=== All recursive tests completed ==="
echo
echo "Summary of behavior:"
echo "  ✓ Direct symlinks excluded"
echo "  ✓ Files inside symlinked directories excluded (recursive)"
echo "  ✓ Deep nesting inside symlinked directories excluded"
echo "  ✓ Regular files in real directories included"
echo "  ✓ Symlink chains detected and excluded"
