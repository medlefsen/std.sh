#!/bin/bash
# Debug why parent symlink check isn't working

TEST_DIR=$(mktemp -d /tmp/debug_symlink.XXXXXX)
cd "$TEST_DIR"

mkdir -p real_dir
echo "content" > real_dir/file1.txt
ln -s real_dir symlinked_dir

echo "=== Debug Symlink Detection ==="
echo "Current directory: $(pwd)"
echo

# Test filesystem checks directly
echo "Test 1: Is 'symlinked_dir' a symlink?"
if [[ -L "symlinked_dir" ]]; then
  echo "✅ YES - symlinked_dir is detected as symlink"
else
  echo "❌ NO - symlinked_dir NOT detected as symlink"
fi
echo

echo "Test 2: Is 'symlinked_dir/file1.txt' a symlink?"
if [[ -L "symlinked_dir/file1.txt" ]]; then
  echo "✅ YES - file is symlink"
else  
  echo "❌ NO - file is NOT a symlink (correct)"
fi
echo

# Test string manipulation
path="symlinked_dir/file1.txt"
parent="${path%/*}"

echo "Test 3: String manipulation"
echo "  path = '$path'"
echo "  parent = '$parent'"
echo

echo "Test 4: Is parent '$parent' a symlink?"
if [[ -L "$parent" ]]; then
  echo "✅ YES - parent detected as symlink"
else
  echo "❌ NO - parent NOT detected as symlink"
fi
echo

# Now test with the actual function
source /var/www/3src/src/vendor/4liod/smcompress_scope_tags.sh

declare -g -A SCOPE_HIDDEN
declare -g -A SCOPE_NOT_HIDDEN
declare -g -A SCOPE_SANDBOX
declare -g -A SCOPE_PRIORITY

echo "Test 5: Call should_include_path('symlinked_dir/file1.txt')"
if should_include_path "symlinked_dir/file1.txt"; then
  echo "❌ File in symlinked dir was INCLUDED"
else
  echo "✅ File in symlinked dir was EXCLUDED"
fi

# Cleanup
cd /
rm -rf "$TEST_DIR"
