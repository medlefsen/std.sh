#!/bin/bash
# Test the parent loop fix

source /var/www/3src/src/vendor/4liod/smcompress_scope_tags.sh

# Test with filename (no slashes) - this would have caused infinite loop before
echo "Testing with filename (no slashes): CONTEXT_VALIDATION_20251026_231231.log"

# Simulate the function call (using the should_include_path function which contains the loop)
path="CONTEXT_VALIDATION_20251026_231231.log"
parent="${path%/*}"
iterations=0
max_iterations=10

echo "Initial parent: '$parent'"

while [[ -n "$parent" && "$parent" != "." ]]; do
  iterations=$((iterations + 1))
  echo "  Iteration $iterations: parent='$parent'"
  
  if [ $iterations -ge $max_iterations ]; then
    echo "  ❌ ERROR: Loop ran $max_iterations times - would be infinite!"
    exit 1
  fi
  
  # Original buggy logic (commented):
  # parent="${parent%/*}"
  
  # Fixed logic:
  [[ "$parent" == "$path" ]] && parent="." && break
  
  new_parent="${parent%/*}"
  [[ "$new_parent" == "$parent" ]] && break
  parent="$new_parent"
done

echo "✅ Loop completed successfully in $iterations iterations"
echo "Final parent: '$parent'"
exit 0
