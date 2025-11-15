#!/usr/bin/env bash
# sb_classification.sh - SandBox Classification System
# Manages file classification for archive handling and conflict resolution
#
# Version: 1.0.0
# Date: 2025-11-13
# Part of: sbmerge.sh infrastructure

set -euo pipefail

# ============================================================================
# CLASSIFICATION TYPES
# ============================================================================

# Six SB classification types (priority order for conflict resolution)
declare -A SB_CLASSIFICATIONS=(
  [SBDTA]="Should Be Defended Through Archives (authoritative - highest priority)"
  [SBATA]="Should Be Add To Archive (pending archival)"
  [SBAIA]="Should Be Already In Archive (archived)"
  [SBAAIA]="Should Be Already Add In Archive (SBATA that was archived)"
  [SBIIA]="Should Be Ignore In Archive (skip SB scan)"
  [SBNIA]="Should Be Not In Archive (prohibited - lowest priority)"
)

# Priority order (highest to lowest)
declare -a SB_PRIORITY_ORDER=(
  "SBDTA"   # Authoritative - defend at all costs
  "SBATA"   # Pending - must archive before overwrite
  "SBAIA"   # Already archived - safe to reference
  "SBAAIA"  # Already added to archive - safe
  "SBIIA"   # Ignore - can skip
  "SBNIA"   # Prohibited - should not be in archive
)

# ============================================================================
# MANIFEST CONFIGURATION
# ============================================================================

# Manifest file patterns (relative to repository root)
readonly SB_MANIFEST_PREFIX=".sb_manifest"
readonly SB_STAMPS_FILE=".sb_stamps.unified"
readonly SB_STATS_FILE=".sb_statistics.json"

# Manifest entry format:
# [CLASS] ISO_DATE : SOURCE : DESTINATION : CHECKSUM : STAMP_REF
readonly SB_MANIFEST_SEPARATOR=" : "

# ============================================================================
# CORE CLASSIFICATION FUNCTIONS
# ============================================================================

validate_classification() {
  local class="$1"

  if [[ -z "${SB_CLASSIFICATIONS[$class]:-}" ]]; then
    echo "[sb-error] Invalid classification: $class" >&2
    echo "[sb-error] Valid types: ${!SB_CLASSIFICATIONS[*]}" >&2
    return 1
  fi

  return 0
}

get_classification_description() {
  local class="$1"

  if ! validate_classification "$class"; then
    return 1
  fi

  echo "${SB_CLASSIFICATIONS[$class]}"
}

get_classification_priority() {
  local class="$1"

  if ! validate_classification "$class"; then
    return 1
  fi

  # Find index in priority array (0 = highest priority)
  for i in "${!SB_PRIORITY_ORDER[@]}"; do
    if [[ "${SB_PRIORITY_ORDER[$i]}" == "$class" ]]; then
      echo "$i"
      return 0
    fi
  done

  echo "999"  # Unknown = lowest priority
  return 1
}

compare_classification_priority() {
  local class1="$1"
  local class2="$2"

  local priority1=$(get_classification_priority "$class1")
  local priority2=$(get_classification_priority "$class2")

  if [[ $priority1 -lt $priority2 ]]; then
    echo "higher"
  elif [[ $priority1 -gt $priority2 ]]; then
    echo "lower"
  else
    echo "equal"
  fi
}

# ============================================================================
# FILE CLASSIFICATION LOGIC
# ============================================================================

classify_file() {
  local file_path="$1"
  local context="${2:-auto}"  # auto, new, update, conflict
  local repo_root="${3:-.}"

  # Default classification based on context
  case "$context" in
    new)
      # New files start as SBATA (should be added to archive)
      echo "SBATA"
      ;;
    update)
      # Updated files need to check existing classification
      local existing=$(get_classification "$file_path" "$repo_root")
      if [[ -n "$existing" ]]; then
        # Keep existing unless it's SBATA (which should become SBAAIA after archival)
        if [[ "$existing" == "SBATA" ]]; then
          echo "SBATA"  # Still pending
        else
          echo "$existing"
        fi
      else
        echo "SBATA"
      fi
      ;;
    conflict)
      # Conflicts default to SBDTA (defend through archives)
      echo "SBDTA"
      ;;
    auto|*)
      # Auto-detection logic
      if [[ -f "$repo_root/$file_path" ]]; then
        # File exists in repo - check manifest
        local existing=$(get_classification "$file_path" "$repo_root")
        if [[ -n "$existing" ]]; then
          echo "$existing"
        else
          # Exists but not classified - assume already in archive
          echo "SBAIA"
        fi
      else
        # New file - should be added to archive
        echo "SBATA"
      fi
      ;;
  esac
}

get_classification() {
  local file_path="$1"
  local repo_root="${2:-.}"
  local identity="${3:-$(whoami)}"

  local manifest_file="$repo_root/${SB_MANIFEST_PREFIX}.${identity}"

  if [[ ! -f "$manifest_file" ]]; then
    return 0  # No classification yet
  fi

  # Search for most recent entry for this file path
  # Format: [CLASS] DATE : SOURCE : DEST : CHECKSUM : STAMP
  local classification=$(grep -F ":${file_path}:" "$manifest_file" 2>/dev/null | tail -n 1 | cut -d' ' -f1 | tr -d '[]')

  if [[ -n "$classification" ]]; then
    echo "$classification"
  fi
}

update_classification() {
  local file_path="$1"
  local new_class="$2"
  local repo_root="${3:-.}"
  local identity="${4:-$(whoami)}"
  local source_path="${5:-$file_path}"

  if ! validate_classification "$new_class"; then
    return 1
  fi

  local manifest_file="$repo_root/${SB_MANIFEST_PREFIX}.${identity}"
  local timestamp=$(date -u '+%Y-%m-%dT%H:%M:%SZ')

  # Calculate checksum
  local checksum=""
  if [[ -f "$repo_root/$file_path" ]]; then
    checksum=$(sha256sum "$repo_root/$file_path" 2>/dev/null | cut -d' ' -f1 || echo "missing")
  else
    checksum="new"
  fi

  # Get or create stamp reference
  local stamp_ref=$(sb_stamps_add "$checksum" "$repo_root")

  # Add entry to manifest
  echo "[$new_class] $timestamp${SB_MANIFEST_SEPARATOR}${source_path}${SB_MANIFEST_SEPARATOR}${file_path}${SB_MANIFEST_SEPARATOR}${checksum}${SB_MANIFEST_SEPARATOR}${stamp_ref}" >> "$manifest_file"

  echo "[sb-info] Updated classification: $file_path → $new_class" >&2
  return 0
}

# ============================================================================
# STAMP DEDUPLICATION SYSTEM
# ============================================================================

sb_stamps_add() {
  local checksum="$1"
  local repo_root="${2:-.}"

  local stamps_file="$repo_root/$SB_STAMPS_FILE"

  # Initialize stamps file if needed
  if [[ ! -f "$stamps_file" ]]; then
    echo "# SB Unified Stamp File - Deduplicates checksums across sources" > "$stamps_file"
    echo "# Format: @stamp_id : isomere_count : checksum1,checksum2,..." >> "$stamps_file"
    echo "" >> "$stamps_file"
  fi

  # Check if checksum already exists
  local existing_stamp=$(grep -F ":${checksum}" "$stamps_file" 2>/dev/null | cut -d':' -f1 | tr -d ' ')

  if [[ -n "$existing_stamp" ]]; then
    # Increment isomere count
    local line=$(grep "^${existing_stamp} :" "$stamps_file")
    local current_count=$(echo "$line" | cut -d':' -f2 | tr -d ' ')
    local new_count=$((current_count + 1))

    # Update count (portable sed)
    if [[ "$(uname)" == "Darwin" ]]; then
      sed -i '' "s/^${existing_stamp} : ${current_count} :/${existing_stamp} : ${new_count} :/" "$stamps_file"
    else
      sed -i "s/^${existing_stamp} : ${current_count} :/${existing_stamp} : ${new_count} :/" "$stamps_file"
    fi

    echo "$existing_stamp"
  else
    # Create new stamp
    local stamp_id="@stamp_$(date +%s)_$$"
    echo "${stamp_id} : 1 : ${checksum}" >> "$stamps_file"
    echo "$stamp_id"
  fi
}

sb_stamps_get_isomere_count() {
  local stamp_ref="$1"
  local repo_root="${2:-.}"

  local stamps_file="$repo_root/$SB_STAMPS_FILE"

  if [[ ! -f "$stamps_file" ]]; then
    echo "0"
    return 0
  fi

  local count=$(grep "^${stamp_ref} :" "$stamps_file" 2>/dev/null | cut -d':' -f2 | tr -d ' ')
  echo "${count:-0}"
}

# ============================================================================
# QUADRILATE RESOLUTION SYSTEM
# ============================================================================

resolve_conflict_via_classification() {
  local file_path="$1"
  local sandbox_class="$2"
  local repo_class="$3"

  # Compare priorities
  local comparison=$(compare_classification_priority "$sandbox_class" "$repo_class")

  case "$comparison" in
    higher)
      echo "sandbox"
      echo "[sb-resolution] Sandbox version ($sandbox_class) has higher priority than repo ($repo_class)" >&2
      ;;
    lower)
      echo "repo"
      echo "[sb-resolution] Repo version ($repo_class) has higher priority than sandbox ($sandbox_class)" >&2
      ;;
    equal)
      echo "manual"
      echo "[sb-resolution] Both versions have equal priority ($sandbox_class) - manual resolution required" >&2
      ;;
  esac
}

validate_overwrite() {
  local file_path="$1"
  local file_class="$2"
  local repo_root="${3:-.}"
  local identity="${4:-$(whoami)}"

  # SBATA files cannot be overwritten without archiving first
  if [[ "$file_class" == "SBATA" ]]; then
    echo "[sb-error] Cannot overwrite SBATA file without archiving: $file_path" >&2
    echo "[sb-error] Use 'smcompress.sh --sb-cycle' to archive pending files" >&2
    return 1
  fi

  # SBDTA files require explicit confirmation
  if [[ "$file_class" == "SBDTA" ]]; then
    echo "[sb-warn] Attempting to overwrite authoritative (SBDTA) file: $file_path" >&2
    read -rp "[sb-prompt] Type 'OVERRIDE' to confirm: " confirm >&2
    if [[ "$confirm" != "OVERRIDE" ]]; then
      echo "[sb-info] Overwrite cancelled" >&2
      return 1
    fi
  fi

  return 0
}

get_resolution_hint() {
  local file_path="$1"
  local sandbox_class="$2"
  local repo_class="$3"

  local suggestion=$(resolve_conflict_via_classification "$file_path" "$sandbox_class" "$repo_class" 2>/dev/null)

  case "$suggestion" in
    sandbox)
      echo "→ Classification suggests: Keep sandbox version ($sandbox_class > $repo_class)"
      ;;
    repo)
      echo "→ Classification suggests: Keep repo version ($repo_class > $sandbox_class)"
      ;;
    manual)
      echo "→ Classification suggests: Manual review required (both $sandbox_class)"
      ;;
  esac
}

# ============================================================================
# MANIFEST MANAGEMENT
# ============================================================================

sb_manifest_init() {
  local repo_root="${1:-.}"
  local identity="${2:-$(whoami)}"

  local manifest_file="$repo_root/${SB_MANIFEST_PREFIX}.${identity}"

  if [[ -f "$manifest_file" ]]; then
    echo "[sb-info] Manifest already exists: $manifest_file" >&2
    return 0
  fi

  mkdir -p "$repo_root"

  cat > "$manifest_file" <<EOF
# SB Classification Manifest - Identity: $identity
# Created: $(date -u '+%Y-%m-%d %H:%M:%S UTC')
# Format: [CLASS] ISO_DATE : SOURCE_PATH : DEST_PATH : CHECKSUM : STAMP_REF
#
# Classification Types:
#   SBDTA  - Should Be Defended Through Archives (authoritative)
#   SBATA  - Should Be Add To Archive (pending archival)
#   SBAIA  - Should Be Already In Archive (archived)
#   SBAAIA - Should Be Already Add In Archive (SBATA → archived)
#   SBIIA  - Should Be Ignore In Archive (skip SB scan)
#   SBNIA  - Should Be Not In Archive (prohibited)
#

EOF

  echo "[sb-info] Initialized manifest: $manifest_file" >&2
  return 0
}

sb_manifest_add_entry() {
  local file_path="$1"
  local classification="$2"
  local repo_root="${3:-.}"
  local identity="${4:-$(whoami)}"
  local source_path="${5:-$file_path}"

  # Initialize manifest if needed
  sb_manifest_init "$repo_root" "$identity" >/dev/null 2>&1 || true

  # Add entry via update_classification
  update_classification "$file_path" "$classification" "$repo_root" "$identity" "$source_path"
}

sb_manifest_query() {
  local file_pattern="$1"
  local repo_root="${2:-.}"
  local identity="${3:-*}"

  echo "[sb-query] Searching manifests for: $file_pattern (identity: $identity)" >&2
  echo "" >&2

  for manifest in "$repo_root/${SB_MANIFEST_PREFIX}.${identity}"; do
    if [[ -f "$manifest" ]]; then
      local manifest_identity=$(basename "$manifest" | sed "s/^${SB_MANIFEST_PREFIX}\.//")
      echo "=== Identity: $manifest_identity ===" >&2

      if [[ "$file_pattern" == "*" ]]; then
        grep -v '^#' "$manifest" | grep -v '^$' || true
      else
        grep -F "$file_pattern" "$manifest" | grep -v '^#' || true
      fi

      echo "" >&2
    fi
  done
}

sb_manifest_statistics() {
  local repo_root="${1:-.}"
  local identity="${2:-*}"

  echo "[sb-stats] Generating statistics for identity: $identity" >&2
  echo "" >&2

  declare -A class_counts
  for class in "${!SB_CLASSIFICATIONS[@]}"; do
    class_counts[$class]=0
  done

  for manifest in "$repo_root/${SB_MANIFEST_PREFIX}.${identity}"; do
    if [[ -f "$manifest" ]]; then
      local manifest_identity=$(basename "$manifest" | sed "s/^${SB_MANIFEST_PREFIX}\.//")

      echo "Identity: $manifest_identity" >&2

      for class in "${!SB_CLASSIFICATIONS[@]}"; do
        local count=$(grep -c "^\[$class\]" "$manifest" 2>/dev/null || echo "0")
        class_counts[$class]=$((${class_counts[$class]} + count))
        printf "  %-8s : %5d files\n" "$class" "$count" >&2
      done

      echo "" >&2
    fi
  done

  echo "=== Total Across All Identities ===" >&2
  for class in "${SB_PRIORITY_ORDER[@]}"; do
    printf "  %-8s : %5d files\n" "$class" "${class_counts[$class]}" >&2
  done
}

# ============================================================================
# COMMAND-LINE INTERFACE
# ============================================================================

show_help() {
  cat <<EOF
sb_classification.sh - SandBox Classification System

Usage: $0 <command> [options]

Commands:
  init <repo> [identity]              Initialize manifest for identity
  classify <file> [context] [repo]    Classify a file (context: auto|new|update|conflict)
  get <file> [repo] [identity]        Get current classification
  update <file> <class> [repo] [id]   Update file classification
  resolve <file> <sb_class> <repo_class>  Get conflict resolution hint
  validate <file> <class> [repo]      Validate overwrite is allowed
  query <pattern> [repo] [identity]   Query manifest entries
  stats [repo] [identity]             Show classification statistics
  stamps <checksum> [repo]            Add/query stamp reference

Classification Types (priority order):
  SBDTA   - Should Be Defended Through Archives (authoritative)
  SBATA   - Should Be Add To Archive (pending archival)
  SBAIA   - Should Be Already In Archive (archived)
  SBAAIA  - Should Be Already Add In Archive (SBATA → archived)
  SBIIA   - Should Be Ignore In Archive (skip SB scan)
  SBNIA   - Should Be Not In Archive (prohibited)

Examples:
  # Initialize manifest
  $0 init /repo/path user@machine

  # Classify new file
  $0 classify scripts/new_file.sh new /repo/path

  # Get classification
  $0 get scripts/file.sh /repo/path

  # Update classification
  $0 update scripts/file.sh SBDTA /repo/path

  # Resolve conflict
  $0 resolve scripts/conflict.sh SBDTA SBATA

  # Check if overwrite allowed
  $0 validate scripts/file.sh SBATA /repo/path

  # Query all SBATA files
  $0 query SBATA /repo/path

  # Show statistics
  $0 stats /repo/path

EOF
}

main() {
  if [[ $# -eq 0 ]]; then
    show_help
    exit 0
  fi

  local command="$1"
  shift

  case "$command" in
    init)
      sb_manifest_init "${1:-.}" "${2:-$(whoami)}"
      ;;
    classify)
      classify_file "${1:?file required}" "${2:-auto}" "${3:-.}"
      ;;
    get)
      get_classification "${1:?file required}" "${2:-.}" "${3:-$(whoami)}"
      ;;
    update)
      update_classification "${1:?file required}" "${2:?classification required}" "${3:-.}" "${4:-$(whoami)}" "${5:-$1}"
      ;;
    resolve)
      resolve_conflict_via_classification "${1:?file required}" "${2:?sandbox class required}" "${3:?repo class required}"
      ;;
    validate)
      validate_overwrite "${1:?file required}" "${2:?classification required}" "${3:-.}" "${4:-$(whoami)}"
      ;;
    query)
      sb_manifest_query "${1:?pattern required}" "${2:-.}" "${3:-*}"
      ;;
    stats)
      sb_manifest_statistics "${1:-.}" "${2:-*}"
      ;;
    stamps)
      sb_stamps_add "${1:?checksum required}" "${2:-.}"
      ;;
    help|--help|-h)
      show_help
      ;;
    *)
      echo "[sb-error] Unknown command: $command" >&2
      echo "Run '$0 help' for usage information" >&2
      exit 1
      ;;
  esac
}

# Run main if executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
