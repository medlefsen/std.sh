#!/bin/bash
# Comprehensive test of should_include_path logic

# Source the file
source /var/www/3src/src/vendor/4liod/smcompress_scope_tags.sh

# Initialize test arrays
declare -g -A SCOPE_HIDDEN
declare -g -A SCOPE_NOT_HIDDEN  
declare -g -A SCOPE_SANDBOX
declare -g -A SCOPE_PRIORITY

echo "=== Testing should_include_path() ===="
echo

# Test 1: Root-level file (no slashes) - THE BUG CASE
echo "Test 1: Root-level file with no scope rules"
SCOPE_HIDDEN=()
SCOPE_NOT_HIDDEN=()
if should_include_path "CONTEXT_VALIDATION.log"; then
  echo "✅ Root file included (default)"
else
  echo "❌ Root file excluded (WRONG!)"
fi
echo

# Test 2: Normal nested path
echo "Test 2: Nested path DOCS/internal/file.txt with no rules"
if should_include_path "DOCS/internal/file.txt"; then
  echo "✅ Nested file included (default)"
else
  echo "❌ Nested file excluded (WRONG!)"
fi
echo

# Test 3: Parent directory marked HIDDEN
echo "Test 3: DOCS/internal/file.txt with DOCS marked HIDDEN"
SCOPE_HIDDEN["DOCS"]=1
if should_include_path "DOCS/internal/file.txt"; then
  echo "❌ File included despite hidden parent (WRONG!)"
else
  echo "✅ File excluded (parent DOCS is hidden)"
fi
echo

# Test 4: Parent directory marked NOT_HIDDEN
echo "Test 4: DOCS/internal/file.txt with DOCS marked NOT_HIDDEN"
unset SCOPE_HIDDEN["DOCS"]
SCOPE_NOT_HIDDEN["DOCS"]=1
if should_include_path "DOCS/internal/file.txt"; then
  echo "✅ File included (parent DOCS not hidden)"
else
  echo "❌ File excluded (WRONG!)"
fi
echo

# Test 5: Direct path marked HIDDEN
echo "Test 5: file.txt directly marked HIDDEN"
unset SCOPE_NOT_HIDDEN["DOCS"]
SCOPE_HIDDEN["file.txt"]=1
if should_include_path "file.txt"; then
  echo "❌ Hidden file included (WRONG!)"
else
  echo "✅ Hidden file excluded (direct rule)"
fi
echo

# Test 6: Root directory with child
echo "Test 6: DOCS/file.txt with top-level DOCS directory"
unset SCOPE_HIDDEN["file.txt"]
if should_include_path "DOCS/file.txt"; then
  echo "✅ File in DOCS included (default)"
else
  echo "❌ File excluded (WRONG!)"
fi
echo

# Test 7: Priority path
echo "Test 7: Priority path overrides everything"
SCOPE_HIDDEN["DOCS/important.txt"]=1
SCOPE_PRIORITY["DOCS/important.txt"]=1
if should_include_path "DOCS/important.txt"; then
  echo "✅ Priority file included (overrides HIDDEN)"
else
  echo "❌ Priority file excluded (WRONG!)"
fi

echo
echo "=== All tests completed ==="
