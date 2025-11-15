#!/usr/bin/env bash
# multi_way_merge.sh - Unified Multi-Way Merge System
# Handles 2, 3, or 4 sources with intelligent algorithm selection

# ============================================================================
# UNIVERSAL MULTI-WAY MERGE SYSTEM
# ============================================================================
#
# Philosophy: quadrilate_merge is the universal function
# - 2 sources: Simple comparison
# - 3 sources: Triangulation (geometric centroid)
# - 4 sources: Consensus voting (majority rule)
#
# Triangle merge is just quadrilate_merge with external_file=""
# ============================================================================

# ============================================================================
# ALGORITHM PREFERENCE STORAGE
# ============================================================================

MERGE_PREFERENCES_FILE=".merge_preferences"

# Store algorithm preference for a file/directory
store_merge_preference() {
  local target="$1"
  local algorithm="$2"  # consensus, triangulate, geometric, hybrid
  local session="${3:-default}"

  local pref_file="${MERGE_PREFERENCES_FILE}"

  # Create preference file if it doesn't exist
  if [[ ! -f "$pref_file" ]]; then
    cat > "$pref_file" <<'EOF'
# Merge Algorithm Preferences
# Format: target|algorithm|session|timestamp|success_count
# Algorithm: consensus, triangulate, geometric, hybrid
EOF
  fi

  local timestamp=$(date '+%Y-%m-%d %H:%M:%S')

  # Check if preference exists
  if grep -q "^${target}|" "$pref_file" 2>/dev/null; then
    # Update existing preference
    local success_count=$(grep "^${target}|" "$pref_file" | cut -d'|' -f5)
    success_count=$((success_count + 1))

    # Update line
    sed -i "s|^${target}|.*|${target}|${algorithm}|${session}|${timestamp}|${success_count}|" "$pref_file"
  else
    # Add new preference
    echo "${target}|${algorithm}|${session}|${timestamp}|1" >> "$pref_file"
  fi

  echo "[preference] Stored: $target → $algorithm (success count: ${success_count:-1})" >&2
}

# Retrieve algorithm preference for a file/directory
get_merge_preference() {
  local target="$1"
  local pref_file="${MERGE_PREFERENCES_FILE}"

  if [[ -f "$pref_file" ]]; then
    local pref=$(grep "^${target}|" "$pref_file" 2>/dev/null | head -1)
    if [[ -n "$pref" ]]; then
      local algorithm=$(echo "$pref" | cut -d'|' -f2)
      local success_count=$(echo "$pref" | cut -d'|' -f5)
      echo "$algorithm"
      echo "[preference] Using stored preference: $target → $algorithm (${success_count} successes)" >&2
      return 0
    fi
  fi

  # No preference found - return auto
  echo "[preference] No stored preference found for: $target (using auto)" >&2
  echo "auto"
  return 1
}

# List all merge preferences
list_merge_preferences() {
  local pref_file="${MERGE_PREFERENCES_FILE}"

  if [[ ! -f "$pref_file" ]]; then
    echo "[preference] No preferences stored yet" >&2
    return 1
  fi

  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" >&2
  echo "  Merge Algorithm Preferences" >&2
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" >&2
  echo "" >&2

  while IFS='|' read -r target algorithm session timestamp success_count; do
    [[ "$target" =~ ^# ]] && continue  # Skip comments
    printf "  %-30s  %-12s  ×%s\n" "$target" "$algorithm" "$success_count" >&2
  done < "$pref_file"

  echo "" >&2
}

# ============================================================================
# UNIFIED MULTI-WAY MERGE FUNCTION
# ============================================================================

quadrilate_merge() {
  local git_file="${1:-}"
  local rdpath_file="${2:-}"
  local sandbox_file="${3:-}"
  local external_file="${4:-}"
  local output_file="$5"
  local preference_mode="${6:-auto}"

  echo "" >&2
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" >&2
  echo "  Universal Multi-Way Merge" >&2
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" >&2
  echo "" >&2

  # Count available sources
  local source_count=0
  local sources=()
  local source_names=()

  if [[ -n "$git_file" ]] && [[ -f "$git_file" ]]; then
    sources+=("$git_file")
    source_names+=("git")
    ((source_count++))
  fi

  if [[ -n "$rdpath_file" ]] && [[ -f "$rdpath_file" ]]; then
    sources+=("$rdpath_file")
    source_names+=("rdpath")
    ((source_count++))
  fi

  if [[ -n "$sandbox_file" ]] && [[ -f "$sandbox_file" ]]; then
    sources+=("$sandbox_file")
    source_names+=("sandbox")
    ((source_count++))
  fi

  if [[ -n "$external_file" ]] && [[ -f "$external_file" ]]; then
    sources+=("$external_file")
    source_names+=("external")
    ((source_count++))
  fi

  echo "[merge] Sources available: $source_count" >&2
  echo "[merge] Sources: ${source_names[*]}" >&2
  echo "" >&2

  # Validate we have enough sources
  if [[ $source_count -lt 2 ]]; then
    echo "[error] Need at least 2 sources for merge" >&2
    return 1
  fi

  # Get or determine algorithm preference
  local algorithm="$preference_mode"
  if [[ "$algorithm" == "auto" ]]; then
    # Try to get stored preference
    local target_name=$(basename "${git_file:-${rdpath_file:-${sandbox_file}}}")
    algorithm=$(get_merge_preference "$target_name" 2>/dev/null || echo "auto")
  fi

  # Select merge strategy based on source count and preference
  case $source_count in
    2)
      echo "[merge] Strategy: 2-way comparison" >&2
      merge_two_way "${sources[@]}" "$output_file"
      local result=$?
      ;;
    3)
      if [[ "$algorithm" == "consensus" ]]; then
        echo "[merge] Strategy: 3-way consensus (forced by preference)" >&2
        merge_consensus "${sources[@]}" "$output_file"
      else
        echo "[merge] Strategy: 3-way triangulation (geometric centroid)" >&2
        merge_triangulate "${sources[@]}" "$output_file"
      fi
      local result=$?
      ;;
    4)
      if [[ "$algorithm" == "triangulate" ]]; then
        echo "[merge] Strategy: 4-way triangulation (forced by preference)" >&2
        # Use first 3 sources for triangulation
        merge_triangulate "${sources[0]}" "${sources[1]}" "${sources[2]}" "$output_file"
      else
        echo "[merge] Strategy: 4-way consensus (majority voting)" >&2
        merge_consensus "${sources[@]}" "$output_file"
      fi
      local result=$?
      ;;
    *)
      echo "[error] Unsupported source count: $source_count" >&2
      return 1
      ;;
  esac

  # Store preference if successful
  if [[ $result -eq 0 ]] && [[ "$algorithm" != "auto" ]]; then
    local target_name=$(basename "${git_file:-${rdpath_file:-${sandbox_file}}}")
    store_merge_preference "$target_name" "$algorithm" "$(date +%s)"
  fi

  return $result
}

# ============================================================================
# MERGE STRATEGIES
# ============================================================================

# 2-Way Merge: Simple comparison
merge_two_way() {
  local file1="$1"
  local file2="$2"
  local output="$3"

  echo "[2-way] Comparing: $(basename "$file1") vs $(basename "$file2")" >&2

  # Compute hashes
  local hash1=$(sha256sum "$file1" 2>/dev/null | awk '{print $1}')
  local hash2=$(sha256sum "$file2" 2>/dev/null | awk '{print $1}')

  if [[ "$hash1" == "$hash2" ]]; then
    echo "[2-way] ✓ Files identical - using either" >&2
    cp "$file1" "$output"
    return 0
  else
    echo "[2-way] ✗ Files differ - conflict" >&2
    # Create conflict markers
    cat > "$output" <<EOF
<<<<<<< $(basename "$file1")
$(cat "$file1")
=======
$(cat "$file2")
>>>>>>> $(basename "$file2")
EOF
    return 1
  fi
}

# 3-Way/4-Way Triangulation: Geometric centroid selection
merge_triangulate() {
  local output="${!#}"  # Last argument
  local source_count=$(($# - 1))

  echo "[triangulate] Sources: $source_count" >&2

  # Get all sources except last (which is output)
  local sources=("${@:1:$source_count}")

  # Calculate line counts for each source
  local line_counts=()
  local total_lines=0

  for src in "${sources[@]}"; do
    local lines=$(wc -l < "$src" 2>/dev/null || echo 0)
    line_counts+=($lines)
    total_lines=$((total_lines + lines))
  done

  # Calculate centroid (geometric center)
  local centroid=$((total_lines / source_count))

  echo "[triangulate] Line counts: ${line_counts[*]}" >&2
  echo "[triangulate] Centroid (transformation center): $centroid" >&2

  # Find source closest to centroid
  local min_distance=999999999
  local best_idx=0

  for i in "${!line_counts[@]}"; do
    local diff=$((line_counts[i] - centroid))
    local distance=$((diff * diff))  # Squared distance

    if [[ $distance -lt $min_distance ]]; then
      min_distance=$distance
      best_idx=$i
    fi
  done

  local base_file="${sources[$best_idx]}"
  echo "[triangulate] Selected base: $(basename "$base_file") (distance²=$min_distance)" >&2

  # Use diff3 for 3-way merge
  if [[ $source_count -eq 3 ]]; then
    local other_indices=()
    for i in "${!sources[@]}"; do
      [[ $i -ne $best_idx ]] && other_indices+=($i)
    done

    local other1="${sources[${other_indices[0]}]}"
    local other2="${sources[${other_indices[1]}]}"

    if diff3 -m "$other1" "$base_file" "$other2" > "$output" 2>/dev/null; then
      echo "[triangulate] ✓ Merge successful with no conflicts" >&2
      return 0
    else
      local conflicts=$(grep -c "^<<<<<" "$output" 2>/dev/null || echo 0)
      echo "[triangulate] ⚠ Merge completed with $conflicts conflict markers" >&2
      return $conflicts
    fi
  else
    # For 4+ sources, fall back to consensus
    echo "[triangulate] ⚠ 4+ sources - falling back to consensus" >&2
    merge_consensus "${sources[@]}" "$output"
    return $?
  fi
}

# 3-Way/4-Way Consensus: Majority voting
merge_consensus() {
  local output="${!#}"  # Last argument
  local source_count=$(($# - 1))

  echo "[consensus] Sources: $source_count" >&2
  echo "[consensus] Algorithm: Majority voting" >&2

  # Get all sources except last (which is output)
  local sources=("${@:1:$source_count}")

  # Group by content hash
  declare -A hash_to_file
  declare -A hash_counts

  for src in "${sources[@]}"; do
    local hash=$(sha256sum "$src" 2>/dev/null | awk '{print $1}')

    if [[ -z "${hash_to_file[$hash]}" ]]; then
      hash_to_file[$hash]="$src"
      hash_counts[$hash]=0
    fi

    ((hash_counts[$hash]++))
  done

  echo "[consensus] Unique versions: ${#hash_counts[@]}" >&2

  # Find most common version (consensus)
  local max_count=0
  local consensus_hash=""
  local consensus_file=""

  for hash in "${!hash_counts[@]}"; do
    local count=${hash_counts[$hash]}
    echo "[consensus]   ${hash:0:8}... → $count source(s)" >&2

    if [[ $count -gt $max_count ]]; then
      max_count=$count
      consensus_hash="$hash"
      consensus_file="${hash_to_file[$hash]}"
    fi
  done

  # Consensus threshold: Need majority (strictly more than half)
  local threshold=$(( source_count / 2 ))

  echo "[consensus] Consensus: $max_count/$source_count sources agree" >&2
  echo "[consensus] Threshold: >$threshold (majority)" >&2

  if [[ $max_count -gt $threshold ]]; then
    echo "[consensus] ✓ Consensus reached - using majority version" >&2
    cp "$consensus_file" "$output"
    return 0
  else
    echo "[consensus] ✗ No consensus (tie or split)" >&2

    # Create multi-way conflict marker
    {
      echo "<<<<<<< CONSENSUS CONFLICT: No majority found"
      echo "======= Available versions ($source_count total):"
      echo ""

      for hash in "${!hash_counts[@]}"; do
        local count=${hash_counts[$hash]}
        local file="${hash_to_file[$hash]}"
        echo "<<<<<<< Version (${count}/${source_count} sources): $(basename "$file")"
        cat "$file"
        echo "======="
        echo ""
      done

      echo ">>>>>>> END CONSENSUS CONFLICT"
    } > "$output"

    return 1
  fi
}

# ============================================================================
# COMPATIBILITY WRAPPERS
# ============================================================================

# Legacy triangulate_merge wrapper (for backward compatibility)
triangulate_merge() {
  local git_file="$1"
  local sandbox_file="$2"
  local rdpath_file="$3"
  local output_file="$4"

  echo "[compat] triangulate_merge called - delegating to quadrilate_merge" >&2

  quadrilate_merge "$git_file" "$rdpath_file" "$sandbox_file" "" "$output_file" "triangulate"
  return $?
}

# ============================================================================
# UTILITY FUNCTIONS
# ============================================================================

# Test if multi-way merge would succeed without actually merging
test_merge() {
  local temp_output=$(mktemp)

  quadrilate_merge "$@" "$temp_output" >/dev/null 2>&1
  local result=$?

  rm -f "$temp_output"
  return $result
}

# Get merge statistics
merge_stats() {
  local git_file="${1:-}"
  local rdpath_file="${2:-}"
  local sandbox_file="${3:-}"
  local external_file="${4:-}"

  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" >&2
  echo "  Merge Statistics" >&2
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" >&2
  echo "" >&2

  local sources=()
  [[ -n "$git_file" ]] && [[ -f "$git_file" ]] && sources+=("git:$git_file")
  [[ -n "$rdpath_file" ]] && [[ -f "$rdpath_file" ]] && sources+=("rdpath:$rdpath_file")
  [[ -n "$sandbox_file" ]] && [[ -f "$sandbox_file" ]] && sources+=("sandbox:$sandbox_file")
  [[ -n "$external_file" ]] && [[ -f "$external_file" ]] && sources+=("external:$external_file")

  echo "  Sources available: ${#sources[@]}" >&2

  for src in "${sources[@]}"; do
    local name="${src%%:*}"
    local file="${src#*:}"
    local lines=$(wc -l < "$file" 2>/dev/null || echo 0)
    local size=$(stat -c%s "$file" 2>/dev/null || stat -f%z "$file" 2>/dev/null || echo 0)
    local hash=$(sha256sum "$file" 2>/dev/null | awk '{print $1}' | cut -c1-8)

    printf "  %-10s  %6d lines  %8d bytes  %s...\n" "$name" "$lines" "$size" "$hash" >&2
  done

  echo "" >&2
}

# ============================================================================
# EXPORT FUNCTIONS
# ============================================================================

export -f quadrilate_merge
export -f triangulate_merge
export -f merge_two_way
export -f merge_triangulate
export -f merge_consensus
export -f store_merge_preference
export -f get_merge_preference
export -f list_merge_preferences
export -f test_merge
export -f merge_stats
