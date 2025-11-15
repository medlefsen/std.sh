#!/usr/bin/env bash
# identity_memory.sh - Identity-based argument memory system for sbmerge.sh
# Implements human@machine file structure for session persistence
# Part of the Ready→Set→Go philosophy with orthogonal --scope and --compress

# ============================================================================
# IDENTITY MEMORY CONFIGURATION
# ============================================================================

IDENTITY_MEMORY_DIR="${IDENTITY_MEMORY_DIR:-.sbmerge_identity}"
IDENTITY_MEMORY_FILE=""

# Current identity context
CURRENT_IDENTITY_USER="${SESSION_IDENTITY_USER:-$(whoami)}"
CURRENT_IDENTITY_SERVER="${SESSION_IDENTITY_SERVER:-$(hostname)}"
CURRENT_IDENTITY_SPECTRUM="${SESSION_IDENTITY_SPECTRUM:-}"

# ============================================================================
# IDENTITY FILE STRUCTURE
# ============================================================================
# Format: <user>@<server>[→<spectrum>].human@machine
#
# File contents (TSV format):
# # Identity Memory: <identity>
# # Created: <timestamp>
# # Last Updated: <timestamp>
# #
# # FORMAT: timestamp\ttype\tvalue\thidden\ttags
#
# Example entries:
# 2025-11-11T03:55:13Z  git        4liod/4liod                           0  source,primary
# 2025-11-11T03:55:13Z  archive    archive1.tar.gz                       0  backup
# 2025-11-11T03:55:13Z  archive    archive2.tar                          1  temp,sandbox
# 2025-11-11T03:55:13Z  path       ./subdir                              0  merge-target
# 2025-11-11T03:55:13Z  scope      tag:production                        0  active
# ============================================================================

compute_identity_filename() {
  local user="${1:-$CURRENT_IDENTITY_USER}"
  local server="${2:-$CURRENT_IDENTITY_SERVER}"
  local spectrum="${3:-$CURRENT_IDENTITY_SPECTRUM}"

  if [[ -n "$spectrum" ]]; then
    echo "${user}@${server}→${spectrum}.human@machine"
  else
    echo "${user}@${server}.human@machine"
  fi
}

init_identity_memory() {
  local user="${1:-$CURRENT_IDENTITY_USER}"
  local server="${2:-$CURRENT_IDENTITY_SERVER}"
  local spectrum="${3:-$CURRENT_IDENTITY_SPECTRUM}"

  mkdir -p "$IDENTITY_MEMORY_DIR"

  local filename=$(compute_identity_filename "$user" "$server" "$spectrum")
  IDENTITY_MEMORY_FILE="$IDENTITY_MEMORY_DIR/$filename"

  if [[ ! -f "$IDENTITY_MEMORY_FILE" ]]; then
    local timestamp=$(date -u '+%Y-%m-%dT%H:%M:%SZ')
    cat > "$IDENTITY_MEMORY_FILE" <<EOF
# Identity Memory: ${user}@${server}${spectrum:+ → $spectrum}
# Created: $timestamp
# Last Updated: $timestamp
#
# FORMAT: timestamp	type	value	hidden	tags
# Types: git, archive, path, scope, compress
# Hidden: 0 (visible/not-hidden) or 1 (hidden)
# Tags: comma-separated metadata tags
#
EOF
    echo "[identity] Initialized: $IDENTITY_MEMORY_FILE" >&2
  fi

  echo "$IDENTITY_MEMORY_FILE"
}

memorize_argument() {
  local arg_type="$1"
  local arg_value="$2"
  local hidden="${3:-0}"
  local tags="${4:-}"

  if [[ -z "$IDENTITY_MEMORY_FILE" ]]; then
    init_identity_memory >&2
  fi

  local timestamp=$(date -u '+%Y-%m-%dT%H:%M:%SZ')

  # Check if argument already exists
  if grep -q "^[^\t]*\t${arg_type}\t${arg_value}\t" "$IDENTITY_MEMORY_FILE" 2>/dev/null; then
    echo "[identity] Argument already memorized: $arg_type:$arg_value" >&2
    return 0
  fi

  # Append new entry
  printf "%s\t%s\t%s\t%s\t%s\n" "$timestamp" "$arg_type" "$arg_value" "$hidden" "$tags" >> "$IDENTITY_MEMORY_FILE"

  # Update last modified timestamp
  sed -i "s/^# Last Updated: .*$/# Last Updated: $timestamp/" "$IDENTITY_MEMORY_FILE"

  echo "[identity] Memorized: $arg_type:$arg_value (hidden=$hidden, tags=$tags)" >&2
  return 0
}

recall_arguments() {
  local arg_type="${1:-}"
  local include_hidden="${2:-0}"

  if [[ -z "$IDENTITY_MEMORY_FILE" ]] || [[ ! -f "$IDENTITY_MEMORY_FILE" ]]; then
    echo "[identity] No memory file found" >&2
    return 1
  fi

  # Filter by type if specified
  local filter_pattern="^[^\t#]*\t"
  if [[ -n "$arg_type" ]]; then
    filter_pattern="${filter_pattern}${arg_type}\t"
  else
    filter_pattern="${filter_pattern}[^\t]*\t"
  fi

  # Read and filter entries
  while IFS=$'\t' read -r timestamp type value hidden tags; do
    # Skip comments and empty lines
    [[ "$timestamp" =~ ^# ]] && continue
    [[ -z "$timestamp" ]] && continue

    # Filter by hidden flag
    if [[ $include_hidden -eq 0 ]] && [[ $hidden -eq 1 ]]; then
      continue
    fi

    # Filter by type
    if [[ -n "$arg_type" ]] && [[ "$type" != "$arg_type" ]]; then
      continue
    fi

    echo "$value"
  done < "$IDENTITY_MEMORY_FILE"
}

toggle_hidden_state() {
  local arg_value="$1"

  if [[ -z "$IDENTITY_MEMORY_FILE" ]] || [[ ! -f "$IDENTITY_MEMORY_FILE" ]]; then
    echo "[identity] No memory file found" >&2
    return 1
  fi

  # Find the argument and toggle its hidden state
  local temp_file="${IDENTITY_MEMORY_FILE}.tmp"
  local found=0
  local new_hidden_state=0

  while IFS=$'\t' read -r timestamp type value hidden tags; do
    if [[ "$value" == "$arg_value" ]]; then
      found=1
      # Toggle hidden state
      if [[ $hidden -eq 0 ]]; then
        new_hidden_state=1
      else
        new_hidden_state=0
      fi
      printf "%s\t%s\t%s\t%s\t%s\n" "$timestamp" "$type" "$value" "$new_hidden_state" "$tags"
      echo "[identity] Toggled hidden state for: $arg_value (hidden=$new_hidden_state)" >&2
    else
      printf "%s\t%s\t%s\t%s\t%s\n" "$timestamp" "$type" "$value" "$hidden" "$tags"
    fi
  done < "$IDENTITY_MEMORY_FILE" > "$temp_file"

  if [[ $found -eq 1 ]]; then
    mv "$temp_file" "$IDENTITY_MEMORY_FILE"
    return 0
  else
    rm -f "$temp_file"
    echo "[identity] Argument not found: $arg_value" >&2
    return 1
  fi
}

set_hidden_state() {
  local arg_value="$1"
  local hidden_state="$2"

  if [[ -z "$IDENTITY_MEMORY_FILE" ]] || [[ ! -f "$IDENTITY_MEMORY_FILE" ]]; then
    echo "[identity] No memory file found" >&2
    return 1
  fi

  # Find the argument and set its hidden state
  local temp_file="${IDENTITY_MEMORY_FILE}.tmp"
  local found=0

  while IFS=$'\t' read -r timestamp type value hidden tags; do
    if [[ "$value" == "$arg_value" ]]; then
      found=1
      printf "%s\t%s\t%s\t%s\t%s\n" "$timestamp" "$type" "$value" "$hidden_state" "$tags"
      echo "[identity] Set hidden state for: $arg_value (hidden=$hidden_state)" >&2
    else
      printf "%s\t%s\t%s\t%s\t%s\n" "$timestamp" "$type" "$value" "$hidden" "$tags"
    fi
  done < "$IDENTITY_MEMORY_FILE" > "$temp_file"

  if [[ $found -eq 1 ]]; then
    mv "$temp_file" "$IDENTITY_MEMORY_FILE"
    return 0
  else
    rm -f "$temp_file"
    echo "[identity] Argument not found: $arg_value" >&2
    return 1
  fi
}

add_tags() {
  local arg_value="$1"
  shift
  local new_tags="$*"

  if [[ -z "$IDENTITY_MEMORY_FILE" ]] || [[ ! -f "$IDENTITY_MEMORY_FILE" ]]; then
    echo "[identity] No memory file found" >&2
    return 1
  fi

  local temp_file="${IDENTITY_MEMORY_FILE}.tmp"
  local found=0

  while IFS=$'\t' read -r timestamp type value hidden tags; do
    if [[ "$value" == "$arg_value" ]]; then
      found=1
      # Merge tags (avoid duplicates)
      local merged_tags="$tags"
      if [[ -n "$tags" ]] && [[ -n "$new_tags" ]]; then
        merged_tags="${tags},${new_tags}"
      elif [[ -n "$new_tags" ]]; then
        merged_tags="$new_tags"
      fi
      printf "%s\t%s\t%s\t%s\t%s\n" "$timestamp" "$type" "$value" "$hidden" "$merged_tags"
      echo "[identity] Added tags to: $arg_value (tags=$merged_tags)" >&2
    else
      printf "%s\t%s\t%s\t%s\t%s\n" "$timestamp" "$type" "$value" "$hidden" "$tags"
    fi
  done < "$IDENTITY_MEMORY_FILE" > "$temp_file"

  if [[ $found -eq 1 ]]; then
    mv "$temp_file" "$IDENTITY_MEMORY_FILE"
    return 0
  else
    rm -f "$temp_file"
    echo "[identity] Argument not found: $arg_value" >&2
    return 1
  fi
}

display_identity_memory() {
  local include_hidden="${1:-0}"

  if [[ -z "$IDENTITY_MEMORY_FILE" ]] || [[ ! -f "$IDENTITY_MEMORY_FILE" ]]; then
    echo "[identity] No memory file found" >&2
    return 1
  fi

  echo
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "  Identity Memory: $(basename "$IDENTITY_MEMORY_FILE" .human@machine)"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

  # Display header info
  grep "^#" "$IDENTITY_MEMORY_FILE" | head -3

  echo
  echo "Arguments:"

  local visible_count=0
  local hidden_count=0

  while IFS=$'\t' read -r timestamp type value hidden tags; do
    [[ "$timestamp" =~ ^# ]] && continue
    [[ -z "$timestamp" ]] && continue

    if [[ $hidden -eq 1 ]]; then
      ((hidden_count++))
      if [[ $include_hidden -eq 1 ]]; then
        echo "  🔒 [$type] $value (tags: ${tags:-none})"
      fi
    else
      ((visible_count++))
      echo "  📌 [$type] $value (tags: ${tags:-none})"
    fi
  done < "$IDENTITY_MEMORY_FILE"

  echo
  echo "Summary: $visible_count visible, $hidden_count hidden"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo
}

# ============================================================================
# BATCH OPERATIONS
# ============================================================================

memorize_classified_arguments() {
  local git_array_name="$1"
  local archive_array_name="$2"
  local path_array_name="$3"

  local -n git_refs="$git_array_name"
  local -n archive_refs="$archive_array_name"
  local -n path_refs="$path_array_name"

  # Initialize identity memory if needed
  init_identity_memory >&2

  # Memorize all classified arguments
  for repo in "${git_refs[@]}"; do
    memorize_argument "git" "$repo" 0 "source,repository"
  done

  for archive in "${archive_refs[@]}"; do
    memorize_argument "archive" "$archive" 0 "backup"
  done

  for path in "${path_refs[@]}"; do
    memorize_argument "path" "$path" 0 "merge-target"
  done

  echo "[identity] Memorized ${#git_refs[@]} git repos, ${#archive_refs[@]} archives, ${#path_refs[@]} paths" >&2
}

# ============================================================================
# EXPORT FUNCTIONS
# ============================================================================

export -f compute_identity_filename
export -f init_identity_memory
export -f memorize_argument
export -f recall_arguments
export -f toggle_hidden_state
export -f set_hidden_state
export -f add_tags
export -f display_identity_memory
export -f memorize_classified_arguments
