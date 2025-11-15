#!/usr/bin/env bash
# smcompress_scope_tags.sh - Tag-based scope system for smcompress.sh
#
# Architecture: Orthogonal --scope (WHAT) and --compress (WHEN)
# - --scope defines configuration (persistent per identity)
# - --compress defines temporal filter (transient per invocation)
#
# Tag vocabulary:
#   toggle:PATH      - Toggle hidden/not-hidden state
#   hidden:PATH      - Mark as hidden (exclude from skeleton)
#   not-hidden:PATH  - Mark as not-hidden (include in skeleton)
#   show:PATH        - Alias for not-hidden:
#   hide:PATH        - Alias for hidden:
#
# Persistence: SM_SCOPE_CONFIG.human@machine (per identity)

# Associative arrays for scope state
declare -g -A SCOPE_NOT_HIDDEN=()
declare -g -A SCOPE_HIDDEN=()
declare -g -A SCOPE_SANDBOX=()
declare -g -A SCOPE_PRIORITY=()

# Symlink validation queue system
declare -g -a VALID_SYMLINKS=()          # Symlinks needing validation (indexed array)
declare -g -a VALIDATED_SYMLINKS=()      # Symlinks that passed all checks (indexed array)
declare -g -A REJECTED_SYMLINKS=()       # Symlink -> rejection reason (associative array)
declare -g -A NODE_TARGETS=()            # Symlink -> target path for NODE archiving (associative array)
declare -g -A NODE_QUEUE=()              # Symlink -> metadata for NODE structure (associative array)
declare -g -A NODE_ALTERNATIVES=()       # Symlink -> collision alternatives/reserved space (associative array)

# OPTIMIZATION: Global flag to skip filtering when no rules exist (checked once, not per-file)
SCOPE_FILTERING_ENABLED=1  # Default: assume filtering needed until check_if_scope_filtering_needed()

# Tag validation
is_valid_scope_tag() {
  local tag="$1"
  case "$tag" in
    toggle|hidden|not-hidden|show|hide|sandbox|priority|archive|encrypt|pathway|mirror|link|delta)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

# Parse scope argument
# Returns: "tag:TAGNAME:PATH" or "time:TIMESPEC" or error
parse_scope_argument() {
  local arg="$1"

  # Check for tag separator
  if [[ ! "$arg" =~ : ]]; then
    # No colon - could be time scope
    if is_valid_time_scope "$arg"; then
      echo "time:$arg"
      return 0
    else
      echo "[error] Invalid scope (no tag, not time): $arg" >&2
      return 1
    fi
  fi

  # Extract tag and path
  local tag="${arg%%:*}"
  local path="${arg#*:}"

  # Check for literal [tag:] placeholder
  if [[ "$tag" == "[tag]" ]]; then
    echo "[error] Literal '[tag:]' is invalid (placeholder syntax)" >&2
    return 1
  fi

  # Validate tag
  if is_valid_scope_tag "$tag"; then
    echo "tag:$tag:$path"
    return 0
  else
    # Unknown tag - try as time scope with colon
    if is_valid_time_scope "$arg"; then
      echo "time:$arg"
      return 0
    else
      echo "[error] Unknown scope tag: $tag (in $arg)" >&2
      return 1
    fi
  fi
}

# Helper: check if time scope is valid
is_valid_time_scope() {
  local spec="$1"
  # Time specs: 1MIN, 6HR, 2DAY, ALL, etc.
  [[ "$spec" =~ ^[0-9]+[A-Z]+$ ]] || [[ "$spec" == "ALL" ]] || [[ "$spec" == "-" ]]
}

# Normalize path (remove trailing slash, make relative)
normalize_scope_path() {
  local path="$1"

  # Remove leading ./
  path="${path#./}"

  # Remove trailing /
  path="${path%/}"

  # Empty path becomes "."
  [[ -z "$path" ]] && path="."

  echo "$path"
}

# Check if path is marked as hidden in config
is_marked_hidden() {
  local path="$1"
  [[ -n "${SCOPE_HIDDEN[$path]:-}" ]]
}

# Check if path is marked as not-hidden in config
is_marked_not_hidden() {
  local path="$1"
  [[ -n "${SCOPE_NOT_HIDDEN[$path]:-}" ]]
}

# Check if path exists in skeleton
is_in_skeleton() {
  local path="$1"
  local skeleton="${CACHE_TARGET_PATH:-SM_SKELETON_${IDENTITY_TAG}.tsv}"

  [[ ! -f "$skeleton" ]] && return 1

  # Search for path in skeleton (first column)
  awk -v p="$path" '$1 == p {found=1; exit} END {exit !found}' "$skeleton"
}

# Mark path as hidden
mark_hidden() {
  local path="$1"

  SCOPE_HIDDEN["$path"]=1
  unset 'SCOPE_NOT_HIDDEN[$path]'

  echo "[scope] Marked as hidden: $path" >&2
}

# Mark path as not-hidden
mark_not_hidden() {
  local path="$1"

  SCOPE_NOT_HIDDEN["$path"]=1
  unset 'SCOPE_HIDDEN[$path]'

  echo "[scope] Marked as not-hidden: $path" >&2
}

# Mark path as sandbox (temporary, this run only)
mark_sandbox() {
  local path="$1"

  SCOPE_SANDBOX["$path"]=1

  echo "[scope] Marked as sandbox (temporary): $path" >&2
}

# Mark path as priority (always include)
mark_priority() {
  local path="$1"

  SCOPE_PRIORITY["$path"]=1

  echo "[scope] Marked as priority: $path" >&2
}

# TODO: Implement toggle logic
# This is a UX decision about implicit states:
#
# When a path has NO explicit marking (neither hidden nor not-hidden),
# should toggle:
#   Option A: Check if in skeleton → if yes: hide, if no: show
#   Option B: Always assume "not in skeleton" → always show
#   Option C: Check directory existence → if exists: show, else: error
#
# Consider:
# - User mental model (what feels intuitive?)
# - Safety (avoid accidentally hiding important paths?)
# - Performance (checking skeleton on every toggle?)
# - Error handling (what if skeleton doesn't exist yet?)
#
# Current behavior to implement:
# 1. If explicitly marked hidden → change to not-hidden
# 2. If explicitly marked not-hidden → change to hidden
# 3. If no explicit marking → [YOUR DECISION HERE]
#
toggle_hidden_state() {
  local path="$1"
  local result_tag=""

  # Check explicit markings first
  if is_marked_hidden "$path"; then
    echo "[scope] Toggling $path: hidden → not-hidden" >&2
    mark_not_hidden "$path"
    result_tag="not-hidden"
  elif is_marked_not_hidden "$path"; then
    echo "[scope] Toggling $path: not-hidden → hidden" >&2
    mark_hidden "$path"
    result_tag="hidden"
  else
    # No explicit marking - Smart Fallback Chain (Option D)
    # Try skeleton first, fallback to filesystem, allow pre-configuration
    local skeleton="${CACHE_TARGET_PATH:-SM_SKELETON_${IDENTITY_TAG}.tsv}"

    # Try skeleton first (if exists)
    if [[ -f "$skeleton" ]] && is_in_skeleton "$path"; then
      echo "[scope] Toggling $path: (in skeleton) → hidden" >&2
      mark_hidden "$path"
      result_tag="hidden"
    # Fallback: check filesystem
    elif [[ -e "$path" ]]; then
      echo "[scope] Toggling $path: (exists on disk) → not-hidden" >&2
      mark_not_hidden "$path"
      result_tag="not-hidden"
    else
      # Last resort: warn and add as not-hidden (allow pre-configuration)
      echo "[warn] Path not in skeleton or filesystem: $path" >&2
      echo "[warn] Adding as not-hidden (use 'hidden:$path' to exclude)" >&2
      mark_not_hidden "$path"
      result_tag="not-hidden"
    fi
  fi

  # Persist the result
  persist_scope_config "$result_tag" "$path"
  return 0
}

# Apply scope tag operation
apply_scope_tag() {
  local tag_spec="$1"
  # Format: tag:TAGNAME:PATH

  local tag="${tag_spec#tag:}"
  local tag_name="${tag%%:*}"
  local path="${tag#*:}"

  # Normalize path
  path=$(normalize_scope_path "$path")

  # Apply operation
  case "$tag_name" in
    toggle)
      # Toggle handles its own persistence
      toggle_hidden_state "$path"
      return 0
      ;;
    hidden|hide)
      mark_hidden "$path"
      persist_scope_config "hidden" "$path"
      ;;
    not-hidden|show)
      mark_not_hidden "$path"
      persist_scope_config "not-hidden" "$path"
      ;;
    sandbox)
      mark_sandbox "$path"
      # Sandbox is temporary, don't persist
      ;;
    priority)
      mark_priority "$path"
      persist_scope_config "priority" "$path"
      ;;
    archive|encrypt|pathway|mirror|link|delta)
      echo "[warn] Tag '$tag_name' not yet implemented" >&2
      ;;
    *)
      echo "[error] Unknown tag in apply_scope_tag: $tag_name" >&2
      return 1
      ;;
  esac
}

# Persist scope configuration to human@machine file
persist_scope_config() {
  local tag="$1"
  local path="$2"

  local config_file="SM_SCOPE_CONFIG.human@machine"
  local section="[MACHINE_SCOPE_PATHS_${IDENTITY_TAG}]"

  # Escape brackets for regex patterns
  local section_regex="${section//\[/\\[}"
  section_regex="${section_regex//\]/\\]}"

  # Ensure file exists
  touch "$config_file"

  # Ensure section exists
  if ! grep -q "^${section_regex}$" "$config_file" 2>/dev/null; then
    {
      echo ""
      echo "# Scope configuration for identity: $IDENTITY_TAG"
      echo "# Updated: $(date '+%Y-%m-%d %H:%M:%S')"
      echo ""
      echo "$section"
    } >> "$config_file"
  fi

  # Update timestamp in section header
  sed -i "/^# Scope configuration for identity: ${IDENTITY_TAG}$/,/^$/{
    s/^# Updated:.*$/# Updated: $(date '+%Y-%m-%d %H:%M:%S')/
  }" "$config_file"

  # Remove old entry for this path (all tags)
  # Escape slashes in path for sed pattern matching
  local escaped_path="${path//\//\\/}"
  sed -i "/^${section_regex}$/,/^\\[/{
    /^[^[]*: ${escaped_path}$/d
  }" "$config_file"

  # Add new entry after section header (only first match)
  # Escape slashes in path for sed replacement string too
  sed -i "0,/^${section_regex}$/s/^${section_regex}$/&\n${tag}: ${escaped_path}/" "$config_file"

  echo "[scope] Persisted: $tag:$path (identity: $IDENTITY_TAG)" >&2
}

# Load scope configuration from human@machine file
load_scope_config() {
  local config_file="SM_SCOPE_CONFIG.human@machine"
  local section="[MACHINE_SCOPE_PATHS_${IDENTITY_TAG}]"

  [[ ! -f "$config_file" ]] && return 0

  local in_section=0
  local count_not_hidden=0
  local count_hidden=0
  local count_sandbox=0
  local count_priority=0

  while IFS= read -r line; do
    # Skip comments and empty lines
    [[ "$line" =~ ^[[:space:]]*# ]] && continue
    [[ -z "$line" ]] && continue

    # Check section start
    if [[ "$line" == "$section" ]]; then
      in_section=1
      continue
    fi

    # Check section end (another section starts)
    if [[ "$line" =~ ^\[ ]] && [[ "$line" != "$section" ]]; then
      in_section=0
      continue
    fi

    # Parse entries in our section
    if [[ $in_section -eq 1 && "$line" =~ ^([^:]+):[[:space:]]*(.+)$ ]]; then
      local tag="${BASH_REMATCH[1]}"
      local path="${BASH_REMATCH[2]}"

      # Apply configuration to arrays
      case "$tag" in
        not-hidden|show)
          SCOPE_NOT_HIDDEN["$path"]=1
          ((count_not_hidden++))
          ;;
        hidden|hide)
          SCOPE_HIDDEN["$path"]=1
          ((count_hidden++))
          ;;
        sandbox)
          SCOPE_SANDBOX["$path"]=1
          ((count_sandbox++))
          ;;
        priority)
          SCOPE_PRIORITY["$path"]=1
          ((count_priority++))
          ;;
      esac
    fi
  done < "$config_file"

  if [[ $((count_not_hidden + count_hidden + count_sandbox + count_priority)) -gt 0 ]]; then
    echo "[scope] Loaded configuration for identity: $IDENTITY_TAG" >&2
    [[ $count_not_hidden -gt 0 ]] && echo "[scope]   not-hidden: $count_not_hidden paths" >&2
    [[ $count_hidden -gt 0 ]] && echo "[scope]   hidden: $count_hidden paths" >&2
    [[ $count_sandbox -gt 0 ]] && echo "[scope]   sandbox: $count_sandbox paths" >&2
    [[ $count_priority -gt 0 ]] && echo "[scope]   priority: $count_priority paths" >&2
  fi
}

# Determine if scope filtering is needed (call ONCE after loading config)
check_if_scope_filtering_needed() {
  # OPTIMIZATION: Check once if any filtering rules exist
  if [[ ${#SCOPE_HIDDEN[@]} -eq 0 && ${#SCOPE_NOT_HIDDEN[@]} -eq 0 && \
        ${#SCOPE_PRIORITY[@]} -eq 0 && ${#SCOPE_SANDBOX[@]} -eq 0 ]]; then
    SCOPE_FILTERING_ENABLED=0
    echo "[scope] No filtering rules - all files will be included" >&2
  else
    SCOPE_FILTERING_ENABLED=1
  fi
}

# Check if path should be included based on scope configuration
should_include_path() {
  local path="$1"

  # SYMLINK DETECTION: Use QDL for quantum leap resolution
  # Valid symlinks are queued for validation (QDL → Symlation → NxMOT pipeline)
  if [[ -L "$path" ]]; then
    # Try absolute resolution first
    local target
    target=$(readlink -e "$path" 2>/dev/null)

    if [[ -z "$target" ]]; then
      # Absolute resolution failed - use QDL for quantum leap resolution
      if command -v qdl_resolve_symlink &>/dev/null; then
        # QDL will try contexts based on workflow/session:
        # - ../`pwd` (relative to current directory parent)
        # - ~/ (relative to home directory)
        # - ~/../../`pwd` (quantum leap to mirrored structure)
        # - Other contexts defined in QDL rules
        target=$(qdl_resolve_symlink "$path")

        if [[ -n "$target" && -e "$target" ]]; then
          # QDL successfully resolved quantum leap
          VALID_SYMLINKS+=("$path")
          NODE_TARGETS["$path"]="$target"
          return 0
        fi
      else
        # QDL unavailable - try basic fallback contexts
        local raw_target
        raw_target=$(readlink "$path" 2>/dev/null)

        if [[ -n "$raw_target" ]]; then
          # Try ../`pwd` context
          local relative_target="${path%/*}/$raw_target"
          if [[ -e "$relative_target" ]]; then
            target=$(readlink -f "$relative_target")
            VALID_SYMLINKS+=("$path")
            NODE_TARGETS["$path"]="$target"
            echo "[warn] QDL unavailable - used fallback resolution for $path" >&2
            return 0
          fi
        fi
      fi

      # Truly broken symlink - exclude
      REJECTED_SYMLINKS["$path"]="broken_target"
      return 1
    fi

    # Valid symlink - add to validation queue
    VALID_SYMLINKS+=("$path")
    NODE_TARGETS["$path"]="$target"
    return 0
  fi

  # RECURSIVE SYMLINK CHECK: Check parent directories for quantum leaps
  # Valid symlinked parent directories are allowed (will be discovered separately)
  local parent="${path%/*}"
  if [[ "$parent" != "$path" ]]; then  # Only check if path has a parent
    while [[ -n "$parent" && "$parent" != "." ]]; do
      # Check if parent directory is a symlink
      if [[ -L "$parent" ]]; then
        # Try absolute resolution first
        if ! readlink -e "$parent" &>/dev/null; then
          # Absolute resolution failed - use QDL for quantum leap resolution
          if command -v qdl_resolve_symlink &>/dev/null; then
            local parent_target
            parent_target=$(qdl_resolve_symlink "$parent")

            if [[ -n "$parent_target" && -e "$parent_target" ]]; then
              # QDL successfully resolved parent quantum leap
              break  # Parent valid, allow file
            fi
          fi

          # Parent is truly broken (or QDL unavailable) - exclude file
          REJECTED_SYMLINKS["$path"]="broken_parent:$parent"
          return 1
        fi
        # Parent is valid symlink - allow (parent will be validated separately)
        break
      fi

      # Move to next parent level
      local new_parent="${parent%/*}"
      [[ "$new_parent" == "$parent" ]] && break  # No more parents
      parent="$new_parent"
    done
  fi

  # OPTIMIZATION: If no scope rules configured, skip scope checks
  if [[ ${#SCOPE_HIDDEN[@]} -eq 0 && ${#SCOPE_NOT_HIDDEN[@]} -eq 0 ]]; then
    return 0
  fi

  # Priority paths always included
  [[ -n "${SCOPE_PRIORITY[$path]:-}" ]] && return 0

  # Explicitly hidden
  [[ -n "${SCOPE_HIDDEN[$path]:-}" ]] && return 1

  # Explicitly not-hidden or sandbox
  [[ -n "${SCOPE_NOT_HIDDEN[$path]:-}" ]] && return 0
  [[ -n "${SCOPE_SANDBOX[$path]:-}" ]] && return 0

  # Check parent directories for scope rules (HIDDEN/NOT_HIDDEN)
  parent="${path%/*}"
  while [[ -n "$parent" && "$parent" != "." ]]; do
    # Break if parent didn't change (no more slashes)
    [[ "$parent" == "$path" ]] && parent="." && break

    # Scope rules: check HIDDEN/NOT_HIDDEN status
    [[ -n "${SCOPE_HIDDEN[$parent]:-}" ]] && return 1
    [[ -n "${SCOPE_NOT_HIDDEN[$parent]:-}" ]] && return 0

    local new_parent="${parent%/*}"
    # If removing /* didn't change anything, we're done
    [[ "$new_parent" == "$parent" ]] && break
    parent="$new_parent"
  done

  # Default: not explicitly configured, use skeleton/default behavior
  return 0
}

# Parse all --scope arguments
parse_scope_arguments() {
  local -a scope_tags=()
  local -a scope_time=()

  for spec in "${SCOPE_SPECS[@]}"; do
    [[ -z "$spec" || "$spec" == "-" ]] && continue

    local result
    if ! result=$(parse_scope_argument "$spec"); then
      echo "[error] Failed to parse scope: $spec" >&2
      return 1
    fi

    local type="${result%%:*}"

    case "$type" in
      tag)
        scope_tags+=("$result")
        ;;
      time)
        local time_spec="${result#time:}"
        scope_time+=("$time_spec")
        ;;
      *)
        echo "[error] Unknown scope type: $type" >&2
        return 1
        ;;
    esac
  done

  # Apply tag operations (configuration changes)
  for tag_spec in "${scope_tags[@]}"; do
    apply_scope_tag "$tag_spec" || return 1
  done

  # Rebuild SCOPE_SPECS with only time specs (remove tags)
  # This prevents main script from trying to parse tags as time specs
  SCOPE_SPECS=("${scope_time[@]}")

  return 0
}

# Validate symlink with QDL (Quantum Detection Language)
# Returns: QDL state (SAFE|QUANTUM_LEAP|BRISTLECONE|FALSE_POSITIVE)
validate_symlink_with_qdl() {
  local symlink_path="$1"
  local target_path="$2"

  # Check if QDL engine is available
  if ! command -v qdl_evaluate &>/dev/null; then
    echo "QDL_UNAVAILABLE"
    return 1
  fi

  # Evaluate with QDL engine
  if qdl_evaluate "$symlink_path"; then
    # QDL detected special condition
    local qdl_result="$QDL_LAST_CONDITION"  # Set by qdl_evaluate

    case "$qdl_result" in
      quantum_leap)
        echo "QUANTUM_LEAP"
        return 0
        ;;
      bristlecone_forest)
        echo "BRISTLECONE"
        return 0
        ;;
      false_positive)
        echo "FALSE_POSITIVE"
        return 0
        ;;
      *)
        echo "SAFE"
        return 0
        ;;
    esac
  else
    # Normal symlink - no special QDL conditions
    echo "SAFE"
    return 0
  fi
}

# Validate symlink with Symlation (foundation & version management)
# Returns: Symlation state (FOUNDATION|VERSIONED|UNMANAGED|CONFLICT)
validate_symlink_with_symlation() {
  local symlink_path="$1"

  # Check if symlation system is available
  if ! command -v symlation_lib_foundation_health &>/dev/null; then
    echo "SYMLATION_UNAVAILABLE"
    return 1
  fi

  # Check if symlink is in live foundation
  local basename=$(basename "$symlink_path")
  local foundation_registry="${SYMLATION_DIR:-${HOME}/.symlation}/live_foundation.registry"

  if [[ -f "$foundation_registry" ]]; then
    if grep -q "^${basename}$" "$foundation_registry" 2>/dev/null; then
      # Check for priority violations
      # TODO: Implement priority checking (CORE > arc/spark > 1R/3SRC > 1R/4LIOD)
      echo "FOUNDATION"
      return 0
    fi
  fi

  # Check if symlink is version-managed
  # TODO: Query symlation for version tracking
  # For now, assume unmanaged
  echo "UNMANAGED"
  return 0
}

# Parse NxMOT hierarchy (Parent=NxMOT, Child=n*mot, Between=N*mot or n*MOT)
# Returns: 0 if valid, 1 if invalid
parse_nxmot_hierarchy() {
  local path="$1"

  # Split path into components
  IFS='/' read -ra components <<< "$path"
  local num_components=${#components[@]}

  # Single component (no hierarchy to validate)
  if [[ $num_components -eq 1 ]]; then
    # Just validate as n*mot child
    validate_nxmot_child "${components[0]}"
    return $?
  fi

  # Multi-component path: validate hierarchy
  # Parent (first component): Should be NxMOT formula
  if ! validate_nxmot_parent "${components[0]}"; then
    echo "[nxmot] Parent validation failed: ${components[0]}" >&2
    return 1
  fi

  # Intermediate components: Should be N*mot or n*MOT
  for i in $(seq 1 $((num_components - 2))); do
    if ! validate_nxmot_intermediate "${components[$i]}"; then
      echo "[nxmot] Intermediate validation failed: ${components[$i]}" >&2
      return 1
    fi
  done

  # Child (last component): Should be n*mot instance
  if ! validate_nxmot_child "${components[$((num_components - 1))]}"; then
    echo "[nxmot] Child validation failed: ${components[$((num_components - 1))]}" >&2
    return 1
  fi

  return 0
}

# Validate NxMOT parent (formula)
validate_nxmot_parent() {
  local name="$1"
  # Parent directories typically don't have extensions, or use NxMOT pattern
  # Examples: CORE, 1R, 0CORE
  # For now, accept any valid directory name
  return 0
}

# Validate N*mot or n*MOT intermediate
validate_nxmot_intermediate() {
  local name="$1"
  # Intermediate can be N*mot formula or n*MOT
  # Accept directory names (may or may not have extensions)
  return 0
}

# Validate n*mot child (instance)
validate_nxmot_child() {
  local filename="$1"

  # Extract extension
  if [[ ! "$filename" =~ \.([0-9]+)([a-z]+)$ ]]; then
    # No n*mot extension - not a validation failure for non-n*mot files
    return 0
  fi

  local n="${BASH_REMATCH[1]}"
  local suffix="${BASH_REMATCH[2]}"
  local suffix_len=${#suffix}

  # Validate N == suffix length
  if [[ $suffix_len -ne $n ]]; then
    echo "[nxmot] N*mot validation failed: N=$n but suffix length=$suffix_len ($filename)" >&2
    return 1
  fi

  # Validate suffix is in known types
  case "$suffix" in
    src|liod|answer|symlate|template|manifest|interface|ultrathink|locker)
      return 0
      ;;
    *)
      echo "[nxmot] Unknown N*mot suffix: $suffix ($filename)" >&2
      return 1
      ;;
  esac
}

# Check operator commutativity (* vs X) based on C'GG'C quadrilateral constraints
# Returns: 0 if commutative on valid solution set, 1 if not
check_operator_commutativity() {
  local path="$1"

  # Extract operators from path (NxMOT vs nXmot patterns)
  # The * operator is used in N*mot formulas (e.g., 3*mot, 4*mot)
  # The X operator is used in nXmot reserved instances (e.g., 3Xmot)

  # C'GG'C Quadrilateral Constraints:
  # - 4D tesseract has 8 vertices (2³)
  # - 8 vertices × 4 enantiomers = 32 possible states
  # - 4 unstable states excluded → 28 stable dimensions
  # - * and X are commutative ONLY in the 28 stable dimensions

  # Check if path contains both * and X operators
  local has_star=0
  local has_x=0

  if [[ "$path" =~ \*mot ]]; then
    has_star=1
  fi

  if [[ "$path" =~ Xmot ]]; then
    has_x=1
  fi

  # If path doesn't use both operators, commutativity not applicable
  if [[ $has_star -eq 0 || $has_x -eq 0 ]]; then
    # Not a mixed operator case - commutativity not relevant
    return 0
  fi

  # Path uses both * and X operators
  # Check if it's in one of the 28 stable dimensions

  # Extract N values from both patterns
  local n_star n_x

  if [[ "$path" =~ ([0-9]+)\*mot ]]; then
    n_star="${BASH_REMATCH[1]}"
  fi

  if [[ "$path" =~ ([0-9]+)Xmot ]]; then
    n_x="${BASH_REMATCH[1]}"
  fi

  # C'GG'C constraint: Solution must satisfy tesseract projection rules
  # The 4 excluded unstable states are (based on 28D formalization):
  # - States where N ∈ {1, 2, 12, 13} (unstable enantiomers)

  local unstable_states=(1 2 12 13)
  for unstable in "${unstable_states[@]}"; do
    if [[ "$n_star" -eq "$unstable" || "$n_x" -eq "$unstable" ]]; then
      echo "[commutativity] FAILED: N=$n_star or N=$n_x in unstable state (C'GG'C violation)" >&2
      return 1
    fi
  done

  # Solution is in one of the 28 stable dimensions
  # * and X operators are commutative
  echo "[commutativity] VALID: N=$n_star, N=$n_x in stable dimension (C'GG'C satisfied)" >&2
  return 0
}

# Query bristlecone tracking database for symlink metadata
# Returns: TSV data (target, symlink, forest, basename)
query_bristlecone_for_file() {
  local file_path="$1"
  local basename=$(basename "$file_path")

  # Check if bristlecone_track is available
  local bristlecone_track="${SCRIPT_DIR}/CORE/bristlecone_track.3src"
  if [[ ! -f "$bristlecone_track" ]]; then
    bristlecone_track="${SCRIPT_DIR}/../CORE/bristlecone_track.3src"
  fi

  if [[ ! -f "$bristlecone_track" ]]; then
    echo "[warn] bristlecone_track.3src not found - cannot query metadata" >&2
    return 1
  fi

  # Query by basename
  "$bristlecone_track" query-basename "$basename" 2>/dev/null
}

# Extract collision alternatives from bristlecone
# Returns: List of alternative paths (priority losers)
get_collision_alternatives() {
  local basename="$1"
  local primary_target="$2"

  local alternatives=()
  local bristlecone_data
  bristlecone_data=$(query_bristlecone_for_file "$basename")

  if [[ -z "$bristlecone_data" ]]; then
    return 0  # No bristlecone data
  fi

  # Parse TSV output (target, symlink, forest, basename)
  while IFS=$'\t' read -r target symlink forest bn; do
    # Skip primary target, collect alternatives
    if [[ "$target" != "$primary_target" ]]; then
      alternatives+=("$target")
    fi
  done <<< "$bristlecone_data"

  # Return alternatives as newline-separated
  printf '%s\n' "${alternatives[@]}"
}

# Classify file to bristlecone forest based on extension
# Returns: Forest name (cam, pine, answer, symlate, template, manifest, interface, ultrathink)
classify_to_bristlecone_forest() {
  local filename="$1"

  # Extract extension
  if [[ "$filename" =~ \.([0-9]+)([a-z]+)$ ]]; then
    local n="${BASH_REMATCH[1]}"
    local suffix="${BASH_REMATCH[2]}"

    case "$suffix" in
      src)
        echo "cam"  # N=3
        ;;
      liod)
        echo "pine"  # N=4
        ;;
      answer)
        echo "answer"  # N=6
        ;;
      symlate)
        echo "symlate"  # N=7
        ;;
      template)
        echo "template"  # N=8
        ;;
      manifest)
        echo "manifest"  # N=9
        ;;
      interface)
        echo "interface"  # N=10
        ;;
      ultrathink)
        echo "ultrathink"  # N=11
        ;;
      *)
        echo "unknown"
        ;;
    esac
  else
    echo "unknown"
  fi
}

# Queue symlink for NODE archiving with bristlecone metadata
queue_for_node_archiving() {
  local symlink_path="$1"
  local target_path="$2"
  local qdl_state="$3"
  local symlation_state="$4"
  local nxmot_valid="$5"

  local basename=$(basename "$symlink_path")
  local forest=$(classify_to_bristlecone_forest "$basename")

  # Get collision alternatives (reserved space)
  local alternatives
  alternatives=$(get_collision_alternatives "$basename" "$target_path")
  local alternatives_count=$(echo "$alternatives" | grep -c . || echo 0)

  # Add to NODE queue (associative array with metadata)
  NODE_QUEUE["$symlink_path"]="$target_path|$forest|$qdl_state|$symlation_state|$nxmot_valid|$alternatives_count"

  # Store alternatives separately
  if [[ $alternatives_count -gt 0 ]]; then
    NODE_ALTERNATIVES["$symlink_path"]="$alternatives"
  fi
}

# Copy symlink target to NODE structure with bristlecone organization
# Creates: NODE/{forest}/{basename}/content + alternatives/ + meta.json
copy_to_node_structure() {
  local symlink_path="$1"
  local node_base_dir="$2"  # Base directory for NODE structure (e.g., /tmp/archive_staging/NODE)

  # Extract metadata from NODE_QUEUE
  local queue_data="${NODE_QUEUE[$symlink_path]}"
  if [[ -z "$queue_data" ]]; then
    echo "[error] Symlink not in NODE queue: $symlink_path" >&2
    return 1
  fi

  # Parse queue data: target|forest|qdl_state|symlation_state|nxmot_valid|alternatives_count
  IFS='|' read -r target_path forest qdl_state symlation_state nxmot_valid alternatives_count <<< "$queue_data"

  local basename=$(basename "$symlink_path")
  local node_dir="$node_base_dir/$forest/$basename"

  # Create NODE directory structure
  mkdir -p "$node_dir/alternatives"

  # Copy target content (dereference symlink)
  if [[ -f "$target_path" ]]; then
    cp -L "$target_path" "$node_dir/content" 2>/dev/null || {
      echo "[error] Failed to copy target: $target_path" >&2
      return 1
    }
  elif [[ -d "$target_path" ]]; then
    cp -rL "$target_path" "$node_dir/content" 2>/dev/null || {
      echo "[error] Failed to copy directory target: $target_path" >&2
      return 1
    }
  else
    echo "[error] Target doesn't exist: $target_path" >&2
    return 1
  fi

  # Create metadata JSON
  local alternatives_json="[]"
  if [[ $alternatives_count -gt 0 ]]; then
    local alternatives_data="${NODE_ALTERNATIVES[$symlink_path]}"
    # Convert newline-separated alternatives to JSON array
    alternatives_json=$(echo "$alternatives_data" | awk '{print "\"" $0 "\""}' | paste -sd ',' | sed 's/^/[/; s/$/]/')
  fi

  # Query bristlecone for additional metadata
  local bristlecone_metadata=""
  if command -v query_bristlecone_for_file &>/dev/null; then
    bristlecone_metadata=$(query_bristlecone_for_file "$basename" | head -1)
  fi

  # Generate meta.json
  cat > "$node_dir/meta.json" <<EOF
{
  "basename": "$basename",
  "symlink_path": "$symlink_path",
  "resolved_target": "$target_path",
  "forest": "$forest",
  "validation": {
    "qdl_state": "$qdl_state",
    "symlation_state": "$symlation_state",
    "nxmot_valid": $nxmot_valid
  },
  "reserved_space": {
    "alternatives_count": $alternatives_count,
    "alternatives": $alternatives_json
  },
  "bristlecone_metadata": "$bristlecone_metadata",
  "archived_timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
EOF

  # Copy collision alternatives to alternatives/ directory
  if [[ $alternatives_count -gt 0 ]]; then
    local alt_index=1
    while IFS= read -r alt_path; do
      [[ -z "$alt_path" ]] && continue
      local alt_basename=$(basename "$(dirname "$alt_path")")
      if [[ -f "$alt_path" ]]; then
        cp -L "$alt_path" "$node_dir/alternatives/${alt_index}_${alt_basename}.link" 2>/dev/null
      fi
      ((alt_index++))
    done <<< "${NODE_ALTERNATIVES[$symlink_path]}"
  fi

  echo "[node] Archived: $forest/$basename (target: $target_path, alternatives: $alternatives_count)" >&2
  return 0
}

# Generate NODE_MANIFEST.tsv with all archived symlinks
generate_node_manifest() {
  local manifest_file="$1"

  # Header
  echo -e "symlink_path\tforest\tbasename\ttarget_path\tqdl_state\tsymlation_state\tnxmot_valid\talternatives_count" > "$manifest_file"

  # Process all items in NODE_QUEUE
  for symlink_path in "${!NODE_QUEUE[@]}"; do
    local queue_data="${NODE_QUEUE[$symlink_path]}"
    # Parse: target|forest|qdl_state|symlation_state|nxmot_valid|alternatives_count
    IFS='|' read -r target_path forest qdl_state symlation_state nxmot_valid alternatives_count <<< "$queue_data"
    local basename=$(basename "$symlink_path")

    # Append to manifest
    echo -e "$symlink_path\t$forest\t$basename\t$target_path\t$qdl_state\t$symlation_state\t$nxmot_valid\t$alternatives_count" >> "$manifest_file"
  done

  echo "[node] Manifest generated: $manifest_file (${#NODE_QUEUE[@]} entries)" >&2
}

# Process entire symlink validation pipeline
# Returns: 0 if symlink validated and queued, 1 if rejected
process_symlink_validation_pipeline() {
  local symlink_path="$1"
  local target_path="$2"

  local basename=$(basename "$symlink_path")

  # Stage 1: QDL validation
  local qdl_state="QDL_UNAVAILABLE"
  if command -v validate_symlink_with_qdl &>/dev/null; then
    qdl_state=$(validate_symlink_with_qdl "$symlink_path" "$target_path")
  fi

  # Stage 2: Symlation validation
  local symlation_state="SYMLATION_UNAVAILABLE"
  if command -v validate_symlink_with_symlation &>/dev/null; then
    symlation_state=$(validate_symlink_with_symlation "$symlink_path")
  fi

  # Stage 3: NxMOT hierarchy validation
  local nxmot_valid=false
  if parse_nxmot_hierarchy "$symlink_path" 2>/dev/null; then
    nxmot_valid=true
  fi

  # Stage 4: Operator commutativity (if applicable)
  local commutativity_valid=true
  if ! check_operator_commutativity "$symlink_path" 2>/dev/null; then
    commutativity_valid=false
  fi

  # Decision: Accept or Reject
  local should_accept=true

  # Reject if QDL found quantum leap (recursive sandbox)
  if [[ "$qdl_state" == "QUANTUM_LEAP" ]]; then
    echo "[pipeline] Rejecting $symlink_path: QDL detected quantum leap (recursive sandbox)" >&2
    REJECTED_SYMLINKS["$symlink_path"]="quantum_leap"
    should_accept=false
  fi

  # Reject if symlation found conflict
  if [[ "$symlation_state" == "CONFLICT" ]]; then
    echo "[pipeline] Rejecting $symlink_path: Symlation priority conflict" >&2
    REJECTED_SYMLINKS["$symlink_path"]="symlation_conflict"
    should_accept=false
  fi

  # Reject if commutativity check failed
  if [[ "$commutativity_valid" == "false" ]]; then
    echo "[pipeline] Rejecting $symlink_path: Operator commutativity violation (C'GG'C)" >&2
    REJECTED_SYMLINKS["$symlink_path"]="commutativity_violation"
    should_accept=false
  fi

  # Accept: Queue for NODE archiving
  if [[ "$should_accept" == "true" ]]; then
    queue_for_node_archiving "$symlink_path" "$target_path" "$qdl_state" "$symlation_state" "$nxmot_valid"
    VALIDATED_SYMLINKS+=("$symlink_path")
    echo "[pipeline] Validated: $symlink_path (QDL: $qdl_state, Symlation: $symlation_state, NxMOT: $nxmot_valid)" >&2
    return 0
  else
    return 1
  fi
}

# Print comprehensive symlink validation statistics
print_symlink_validation_report() {
  echo "============================================" >&2
  echo "   Symlink Validation & NODE Report" >&2
  echo "============================================" >&2
  echo >&2

  # Discovery statistics
  echo "=== Discovery ===" >&2
  echo "Total symlinks discovered: ${#VALID_SYMLINKS[@]}" >&2
  echo "Broken symlinks excluded: ${#REJECTED_SYMLINKS[@]}" >&2
  echo "Validated and queued: ${#VALIDATED_SYMLINKS[@]}" >&2
  echo >&2

  # QDL state distribution
  echo "=== QDL State Distribution ===" >&2
  local qdl_safe=0 qdl_quantum_leap=0 qdl_bristlecone=0 qdl_unavailable=0
  for symlink_path in "${!NODE_QUEUE[@]}"; do
    local queue_data="${NODE_QUEUE[$symlink_path]}"
    IFS='|' read -r target_path forest qdl_state symlation_state nxmot_valid alternatives_count <<< "$queue_data"

    case "$qdl_state" in
      SAFE) ((qdl_safe++)) ;;
      QUANTUM_LEAP) ((qdl_quantum_leap++)) ;;
      BRISTLECONE) ((qdl_bristlecone++)) ;;
      *) ((qdl_unavailable++)) ;;
    esac
  done
  echo "  SAFE: $qdl_safe" >&2
  echo "  QUANTUM_LEAP: $qdl_quantum_leap" >&2
  echo "  BRISTLECONE: $qdl_bristlecone" >&2
  echo "  UNAVAILABLE: $qdl_unavailable" >&2
  echo >&2

  # Bristlecone forest distribution
  echo "=== Bristlecone Forest Distribution ===" >&2
  declare -A forest_counts
  for symlink_path in "${!NODE_QUEUE[@]}"; do
    local queue_data="${NODE_QUEUE[$symlink_path]}"
    IFS='|' read -r target_path forest qdl_state symlation_state nxmot_valid alternatives_count <<< "$queue_data"
    ((forest_counts[$forest]++))
  done

  for forest in cam pine answer symlate template manifest interface ultrathink unknown; do
    local count=${forest_counts[$forest]:-0}
    if [[ $count -gt 0 ]]; then
      echo "  $forest: $count files" >&2
    fi
  done
  echo >&2

  # Reserved space (collision alternatives)
  echo "=== Reserved Space (Collision Alternatives) ===" >&2
  local total_collisions=0
  local files_with_collisions=0
  for symlink_path in "${!NODE_QUEUE[@]}"; do
    local queue_data="${NODE_QUEUE[$symlink_path]}"
    IFS='|' read -r target_path forest qdl_state symlation_state nxmot_valid alternatives_count <<< "$queue_data"
    if [[ $alternatives_count -gt 0 ]]; then
      ((files_with_collisions++))
      ((total_collisions += alternatives_count))
    fi
  done

  local avg_alternatives=0
  if [[ $files_with_collisions -gt 0 ]]; then
    avg_alternatives=$((total_collisions / files_with_collisions))
  fi

  echo "  Total collision alternatives: $total_collisions" >&2
  echo "  Files with alternatives: $files_with_collisions" >&2
  echo "  Average alternatives per file: $avg_alternatives" >&2
  echo >&2

  # NxMOT validation
  echo "=== NxMOT Validation ===" >&2
  local nxmot_valid_count=0 nxmot_invalid_count=0
  for symlink_path in "${!NODE_QUEUE[@]}"; do
    local queue_data="${NODE_QUEUE[$symlink_path]}"
    IFS='|' read -r target_path forest qdl_state symlation_state nxmot_valid alternatives_count <<< "$queue_data"
    if [[ "$nxmot_valid" == "true" ]]; then
      ((nxmot_valid_count++))
    else
      ((nxmot_invalid_count++))
    fi
  done
  echo "  Valid hierarchy: $nxmot_valid_count" >&2
  echo "  Invalid hierarchy: $nxmot_invalid_count" >&2
  echo >&2

  # Rejection reasons
  if [[ ${#REJECTED_SYMLINKS[@]} -gt 0 ]]; then
    echo "=== Rejection Reasons ===" >&2
    declare -A rejection_counts
    for symlink_path in "${!REJECTED_SYMLINKS[@]}"; do
      local reason="${REJECTED_SYMLINKS[$symlink_path]}"
      ((rejection_counts[$reason]++))
    done

    for reason in "${!rejection_counts[@]}"; do
      echo "  $reason: ${rejection_counts[$reason]}" >&2
    done
    echo >&2
  fi

  # NODE archiving summary
  echo "=== NODE Structure ===" >&2
  echo "  Targets queued for archiving: ${#NODE_QUEUE[@]}" >&2
  echo "  Alternatives preserved: $total_collisions" >&2
  echo >&2

  echo "============================================" >&2
}

# Export functions for use in smcompress.sh
export -f is_valid_scope_tag
export -f parse_scope_argument
export -f is_valid_time_scope
export -f normalize_scope_path
export -f is_marked_hidden
export -f is_marked_not_hidden
export -f is_in_skeleton
export -f mark_hidden
export -f mark_not_hidden
export -f mark_sandbox
export -f mark_priority
export -f toggle_hidden_state
export -f apply_scope_tag
export -f persist_scope_config
export -f load_scope_config
export -f check_if_scope_filtering_needed
export -f should_include_path
export -f parse_scope_arguments
export -f validate_symlink_with_qdl
export -f validate_symlink_with_symlation
export -f parse_nxmot_hierarchy
export -f validate_nxmot_parent
export -f validate_nxmot_intermediate
export -f validate_nxmot_child
export -f check_operator_commutativity
export -f query_bristlecone_for_file
export -f get_collision_alternatives
export -f classify_to_bristlecone_forest
export -f queue_for_node_archiving
export -f copy_to_node_structure
export -f generate_node_manifest
export -f process_symlink_validation_pipeline
export -f print_symlink_validation_report
