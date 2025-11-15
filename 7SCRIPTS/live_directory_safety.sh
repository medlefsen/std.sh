#!/usr/bin/env bash
# live_directory_safety.sh - Safety mechanisms for working with live directories
# Prevents accidental data loss and provides validation for merge operations

# ============================================================================
# SAFETY CONFIGURATION
# ============================================================================

# Critical paths that should never be modified without explicit confirmation
# NOTE: User home directories (/home/<user>) are NOT protected - users can work in their own space
# Only system-critical paths are protected
declare -a PROTECTED_PATHS=(
  "/"
  "/bin"
  "/boot"
  "/dev"
  "/etc"
  "/lib"
  "/lib64"
  "/proc"
  "/root"    # Root user's home - protected
  "/sbin"
  "/sys"
  "/usr"
  "/var/lib"  # System libraries - protected
  "/var/log"  # System logs - protected (but /var itself is OK)
)

# ============================================================================
# SAFETY CHECK FUNCTIONS
# ============================================================================

is_protected_path() {
  local path="$1"
  local resolved_path=$(readlink -f "$path" 2>/dev/null || echo "$path")

  for protected in "${PROTECTED_PATHS[@]}"; do
    if [[ "$resolved_path" == "$protected" ]] || [[ "$resolved_path" == "$protected"/* ]]; then
      return 0
    fi
  done

  return 1
}

is_git_repository() {
  local path="$1"

  if [[ -d "$path/.git" ]]; then
    return 0
  fi

  # Check if we're inside a git repo
  if command -v git &>/dev/null; then
    (cd "$path" && git rev-parse --git-dir &>/dev/null)
    return $?
  fi

  return 1
}

is_safe_to_modify() {
  local path="$1"

  # Protected system paths
  if is_protected_path "$path"; then
    echo "[safety] Path is protected: $path" >&2
    return 1
  fi

  # Check if it's a symbolic link to a protected location
  if [[ -L "$path" ]]; then
    local link_target=$(readlink -f "$path" 2>/dev/null)
    if is_protected_path "$link_target"; then
      echo "[safety] Symbolic link points to protected path: $path → $link_target" >&2
      return 1
    fi
  fi

  return 0
}

validate_merge_target() {
  local target="$1"

  # Check if target is safe
  if ! is_safe_to_modify "$target"; then
    return 1
  fi

  # Check if target exists
  if [[ -e "$target" ]]; then
    # If it's a git repo, verify it's not dirty
    if is_git_repository "$target"; then
      if command -v git &>/dev/null; then
        local status=$(cd "$target" && git status --porcelain 2>/dev/null)
        if [[ -n "$status" ]]; then
          echo "[safety] Git repository has uncommitted changes: $target" >&2
          echo "[safety] Please commit or stash changes before merging" >&2
          return 1
        fi
      fi
    fi
  fi

  return 0
}

confirm_destructive_operation() {
  local operation="$1"
  local target="$2"

  echo "[safety] Destructive operation requested:" >&2
  echo "  Operation: $operation" >&2
  echo "  Target: $target" >&2
  echo -n "[safety] Proceed? [y/N] " >&2
  read -r response

  response=${response,,}
  if [[ "$response" == "y" ]] || [[ "$response" == "yes" ]]; then
    return 0
  fi

  echo "[safety] Operation cancelled" >&2
  return 1
}

check_disk_space() {
  local path="$1"
  local required_mb="${2:-100}"

  if ! command -v df &>/dev/null; then
    echo "[safety] Cannot check disk space (df not available)" >&2
    return 0  # Assume OK if we can't check
  fi

  local available_mb=$(df -BM "$path" 2>/dev/null | awk 'NR==2 {print $4}' | sed 's/M//')

  if [[ -z "$available_mb" ]]; then
    echo "[safety] Cannot determine available disk space" >&2
    return 0
  fi

  if [[ $available_mb -lt $required_mb ]]; then
    echo "[safety] Insufficient disk space: ${available_mb}MB available, ${required_mb}MB required" >&2
    return 1
  fi

  return 0
}

create_safety_checkpoint() {
  local name="${1:-checkpoint}"
  local timestamp=$(date '+%Y%m%d_%H%M%S')
  local checkpoint_file=".safety_checkpoint_${name}_${timestamp}"

  {
    echo "# Safety Checkpoint: $name"
    echo "# Created: $(date)"
    echo "# PWD: $PWD"
    echo "# User: $(whoami)"
    echo "# Host: $(hostname)"
    echo ""
    echo "# Directory state:"
    find . -maxdepth 2 -type f -o -type d 2>/dev/null | sort
  } > "$checkpoint_file"

  echo "[safety] Checkpoint created: $checkpoint_file" >&2
  echo "$checkpoint_file"
  return 0
}

# ============================================================================
# LIVE DIRECTORY DETECTION AND MANAGEMENT
# ============================================================================

detect_live_directory() {
  local target_dir="$1"

  # Return early if target doesn't exist yet
  if [[ ! -e "$target_dir" ]]; then
    echo "SAFE_NEW"
    return 0
  fi

  # Get absolute paths for comparison
  local target_abs=$(realpath "$target_dir" 2>/dev/null || readlink -f "$target_dir" 2>/dev/null || echo "$target_dir")
  local current_abs=$(realpath "$(pwd)" 2>/dev/null || readlink -f "$(pwd)" 2>/dev/null)

  # Is target the current directory?
  if [[ "$target_abs" == "$current_abs" ]]; then
    echo "DANGER_CURRENT"
    return 1
  fi

  # Is target a parent of current?
  if [[ "$current_abs" == "$target_abs"* ]]; then
    echo "DANGER_PARENT"
    return 1
  fi

  # Is target created by sbmerge (managed)?
  if [[ -f "$target_dir/.sbmerge_managed" ]]; then
    echo "SAFE_MANAGED"
    return 0
  fi

  # External directory (exists but not managed)
  echo "WARNING_EXTERNAL"
  return 2
}

create_managed_directory() {
  local dir="$1"
  local session_name="${2:-unknown}"

  # Create directory if it doesn't exist
  mkdir -p "$dir"

  # Create marker file
  cat > "$dir/.sbmerge_managed" <<EOF
# This directory is managed by sbmerge.sh
# Created: $(date '+%Y-%m-%d %H:%M:%S')
# Session: $session_name
# Script: ${BASH_SOURCE[1]:-$0}
# PID: $$
# User: $(whoami)
# Host: $(hostname)
EOF

  echo "[info] Created managed directory: $dir" >&2
  return 0
}

create_safety_backup() {
  local target="$1"
  local backup_name="${2:-safety_backup}"

  if [[ ! -e "$target" ]]; then
    echo "[safety] Target does not exist, no backup needed: $target" >&2
    return 0
  fi

  local timestamp=$(date '+%Y%m%d_%H%M%S')
  local backup_path="${target}.${backup_name}_${timestamp}.backup"

  echo "[safety] Creating backup of: $target" >&2
  echo "[safety] Backup location: $backup_path" >&2

  # Use tar for directory, cp for file
  if [[ -d "$target" ]]; then
    if tar -czf "$backup_path.tar.gz" -C "$(dirname "$target")" "$(basename "$target")" 2>/dev/null; then
      echo "[safety] ✅ Directory backup created: $backup_path.tar.gz" >&2
      echo "$backup_path.tar.gz"
      return 0
    else
      echo "[safety] ❌ Failed to create directory backup" >&2
      return 1
    fi
  else
    if cp -p "$target" "$backup_path"; then
      echo "[safety] ✅ File backup created: $backup_path" >&2
      echo "$backup_path"
      return 0
    else
      echo "[safety] ❌ Failed to create file backup" >&2
      return 1
    fi
  fi
}

safety_check_before_merge() {
  local target="$1"
  local session_name="${2:-unknown}"
  local phase_mode="${3:-ready}"  # Default to 'ready' for phase-aware behavior
  local path_source="${4:-UNSET}"  # Track path origin: ARGS|MENU|UNSET

  # Determine if we're in a strict phase (Go) or exploratory phase (Ready/Set)
  local is_go_phase=0
  if [[ "$phase_mode" == "go" ]] || [[ "${SESSION_STATE:-}" == "G" ]]; then
    is_go_phase=1
  fi

  echo "" >&2
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" >&2
  echo "  Safety Check: $target" >&2
  if [[ $is_go_phase -eq 0 ]]; then
    echo "  Phase: Ready/Set (advisory mode)" >&2
  else
    echo "  Phase: Go (strict mode)" >&2
  fi
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" >&2
  echo "" >&2

  # Check if target is protected system path (ALWAYS blocked)
  if is_protected_path "$target"; then
    echo "╔═══════════════════════════════════════════════════════╗" >&2
    echo "║  🛑 BLOCKED: Protected System Path                   ║" >&2
    echo "╚═══════════════════════════════════════════════════════╝" >&2
    echo "" >&2
    echo "Cannot merge into protected system path: $target" >&2
    echo "This operation is blocked for your safety." >&2
    echo "" >&2
    exit 1
  fi

  local safety_status=$(detect_live_directory "$target")

  case "$safety_status" in
    DANGER_CURRENT)
      # Skip warning if user explicitly selected path via menu
      if [[ "$path_source" == "MENU" ]]; then
        echo "ℹ️  Note: Target is current directory (user-selected via menu)" >&2
        echo "" >&2
      else
        # Show full warning for ARGS or UNSET path sources
        echo "╔═══════════════════════════════════════════════════════╗" >&2
        echo "║  ⚠️  DANGER: Target is your CURRENT DIRECTORY        ║" >&2
        echo "╚═══════════════════════════════════════════════════════╝" >&2
        echo "" >&2
        echo "Merging into your current working directory is DANGEROUS:" >&2
        echo "  ⚠️  Can overwrite files you're actively using" >&2
        echo "  ⚠️  May break running processes" >&2
        echo "  ⚠️  Can corrupt your working environment" >&2
        echo "" >&2
        echo "💡 Recommendation: Use a different target directory" >&2
        echo "" >&2
        read -rp "Type 'I UNDERSTAND THE RISKS' to continue: " confirm >&2
        if [[ "$confirm" != "I UNDERSTAND THE RISKS" ]]; then
          echo "[info] Merge aborted. Wise choice!" >&2
          exit 0
        fi
        echo "[warning] Proceeding with current directory merge..." >&2
      fi
      ;;

    DANGER_PARENT)
      echo "╔═══════════════════════════════════════════════════════╗" >&2
      echo "║  ⚠️  DANGER: Target is a PARENT of current directory ║" >&2
      echo "╚═══════════════════════════════════════════════════════╝" >&2
      echo "" >&2
      echo "This merge will affect:" >&2
      echo "  • Your current directory: $(pwd)" >&2
      echo "  • Parent directory: $target" >&2
      echo "" >&2
      read -rp "Continue with this dangerous operation? [yes/NO] " confirm >&2
      confirm=${confirm,,}
      if [[ "$confirm" != "yes" ]]; then
        echo "[info] Merge aborted." >&2
        exit 0
      fi
      echo "[warning] Proceeding with parent directory merge..." >&2
      ;;

    WARNING_EXTERNAL)
      echo "╔═══════════════════════════════════════════════════════╗" >&2
      echo "║  ⚠️  WARNING: External directory (not sandbox-managed)║" >&2
      echo "╚═══════════════════════════════════════════════════════╝" >&2
      echo "" >&2
      echo "Target: $target" >&2
      echo "This directory was not created by sbmerge.sh" >&2
      echo "" >&2

      if [[ $is_go_phase -eq 0 ]]; then
        # Ready/Set phase: Advisory mode (quiet confirmation)
        echo "💡 Advisory: This external directory will be modified when you reach Go phase." >&2
        echo "" >&2
        echo "  • Ready/Set: Configuration phase - exploring paths" >&2
        echo "  • Go phase: Execution will modify existing files, add new files" >&2
        echo "" >&2
        read -rp "Continue with this path? [Y/n] " continue_choice >&2
        continue_choice=${continue_choice,,}
        if [[ "$continue_choice" == "n" || "$continue_choice" == "no" ]]; then
          echo "[info] Path selection cancelled." >&2
          exit 0
        fi
        echo "[info] Path accepted. You can review/backup before Go phase." >&2
      else
        # Go phase: Strict mode (requires explicit backup choice)
        echo "Merge will:" >&2
        echo "  • Modify existing files" >&2
        echo "  • Add new files" >&2
        echo "  • Potentially overwrite your work" >&2
        echo "" >&2
        read -rp "Create backup before merge? [Y/n] " backup_choice >&2
        backup_choice=${backup_choice,,}
        if [[ "$backup_choice" != "n" && "$backup_choice" != "no" ]]; then
          create_safety_backup "$target" "$session_name"
        fi
      fi
      ;;

    SAFE_MANAGED)
      echo "✅ Target is sandbox-managed directory (safe)" >&2
      ;;

    SAFE_NEW)
      echo "✅ Target will be created (safe)" >&2
      # Create as managed directory
      create_managed_directory "$target" "$session_name"
      ;;
  esac

  echo "" >&2
  return 0
}

safe_replace_directory() {
  local source_dir="$1"
  local target_dir="$2"
  local session_name="${3:-unknown}"

  echo "" >&2
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" >&2
  echo "  Safe Directory Replacement" >&2
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" >&2
  echo "" >&2

  if [[ ! -d "$source_dir" ]]; then
    echo "[error] Source directory does not exist: $source_dir" >&2
    return 1
  fi

  # Safety check on target
  safety_check_before_merge "$target_dir" "$session_name"

  echo "This will replace:" >&2
  echo "  Target: $target_dir" >&2
  echo "  With:   $source_dir" >&2
  echo "" >&2

  # Create backup if target exists
  if [[ -e "$target_dir" ]]; then
    echo "Creating backup before replacement..." >&2
    if ! create_safety_backup "$target_dir" "pre_replace_${session_name}"; then
      echo "[error] Failed to create backup. Aborting replacement." >&2
      return 1
    fi
  fi

  # Final confirmation - require typing target directory name
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" >&2
  echo "⚠️  FINAL CONFIRMATION REQUIRED" >&2
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" >&2
  echo "" >&2
  echo "To confirm, type the full target directory path:" >&2
  echo "$target_dir" >&2
  echo "" >&2
  read -rp "Confirm: " confirm >&2

  if [[ "$confirm" != "$target_dir" ]]; then
    echo "[info] Directory names don't match. Replacement aborted." >&2
    return 1
  fi

  # Perform replacement
  echo "" >&2
  echo "[info] Removing old target..." >&2
  if ! rm -rf "$target_dir"; then
    echo "[error] Failed to remove target directory" >&2
    return 1
  fi

  echo "[info] Moving new content into place..." >&2
  if ! mv "$source_dir" "$target_dir"; then
    echo "[error] Failed to move source to target" >&2
    return 1
  fi

  echo "" >&2
  echo "✅ Directory replacement completed successfully" >&2
  echo "" >&2

  return 0
}

# ============================================================================
# EXPORT FUNCTIONS
# ============================================================================

# Basic safety functions
export -f is_protected_path
export -f is_git_repository
export -f is_safe_to_modify
export -f validate_merge_target
export -f confirm_destructive_operation
export -f check_disk_space
export -f create_safety_checkpoint

# Live directory management functions
export -f detect_live_directory
export -f create_managed_directory
export -f create_safety_backup
export -f safety_check_before_merge
export -f safe_replace_directory
