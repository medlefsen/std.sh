#!/usr/bin/env bash
# smart_backup.sh - Smart backup and state management for sbmerge.sh
# Provides intelligent backup strategies with minimal overhead

# ============================================================================
# BACKUP CONFIGURATION
# ============================================================================

BACKUP_DIR="${BACKUP_DIR:-.sbmerge_backups}"
BACKUP_RETENTION_DAYS="${BACKUP_RETENTION_DAYS:-7}"
BACKUP_MAX_SIZE_MB="${BACKUP_MAX_SIZE_MB:-100}"

# Artifact isolation directory (Ready→Set→Go compliance)
ARTIFACT_DIR="${ARTIFACT_DIR:-.sbmerge_artifacts}"

# ============================================================================
# PROTECTION & EXCLUSION CONFIGURATION
# ============================================================================

# Script infrastructure files (never process these)
SCRIPT_INFRASTRUCTURE=(
  "sbmerge.sh"
  "smart_backup.sh"
  "enhanced_classification.sh"
  "live_directory_safety.sh"
  "identity_memory.sh"
  "test_smart_backup_functions.sh"
)

# Auto-exclude patterns (never ask user, always exclude)
AUTO_EXCLUDE_PATTERNS=(
  "*.tar.gz/*"                              # Files inside tar.gz archives
  "*.tar.bz2/*"                             # Files inside tar.bz2 archives
  "*.zip/*"                                 # Files inside zip archives
  "*_[0-9][0-9][0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9].tar.gz/*"  # Timestamped archives
  ".sbmerge_*/*"                      # Our own working directories
  ".git/*"                                  # Git directory
  "*.default.git"                           # Generated artifacts
  "*.default.rdpath"                        # Generated artifacts
  "*.rdpath.git"                            # Generated artifacts
  "*.rej"                                   # Rejection files
  "*.backup"                                # Backup files
)

# ============================================================================
# PROTECTION FUNCTIONS
# ============================================================================

# Check if file is script infrastructure (self-exclusion)
is_script_infrastructure() {
  local file="$1"
  local basename="${file##*/}"

  # Remove any suffixes to get base name
  local clean_basename="${basename%%.*}"

  for infra_file in "${SCRIPT_INFRASTRUCTURE[@]}"; do
    local clean_infra="${infra_file%%.*}"
    if [[ "$basename" == "$infra_file"* ]] || [[ "$clean_basename" == "$clean_infra" ]]; then
      return 0  # Is infrastructure, skip
    fi
  done

  return 1  # Not infrastructure, process normally
}

# Check if file matches auto-exclude patterns
is_auto_excluded() {
  local file="$1"

  for pattern in "${AUTO_EXCLUDE_PATTERNS[@]}"; do
    # Use pattern matching
    if [[ "$file" == $pattern ]]; then
      return 0  # Auto-excluded
    fi
  done

  return 1  # Not excluded
}

# Comprehensive should-skip check
should_skip_file() {
  local file="$1"

  # Check infrastructure
  if is_script_infrastructure "$file"; then
    echo "[skip] Infrastructure file: ${file##*/}" >&2
    return 0
  fi

  # Check auto-exclude
  if is_auto_excluded "$file"; then
    echo "[skip] Auto-excluded: ${file##*/}" >&2
    return 0
  fi

  return 1  # Process this file
}

# ============================================================================
# BACKUP FUNCTIONS
# ============================================================================

create_backup() {
  local target="$1"
  local backup_name="${2:-$(basename "$target")}"
  local timestamp=$(date '+%Y%m%d_%H%M%S')

  if [[ ! -e "$target" ]]; then
    echo "[backup] Target does not exist: $target" >&2
    return 1
  fi

  mkdir -p "$BACKUP_DIR"

  local backup_file="$BACKUP_DIR/${backup_name}.${timestamp}.backup"

  if [[ -d "$target" ]]; then
    tar -czf "$backup_file" -C "$(dirname "$target")" "$(basename "$target")" 2>/dev/null
  else
    cp "$target" "$backup_file"
  fi

  if [[ -f "$backup_file" ]]; then
    echo "[backup] Created: $backup_file" >&2
    echo "$backup_file"
    return 0
  else
    echo "[backup] Failed to create backup" >&2
    return 1
  fi
}

restore_backup() {
  local backup_file="$1"
  local target="${2:-.}"

  if [[ ! -f "$backup_file" ]]; then
    echo "[backup] Backup file not found: $backup_file" >&2
    return 1
  fi

  if [[ "$backup_file" =~ \.tar\.(gz|bz2|xz)$ ]]; then
    tar -xzf "$backup_file" -C "$target" 2>/dev/null
  else
    cp "$backup_file" "$target"
  fi

  echo "[backup] Restored from: $backup_file" >&2
  return 0
}

list_backups() {
  if [[ ! -d "$BACKUP_DIR" ]]; then
    echo "[backup] No backups directory found" >&2
    return 1
  fi

  echo "[backup] Available backups:" >&2
  find "$BACKUP_DIR" -name "*.backup" -type f -printf "%T@ %p\n" 2>/dev/null | \
    sort -rn | \
    while read -r timestamp file; do
      local size=$(du -h "$file" 2>/dev/null | cut -f1)
      local date=$(date -d "@${timestamp%.*}" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo "unknown")
      echo "  $date  $size  $(basename "$file")"
    done
}

cleanup_old_backups() {
  local retention_days="${1:-$BACKUP_RETENTION_DAYS}"

  if [[ ! -d "$BACKUP_DIR" ]]; then
    return 0
  fi

  echo "[backup] Cleaning backups older than $retention_days days..." >&2
  find "$BACKUP_DIR" -name "*.backup" -type f -mtime "+$retention_days" -delete 2>/dev/null
}

# ============================================================================
# SMART BACKUP FUNCTIONS (SESSION-TRACKED, DIVERGENCE-AWARE)
# ============================================================================

# Fast divergence detection - only backs up when files actually differ
files_are_identical() {
  local file1="$1"
  local file2="$2"

  # Validate inputs
  if [[ ! -f "$file1" ]] || [[ ! -f "$file2" ]]; then
    return 1  # One or both files don't exist = different
  fi

  # Step 1: Compare sizes (very fast, catches most differences)
  local size1=$(stat -c%s "$file1" 2>/dev/null || echo 0)
  local size2=$(stat -c%s "$file2" 2>/dev/null || echo 0)

  if [[ "$size1" != "$size2" ]]; then
    return 1  # Different sizes = different files
  fi

  # Step 2: Byte comparison (only if sizes match)
  if cmp -s "$file1" "$file2"; then
    return 0  # Identical
  else
    return 1  # Different content
  fi
}

# Session-tracked divergent backups - only creates backups when files differ
create_divergent_backup() {
  local git_file="$1"
  local rdpath_file="$2"
  local session_name="$3"
  local base_file="$4"

  # Validate inputs
  if [[ ! -f "$git_file" ]] || [[ ! -f "$rdpath_file" ]]; then
    echo "[backup] Warning: One or both source files don't exist" >&2
    return 1
  fi

  # Check if files are identical (no backup needed)
  if files_are_identical "$git_file" "$rdpath_file"; then
    echo "[backup] Files identical, no backup needed: ${base_file##*/}" >&2
    return 1  # No backup created (files identical)
  fi

  # Create session-tracked backup names
  # Format: file.SESSION.SOURCE.backup
  local backup_git="${base_file}.${session_name}.git.backup"
  local backup_rdpath="${base_file}.${session_name}.rdpath.backup"

  # Create backups
  cp "$git_file" "$backup_git" 2>/dev/null || {
    echo "[backup] Failed to create git backup" >&2
    return 1
  }

  cp "$rdpath_file" "$backup_rdpath" 2>/dev/null || {
    echo "[backup] Failed to create rdpath backup" >&2
    rm -f "$backup_git"  # Clean up partial backup
    return 1
  }

  echo "[backup] Created session-tracked backups:" >&2
  echo "         ${backup_git##*/}" >&2
  echo "         ${backup_rdpath##*/}" >&2

  return 0  # Backups created successfully
}

# Track conflict resolution with rejection trail (.rej files)
resolve_conflict_with_tracking() {
  local git_conflict="$1"
  local rdpath_conflict="$2"
  local base_file="$3"
  local session_name="$4"
  local resolve_choice="$5"  # 'g', 'r', or 'm'

  # Validate inputs
  if [[ ! -f "$git_conflict" ]] && [[ ! -f "$rdpath_conflict" ]]; then
    echo "[resolve] Error: No conflict files found" >&2
    return 1
  fi

  # Check if we should skip this file (self-protection)
  if should_skip_file "$base_file"; then
    echo "[resolve] ⚠️  Skipping infrastructure file: ${base_file##*/}" >&2
    return 0
  fi

  # Create artifact directory for .rej files (Ready→Set→Go compliance)
  # Store .rej files in isolated directory, NOT in live tree
  mkdir -p "$ARTIFACT_DIR"

  # Get relative path structure for artifact storage
  local base_name="$(basename "$base_file")"
  local base_dir="$(dirname "$base_file")"
  local artifact_subdir="$ARTIFACT_DIR/$session_name"
  mkdir -p "$artifact_subdir"

  case "$resolve_choice" in
    g)
      # Keep Git, reject RDPATH
      if [[ -f "$git_conflict" ]]; then
        mv "$git_conflict" "$base_file" 2>/dev/null || cp "$git_conflict" "$base_file"
      fi
      if [[ -f "$rdpath_conflict" ]]; then
        # Store .rej in isolated artifact directory
        mv "$rdpath_conflict" "$artifact_subdir/${base_name}.rdpath.rej" 2>/dev/null
      fi
      echo "[resolve] ✅ Kept Git version" >&2
      echo "[resolve] ❌ Rejected to artifacts: ${base_name}.rdpath.rej" >&2
      ;;
    r)
      # Keep RDPATH, reject Git
      if [[ -f "$rdpath_conflict" ]]; then
        mv "$rdpath_conflict" "$base_file" 2>/dev/null || cp "$rdpath_conflict" "$base_file"
      fi
      if [[ -f "$git_conflict" ]]; then
        # Store .rej in isolated artifact directory
        mv "$git_conflict" "$artifact_subdir/${base_name}.git.rej" 2>/dev/null
      fi
      echo "[resolve] ✅ Kept RDPATH version" >&2
      echo "[resolve] ❌ Rejected to artifacts: ${base_name}.git.rej" >&2
      ;;
    m)
      # Manual merge - both originals become .rej
      if [[ -f "$git_conflict" ]]; then
        # Store .rej in isolated artifact directory
        mv "$git_conflict" "$artifact_subdir/${base_name}.git.rej" 2>/dev/null
      fi
      if [[ -f "$rdpath_conflict" ]]; then
        # Store .rej in isolated artifact directory
        mv "$rdpath_conflict" "$artifact_subdir/${base_name}.rdpath.rej" 2>/dev/null
      fi
      echo "[resolve] ✅ Using manually merged version" >&2
      echo "[resolve] ❌ Rejected to artifacts: ${base_name}.git.rej, ${base_name}.rdpath.rej" >&2
      ;;
    *)
      echo "[resolve] ❌ Invalid choice: $resolve_choice" >&2
      echo "[resolve] Valid choices: g (git), r (rdpath), m (manual)" >&2
      return 1
      ;;
  esac

  return 0
}

# Pre-merge summary display with visual indicators (✅ kept, ❌ rejected, ✓ unchanged)
display_merge_summary() {
  local session_name="$1"

  echo
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "  Merge Summary - Session: $session_name"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo

  # Find all .rej files for this session
  local rej_files=()
  mapfile -t rej_files < <(find . -name "*.${session_name}.*.rej" -type f 2>/dev/null | sort)

  # Find all .backup files for this session
  local backup_files=()
  mapfile -t backup_files < <(find . -name "*.${session_name}.*.backup" -type f 2>/dev/null | sort)

  # Build list of base files that were merged
  declare -A merged_files
  declare -A rejected_sources

  for rej_file in "${rej_files[@]}"; do
    # Extract base file name and source from .rej filename
    # Format: file.SESSION.SOURCE.rej
    local base_name="${rej_file}"
    base_name="${base_name%.${session_name}.*.rej}"
    base_name="${base_name%.${session_name}.git.rej}"
    base_name="${base_name%.${session_name}.rdpath.rej}"

    # Determine which source was rejected
    if [[ "$rej_file" == *".git.rej" ]]; then
      merged_files["$base_name"]="rdpath"
      rejected_sources["$rej_file"]="git"
    else
      merged_files["$base_name"]="git"
      rejected_sources["$rej_file"]="rdpath"
    fi
  done

  # Count merged files (safe for empty arrays)
  local merged_count=0
  if [[ -n "${merged_files[*]:-}" ]]; then
    merged_count=${#merged_files[@]}
  fi

  local rejected_count=${#rej_files[@]}

  # Display merged files
  if [[ $merged_count -gt 0 ]]; then
    echo "Files to be merged:"
    for base_file in "${!merged_files[@]}"; do
      local kept_source="${merged_files[$base_file]}"
      echo "  ✅ ${base_file##*/} (kept $kept_source version)"
    done
    echo
  fi

  # Display rejected files
  if [[ $rejected_count -gt 0 ]]; then
    echo "Files rejected:"
    for rej_file in "${rej_files[@]}"; do
      local source="${rejected_sources[$rej_file]:-unknown}"
      echo "  ❌ ${rej_file##*/} (discarded $source version)"
    done
    echo
  fi

  # Count unchanged files (have .backup but no .rej = identical)
  local unchanged_count=0
  declare -A backup_bases

  for backup_file in "${backup_files[@]}"; do
    local base_name="${backup_file%.${session_name}.*.backup}"
    backup_bases["$base_name"]=1
  done

  # Unchanged = in backups but not in merged_files
  for base in "${!backup_bases[@]}"; do
    if [[ -z "${merged_files[$base]:-}" ]]; then
      unchanged_count=$((unchanged_count + 1))
    fi
  done

  if [[ $unchanged_count -gt 0 ]]; then
    echo "Unchanged files (identical):"
    for base in "${!backup_bases[@]}"; do
      if [[ -z "${merged_files[$base]:-}" ]]; then
        echo "  ✓ ${base##*/}"
      fi
    done
    echo
  fi

  echo "Total: $merged_count merged, $rejected_count rejected, $unchanged_count unchanged"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo
}

# Prune duplicate backups - keep only most recent per session-source combination
prune_duplicate_backups() {
  local base_file="$1"
  local session_name="$2"

  if [[ ! -f "$base_file" ]]; then
    return 0
  fi

  local base_dir=$(dirname "$base_file")
  local base_name=$(basename "$base_file")

  # Find all backups for this file and session
  local backups=()
  mapfile -t backups < <(find "$base_dir" -name "${base_name}.${session_name}.*.backup" -type f 2>/dev/null)

  if [[ ${#backups[@]} -le 1 ]]; then
    return 0  # Nothing to prune
  fi

  # Group by source (git/rdpath)
  declare -A git_backups
  declare -A rdpath_backups

  for backup in "${backups[@]}"; do
    local mtime=$(stat -c%Y "$backup" 2>/dev/null || echo 0)

    if [[ "$backup" == *".git.backup" ]]; then
      git_backups["$mtime"]="$backup"
    else
      rdpath_backups["$mtime"]="$backup"
    fi
  done

  # Keep only newest for each source
  local kept_count=0
  local pruned_count=0

  for source_backups in git_backups rdpath_backups; do
    local -n backups_ref="$source_backups"
    local sorted_times=($(printf '%s\n' "${!backups_ref[@]}" | sort -rn))

    for i in "${!sorted_times[@]}"; do
      local time="${sorted_times[$i]}"
      local file="${backups_ref[$time]}"

      if [[ $i -eq 0 ]]; then
        # Keep newest
        kept_count=$((kept_count + 1))
      else
        # Remove older
        rm -f "$file" 2>/dev/null
        pruned_count=$((pruned_count + 1))
        echo "[backup] Pruned old backup: ${file##*/}" >&2
      fi
    done
  done

  if [[ $pruned_count -gt 0 ]]; then
    echo "[backup] Pruned $pruned_count duplicate backups, kept $kept_count" >&2
  fi

  return 0
}

# Export all functions
export -f is_script_infrastructure
export -f is_auto_excluded
export -f should_skip_file
export -f create_backup
export -f restore_backup
export -f list_backups
export -f cleanup_old_backups
export -f files_are_identical
export -f create_divergent_backup
export -f resolve_conflict_with_tracking
export -f display_merge_summary
export -f prune_duplicate_backups
