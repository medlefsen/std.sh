#!/usr/bin/env bash
set -euo pipefail

# Source enhanced functionality libraries
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/smart_backup.sh"
source "$SCRIPT_DIR/enhanced_classification.sh"
source "$SCRIPT_DIR/live_directory_safety.sh"
source "$SCRIPT_DIR/identity_memory.sh"
source "$SCRIPT_DIR/multi_way_merge.sh"
source "$SCRIPT_DIR/sb_classification.sh"

# Source QDL engine for quantum leap detection
QDL_ENGINE="$SCRIPT_DIR/../CORE/qdl_engine.3src"
if [[ -f "$QDL_ENGINE" ]]; then
  source "$QDL_ENGINE"
  echo "[qdl] Quantum Detection Language engine loaded"
else
  echo "[warning] QDL engine not found: $QDL_ENGINE"
  echo "[warning] Quantum leap detection disabled"
fi

SESSION_DIR="${SESSION_DIR:-$PWD/.sbmerge_sessions}"
SESSION_NAME="${SESSION_NAME:-default}"
SESSION_FILE=""
ORIGINAL_SESSION_FILE=""
SESSION_MODIFIED=0
KEEP_REPO=0
RESUMED=0
PRUNE_MODE=0  # Phase 7: Pruning mode for session restart
INTERRUPTED=0  # CTRL+C interrupt flag for clean loop termination

# Session state tracking
SESSION_STATE="${SESSION_STATE:-active}"
SESSION_IDENTITY_USER="${SESSION_IDENTITY_USER:-$(whoami)}"
SESSION_IDENTITY_SERVER="${SESSION_IDENTITY_SERVER:-$(hostname)}"
SESSION_IDENTITY_SPECTRUM="${SESSION_IDENTITY_SPECTRUM:-}"

# Archive tracking
declare -a PRUNE_PATTERNS=()
declare -a PROCESSED_ARCHIVES=()
declare -a PENDING_ARCHIVES=()

# Phase 7: Check for --prune-mode and --resume flags
for arg in "$@"; do
  if [[ "$arg" == "--prune-mode" ]]; then
    PRUNE_MODE=1
    echo "[info] Running in PRUNE MODE (will apply prune patterns visually)"
  fi
  if [[ "$arg" == "--resume" ]]; then
    RESUMED=1
  fi
done

save_session() {
  local session_name="${1:-$SESSION_NAME}"

  # Create sessions directory if it doesn't exist
  mkdir -p "$SESSION_DIR"

  local session_file="$SESSION_DIR/session_${session_name}.conf"

  # Serialize arrays as bash arrays
  local patterns_serialized=""
  if [ ${#PRUNE_PATTERNS[@]} -gt 0 ]; then
    printf -v patterns_serialized '%q ' "${PRUNE_PATTERNS[@]}"
  fi

  local processed_archives_serialized=""
  if [ ${#PROCESSED_ARCHIVES[@]} -gt 0 ]; then
    printf -v processed_archives_serialized '%q ' "${PROCESSED_ARCHIVES[@]}"
  fi

  local pending_archives_serialized=""
  if [ ${#PENDING_ARCHIVES[@]} -gt 0 ]; then
    printf -v pending_archives_serialized '%q ' "${PENDING_ARCHIVES[@]}"
  fi

  local paths_to_add_serialized=""
  if [ ${#PATHS_TO_ADD[@]} -gt 0 ]; then
    printf -v paths_to_add_serialized '%q ' "${PATHS_TO_ADD[@]}"
  fi

  # Compute RSG state automatically based on session configuration
  local computed_state="R"  # Default to Ready

  # Check if we have minimum configuration for Set state
  if [[ -n "${GIT_REMOTE:-}" ]] && [[ -n "${GIT_CLONE_DIR:-}" ]] && [[ -d "${GIT_CLONE_DIR:-}" ]] && [[ -d "${GIT_CLONE_DIR}/.git" ]]; then
    # Has remote and cloned repository
    computed_state="S"  # Set state

    # Check if work has been done (Go state)
    if [[ ${#PROCESSED_ARCHIVES[@]} -gt 0 ]]; then
      computed_state="G"  # Go state: archives processed
    else
      # Check commit count
      local commit_count=$(git -C "$GIT_CLONE_DIR" rev-list --count HEAD 2>/dev/null || echo 0)
      if [[ $commit_count -gt 1 ]]; then
        computed_state="G"  # Go state: commits made
      fi
    fi
  fi

  # Use computed state
  SESSION_STATE="$computed_state"

  # Save with timestamp and metadata
  cat > "$session_file" <<EOF
# Sandbox Merge Session: $session_name
# Created: $(date '+%Y-%m-%d %H:%M:%S')
# Last Modified: $(date '+%Y-%m-%d %H:%M:%S')
# State: [$SESSION_STATE]
# Identity: ${SESSION_IDENTITY_USER}@${SESSION_IDENTITY_SERVER}${SESSION_IDENTITY_SPECTRUM:+ → $SESSION_IDENTITY_SPECTRUM}

SESSION_NAME='$session_name'
SESSION_STATE='$SESSION_STATE'
SESSION_IDENTITY_USER='$SESSION_IDENTITY_USER'
SESSION_IDENTITY_SERVER='$SESSION_IDENTITY_SERVER'
SESSION_IDENTITY_SPECTRUM='${SESSION_IDENTITY_SPECTRUM:-}'

# Clone configuration
CLONE_PATH_MODE='${CLONE_PATH_MODE:-tmp}'
CLONE_BASE_PATH='${CLONE_BASE_PATH:-}'
GIT_CLONE_DIR='$GIT_CLONE_DIR'
GIT_REMOTE='${GIT_REMOTE:-}'
AUTH_MODE='${AUTH_MODE:-}'
AUTH_REMOTE='${AUTH_REMOTE:-}'
AUTH_KEY_PATH='${AUTH_KEY_PATH:-}'

# PATH additions for "should have" files
PATHS_TO_ADD=($paths_to_add_serialized)

# Repository registry
REPO_ID='${REPO_ID:-}'

PROCESSED_ARCHIVES=($processed_archives_serialized)
PENDING_ARCHIVES=($pending_archives_serialized)
PRUNE_PATTERNS=($patterns_serialized)
EOF
  echo "[info] Session '$session_name' saved to $session_file"
  if [ ${#PRUNE_PATTERNS[@]} -gt 0 ]; then
    echo "[info] Saved ${#PRUNE_PATTERNS[@]} prune pattern(s)"
  fi
  KEEP_REPO=1
  SESSION_FILE="$session_file"
  SESSION_MODIFIED=0  # Reset modification flag after save

  # Remove backup if save was successful
  if [[ -n "${ORIGINAL_SESSION_FILE:-}" && -f "$ORIGINAL_SESSION_FILE" ]]; then
    rm -f "$ORIGINAL_SESSION_FILE"
    ORIGINAL_SESSION_FILE=""
  fi
}

load_session() {
  local session_file="${1:-$SESSION_FILE}"

  if [[ ! -f "$session_file" ]]; then
    echo "[error] Session file not found: $session_file"
    exit 1
  fi

  # Create backup of original session for potential reversion
  ORIGINAL_SESSION_FILE="${session_file}.backup"
  cp "$session_file" "$ORIGINAL_SESSION_FILE"

  # shellcheck disable=SC1090
  . "$session_file"

  # Backward compatibility: Set defaults for new fields if missing
  if [[ -z "${CLONE_PATH_MODE:-}" ]]; then
    CLONE_PATH_MODE="tmp"  # Old sessions used /tmp
    echo "[info] Legacy session detected, using CLONE_PATH_MODE=tmp"
  fi

  if [[ -z "${CLONE_BASE_PATH:-}" ]]; then
    CLONE_BASE_PATH="/tmp"
  fi

  if [[ -z "${REPO_ID:-}" ]]; then
    # Generate REPO_ID from existing data
    REPO_ID="${SESSION_NAME:-default}-$(basename "${GIT_CLONE_DIR}")"
  fi

  # Initialize AUTH_KEY_PATH if missing (new field)
  if [[ -z "${AUTH_KEY_PATH:-}" ]]; then
    AUTH_KEY_PATH=""
  fi

  # Initialize PATHS_TO_ADD if missing (new field)
  if [[ -z "${PATHS_TO_ADD[*]:-}" ]]; then
    declare -a PATHS_TO_ADD=()
  fi

  if [[ -z "${AUTH_STATE:-}" ]]; then
    AUTH_STATE="legacy"
  fi

  if [[ -z "${AUTH_MODE:-}" || -z "${AUTH_REMOTE:-}" || "$AUTH_STATE" == "legacy" ]]; then
    LEGACY_AUTH_SESSION=1
  else
    LEGACY_AUTH_SESSION=0
  fi

  if [[ "$FORCE_AUTH_REPAIR" -eq 1 ]]; then
    LEGACY_AUTH_SESSION=1
    AUTH_STATE="legacy"
    echo "[info] Forced auth repair enabled for this session"
  fi

  # Backward compatibility for SESSION_STATE (convert old values to RSG)
  if [[ -z "${SESSION_STATE:-}" ]] || [[ "$SESSION_STATE" == "active" ]] || [[ "$SESSION_STATE" == "initialized" ]]; then
    # Old or missing state - compute RSG state
    if [[ -n "${GIT_REMOTE:-}" ]] && [[ -n "${GIT_CLONE_DIR:-}" ]] && [[ -d "${GIT_CLONE_DIR:-}" ]] && [[ -d "${GIT_CLONE_DIR}/.git" ]]; then
      SESSION_STATE="S"  # Set state by default

      # Check if work done (Go state)
      if [[ ${#PROCESSED_ARCHIVES[@]} -gt 0 ]]; then
        SESSION_STATE="G"
      else
        local commit_count=$(git -C "$GIT_CLONE_DIR" rev-list --count HEAD 2>/dev/null || echo 0)
        if [[ $commit_count -gt 1 ]]; then
          SESSION_STATE="G"
        fi
      fi
    else
      SESSION_STATE="R"  # Ready state
    fi
    echo "[info] Computed RSG state: $SESSION_STATE"
  fi

  if [[ -z "${GIT_CLONE_DIR:-}" || ! -d "$GIT_CLONE_DIR" ]]; then
    echo "[error] Saved session clone directory invalid or missing:"
    echo "       GIT_CLONE_DIR='${GIT_CLONE_DIR:-<unset>}'"
    echo "[error] Remove $session_file and rerun."
    exit 1
  fi

  # If remote not recorded, infer from clone
  if [[ -z "${GIT_REMOTE:-}" ]]; then
    if GIT_REMOTE=$(git -C "$GIT_CLONE_DIR" remote get-url origin 2>/dev/null); then
      echo "[info] Using remote from existing clone: $GIT_REMOTE"
    else
      echo "[warn] Could not infer remote from existing clone."
    fi
  fi

  echo "=========================================="
  echo "[info] RESUMING SESSION: ${SESSION_NAME:-unknown}"
  echo "[info] Repository clone: $GIT_CLONE_DIR"
  echo "[info] Remote: ${GIT_REMOTE:-<unknown>}"

  # Show loaded prune patterns
  if [ ${#PRUNE_PATTERNS[@]} -gt 0 ]; then
    echo "[info] Loaded ${#PRUNE_PATTERNS[@]} saved prune pattern(s):"
    for pattern in "${PRUNE_PATTERNS[@]}"; do
      echo "       - $pattern"
    done
  else
    echo "[info] No saved prune patterns"
  fi
  echo "=========================================="

  KEEP_REPO=1
  RESUMED=1
  SESSION_FILE="$session_file"
  SESSION_MODIFIED=0  # Will be set to 1 when changes are made
}

list_sessions() {
  if [[ ! -d "$SESSION_DIR" ]]; then
    echo "[info] No sessions directory found"
    return 1
  fi

  local sessions=()
  while IFS= read -r -d '' session_file; do
    sessions+=("$session_file")
  done < <(find "$SESSION_DIR" -name "session_*.conf" -print0 2>/dev/null)

  if [ ${#sessions[@]} -eq 0 ]; then
    echo "[info] No saved sessions found"
    return 1
  fi

  echo "=========================================="
  echo "SAVED SESSIONS"
  echo "=========================================="

  local idx=1
  for session_file in "${sessions[@]}"; do
    local name=$(basename "$session_file" .conf | sed 's/^session_//')
    local created=$(grep "^# Created:" "$session_file" | cut -d: -f2- | xargs || echo "unknown")

    # Load session to get details
    local clone_dir remote
    clone_dir=$(grep "^GIT_CLONE_DIR=" "$session_file" | cut -d= -f2- | tr -d "'\"" || echo "unknown")
    remote=$(grep "^GIT_REMOTE=" "$session_file" | cut -d= -f2- | tr -d "'\"" || echo "unknown")

    local status="✓"
    [[ ! -d "$clone_dir" ]] && status="✗ (clone missing)"

    printf "[%d] %s\n" "$idx" "$name"
    printf "    Created: %s\n" "$created"
    printf "    Remote:  %s\n" "$remote"
    printf "    Clone:   %s %s\n" "$clone_dir" "$status"
    echo

    idx=$((idx + 1))
  done

  return 0
}

# ============================================================================
# SMART SESSION SELECTION HELPERS
# ============================================================================

# Get the most recently used session with RSG priority
# Priority: Set (S) > Ready (R) > Go (G), skip "default" unless it's the only one
get_last_used_session() {
  local session_dir="$1"

  if [[ ! -d "$session_dir" ]]; then
    return 1
  fi

  # Find all session files with timestamps
  local all_sessions=$(find "$session_dir" -name "session_*.conf" -type f \
                       -printf '%T@ %p\n' 2>/dev/null | \
                       sort -rn)

  if [[ -z "$all_sessions" ]]; then
    return 1
  fi

  # Arrays to hold sessions by RSG state
  declare -a set_sessions=()
  declare -a ready_sessions=()
  declare -a go_sessions=()
  declare -a default_session=()

  # Categorize sessions by RSG state
  while IFS= read -r line; do
    local timestamp=$(echo "$line" | awk '{print $1}')
    local filepath=$(echo "$line" | awk '{print $2}')
    local session_name=$(basename "$filepath" .conf | sed 's/^session_//')
    local rsg_state=$(determine_rsg_state "$session_name")

    # Skip "default" for now (handle separately)
    if [[ "$session_name" == "default" ]]; then
      default_session=("$timestamp $session_name $rsg_state")
      continue
    fi

    # Categorize by state
    case "$rsg_state" in
      S)
        set_sessions+=("$timestamp $session_name")
        ;;
      R)
        ready_sessions+=("$timestamp $session_name")
        ;;
      G)
        go_sessions+=("$timestamp $session_name")
        ;;
    esac
  done <<< "$all_sessions"

  # Priority 1: Most recent Set session (excluding default)
  if [[ ${#set_sessions[@]} -gt 0 ]]; then
    echo "${set_sessions[0]}" | awk '{print $2}'
    return 0
  fi

  # Priority 2: Most recent Ready session (excluding default)
  if [[ ${#ready_sessions[@]} -gt 0 ]]; then
    echo "${ready_sessions[0]}" | awk '{print $2}'
    return 0
  fi

  # Priority 3: Most recent Go session (excluding default)
  if [[ ${#go_sessions[@]} -gt 0 ]]; then
    echo "${go_sessions[0]}" | awk '{print $2}'
    return 0
  fi

  # Priority 4: Default session (if it's the only one)
  if [[ ${#default_session[@]} -gt 0 ]]; then
    echo "${default_session[0]}" | awk '{print $2}'
    return 0
  fi

  return 1
}

# Get time ago in human readable format
get_time_ago() {
  local file="$1"
  local now=$(date +%s)
  local modified=$(stat -c %Y "$file" 2>/dev/null || stat -f %m "$file" 2>/dev/null || echo 0)
  local diff=$((now - modified))

  if [[ $diff -lt 60 ]]; then
    echo "$diff seconds ago"
  elif [[ $diff -lt 3600 ]]; then
    echo "$((diff / 60)) minutes ago"
  elif [[ $diff -lt 86400 ]]; then
    echo "$((diff / 3600)) hours ago"
  else
    echo "$((diff / 86400)) days ago"
  fi
}

# Get session information for display
get_session_info() {
  local session_name="$1"
  local session_file="$SESSION_DIR/session_${session_name}.conf"

  if [[ ! -f "$session_file" ]]; then
    return 1
  fi

  # Get last modified time
  local time_ago=$(get_time_ago "$session_file")

  # Get clone directory
  local clone_dir=$(grep "^GIT_CLONE_DIR=" "$session_file" | cut -d= -f2- | tr -d "'\"" || echo "unknown")

  # Get remote URL
  local remote=$(grep "^GIT_REMOTE=" "$session_file" | cut -d= -f2- | tr -d "'\"" || echo "unknown")

  # Check if clone exists
  local status="✗ missing"
  if [[ -d "$clone_dir" ]]; then
    status="✓ exists"
  fi

  # Get RSG state
  local rsg_state=$(determine_rsg_state "$session_name")

  echo "${session_name}|${time_ago}|${clone_dir}|${remote}|${status}|${rsg_state}"
}

# Determine RSG (Ready-Set-Go) state for a session
# Returns: R (Ready), S (Set), or G (Go)
determine_rsg_state() {
  local session_name="$1"
  local session_file="$SESSION_DIR/session_${session_name}.conf"

  if [[ ! -f "$session_file" ]]; then
    echo "R"  # Default to Ready if file missing
    return 0
  fi

  # Source the session file to get variables
  local GIT_REMOTE GIT_CLONE_DIR AUTH_MODE PROCESSED_ARCHIVES
  source "$session_file" 2>/dev/null || {
    echo "R"
    return 0
  }

  # Ready (R): Basic setup only
  # - Session exists but missing critical configuration
  if [[ -z "${GIT_REMOTE:-}" ]] || [[ -z "${GIT_CLONE_DIR:-}" ]] || [[ ! -d "${GIT_CLONE_DIR:-}" ]]; then
    echo "R"
    return 0
  fi

  # Check if clone directory has .git (clone completed)
  if [[ ! -d "$GIT_CLONE_DIR/.git" ]]; then
    echo "R"
    return 0
  fi

  # Set (S): Fully configured and cloned
  # - Has remote, clone dir, auth configured
  # - Repository cloned (.git exists)
  # - But no significant work done yet

  # Check if any archives processed
  if [[ -n "${PROCESSED_ARCHIVES[*]:-}" && ${#PROCESSED_ARCHIVES[@]} -gt 0 ]]; then
    echo "G"  # Go: Work has been done (archives processed)
    return 0
  fi

  # Check if commits exist beyond initial clone
  local commit_count=0
  if [[ -d "$GIT_CLONE_DIR/.git" ]]; then
    commit_count=$(git -C "$GIT_CLONE_DIR" rev-list --count HEAD 2>/dev/null || echo 0)
  fi

  # Go (G): Active work done
  # - Has commits beyond initial clone (more than 1 commit suggests work done)
  # - Or has processed archives
  if [[ $commit_count -gt 1 ]]; then
    echo "G"  # Go: Commits made
    return 0
  fi

  # Default to Set if all checks pass but no work done yet
  echo "S"
  return 0
}

# Smart session selection with three choices
smart_session_selection() {
  # Get last used session
  local last_session=$(get_last_used_session "$SESSION_DIR" 2>/dev/null)
  local default_exists=0

  if [[ -f "$SESSION_DIR/session_default.conf" ]]; then
    default_exists=1
  fi

  # Count total sessions
  local total_sessions=$(find "$SESSION_DIR" -name "session_*.conf" 2>/dev/null | wc -l)

  if [[ $total_sessions -eq 0 ]]; then
    echo "[info] No existing sessions found. Starting new session 'default'"
    SESSION_NAME="default"
    return 0
  fi

  echo
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "  Session Selection"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo
  echo "Found existing sessions:"
  echo

  local options=()
  local option_num=1

  # Option 1: Last used (if exists and not default)
  if [[ -n "$last_session" ]] && [[ "$last_session" != "default" ]]; then
    local info=$(get_session_info "$last_session")
    IFS='|' read -r name time_ago clone remote status rsg_state <<< "$info"

    echo "  ${option_num}) ${name} [${rsg_state}] (last used: ${time_ago}) ⭐ MOST RECENT"
    echo "     Clone: ${clone}"
    echo "     Remote: ${remote}"
    echo

    options+=("$last_session")
    ((option_num++))
  fi

  # Option 2: Default (if exists and different from last)
  if [[ $default_exists -eq 1 ]] && [[ "$last_session" != "default" ]]; then
    local info=$(get_session_info "default")
    IFS='|' read -r name time_ago clone remote status rsg_state <<< "$info"

    echo "  ${option_num}) ${name} [${rsg_state}] (last used: ${time_ago})"
    echo "     Clone: ${clone}"
    echo "     Remote: ${remote}"
    echo

    options+=("default")
    ((option_num++))
  fi

  # If last_session == default, show it with MOST RECENT marker
  if [[ "$last_session" == "default" ]]; then
    local info=$(get_session_info "default")
    IFS='|' read -r name time_ago clone remote status rsg_state <<< "$info"

    echo "  ${option_num}) ${name} [${rsg_state}] (last used: ${time_ago}) ⭐ MOST RECENT"
    echo "     Clone: ${clone}"
    echo "     Remote: ${remote}"
    echo

    options+=("default")
    ((option_num++))
  fi

  # Option: List all sessions (if more than 2 exist)
  if [[ $total_sessions -gt 2 ]]; then
    echo "  ${option_num}) List all sessions (${total_sessions} total)"
    echo
    options+=("LIST_ALL")
    ((option_num++))
  fi

  # Option: None (create new)
  echo "  ${option_num}) None - Start new session"
  echo
  options+=("NONE")

  # Prompt
  read -rp "Which session to use? [1-${option_num}, default 1]: " choice
  choice=${choice:-1}

  # Validate choice
  if ! [[ "$choice" =~ ^[0-9]+$ ]] || [[ $choice -lt 1 ]] || [[ $choice -gt $option_num ]]; then
    echo "[warn] Invalid choice, using option 1"
    choice=1
  fi

  # Process choice
  local selected="${options[$((choice - 1))]}"

  case "$selected" in
    LIST_ALL)
      # Show full session manager
      if session_manager; then
        # Session selected successfully
        return 0
      else
        # User selected option 7 (Exit) - return to session selection
        echo "[info] Returning to session selection"
        smart_session_selection
        return $?
      fi
      ;;
    NONE)
      # Check if default session exists and has data
      if [[ -f "$SESSION_DIR/session_default.conf" ]]; then
        local default_clone=$(grep "^GIT_CLONE_DIR=" "$SESSION_DIR/session_default.conf" | cut -d= -f2- | tr -d "'\"")

        if [[ -n "$default_clone" ]] && [[ -d "$default_clone" ]]; then
          echo
          echo "[warn] A 'default' session already exists with data:"
          echo "[warn] Clone: $default_clone"
          echo
          echo "What would you like to do?"
          echo "  1) Save current 'default' as a named session (preserve data)"
          echo "  2) Overwrite 'default' session (discard old data)"
          echo "  3) Cancel (go back to session selection)"
          echo
          read -rp "Choice [1-3, default 1]: " save_choice
          save_choice=${save_choice:-1}

          case "$save_choice" in
            1)
              # Save with a name
              read -rp "Enter name for current 'default' session: " new_name
              new_name=${new_name:-default_$(date +%Y%m%d_%H%M%S)}

              # Rename session file
              mv "$SESSION_DIR/session_default.conf" "$SESSION_DIR/session_${new_name}.conf"

              # Update SESSION_NAME inside the file
              sed -i "s/SESSION_NAME='default'/SESSION_NAME='$new_name'/" "$SESSION_DIR/session_${new_name}.conf"

              echo "[info] Saved as session '$new_name'"
              echo "[info] Starting fresh 'default' session"
              SESSION_NAME="default"
              return 0
              ;;
            2)
              # Overwrite - just proceed
              echo "[info] Overwriting 'default' session"
              SESSION_NAME="default"
              return 0
              ;;
            3)
              # Cancel - go back to selection
              echo "[info] Cancelled - returning to session selection"
              smart_session_selection
              return $?
              ;;
            *)
              echo "[warn] Invalid choice, defaulting to option 1 (save)"
              read -rp "Enter name for current 'default' session: " new_name
              new_name=${new_name:-default_$(date +%Y%m%d_%H%M%S)}
              mv "$SESSION_DIR/session_default.conf" "$SESSION_DIR/session_${new_name}.conf"
              sed -i "s/SESSION_NAME='default'/SESSION_NAME='$new_name'/" "$SESSION_DIR/session_${new_name}.conf"
              echo "[info] Saved as session '$new_name'"
              SESSION_NAME="default"
              return 0
              ;;
          esac
        else
          # Default exists but no clone data - safe to overwrite
          echo "[info] Starting new session 'default'"
          SESSION_NAME="default"
          return 0
        fi
      else
        # No default session exists - safe to create
        echo "[info] Starting new session 'default'"
        SESSION_NAME="default"
        return 0
      fi
      ;;
    *)
      # Load selected session
      SESSION_NAME="$selected"
      SESSION_FILE="$SESSION_DIR/session_${SESSION_NAME}.conf"
      echo "[info] Loading session: $SESSION_NAME"
      load_session "$SESSION_FILE"
      return 0
      ;;
  esac
}

# ============================================================================
# REPOSITORY REGISTRY SYSTEM
# ============================================================================
# Manages multiple repositories across sessions with persistent tracking

REGISTRY_DIR="${REGISTRY_DIR:-$PWD/.sbmerge_registry}"
REGISTRY_FILE="$REGISTRY_DIR/repos.registry"

registry_init() {
  mkdir -p "$REGISTRY_DIR"
  if [[ ! -f "$REGISTRY_FILE" ]]; then
    cat > "$REGISTRY_FILE" <<'EOF'
# Sandbox Merge Repository Registry
# Format: repo_id|remote_url|clone_base_path|session_name|created|last_accessed
EOF
  fi
}

registry_add_repo() {
  local repo_id="$1"
  local remote_url="$2"
  local clone_base_path="$3"
  local session_name="$4"
  local timestamp=$(date '+%Y-%m-%dT%H:%M:%S')

  # Check if repo already exists
  if registry_get_repo "$repo_id" >/dev/null 2>&1; then
    echo "[registry] Repository '$repo_id' already exists, updating..."
    registry_update_repo "$repo_id" "$clone_base_path" "$session_name"
    return 0
  fi

  echo "$repo_id|$remote_url|$clone_base_path|$session_name|$timestamp|$timestamp" >> "$REGISTRY_FILE"
  echo "[registry] Added repository: $repo_id"
}

registry_get_repo() {
  local search_key="$1"  # Can be repo_id or remote_url

  if [[ ! -f "$REGISTRY_FILE" ]]; then
    return 1
  fi

  # Search by repo_id (column 1) or remote_url (column 2)
  grep -E "^${search_key}\||[|]${search_key}[|]" "$REGISTRY_FILE" 2>/dev/null || return 1
}

registry_update_repo() {
  local repo_id="$1"
  local clone_base_path="$2"
  local session_name="$3"

  if [[ ! -f "$REGISTRY_FILE" ]]; then
    return 1
  fi

  # Update clone_base_path (column 3), session_name (column 4), and last_accessed (column 6)
  local timestamp=$(date '+%Y-%m-%dT%H:%M:%S')
  awk -F'|' -v id="$repo_id" -v path="$clone_base_path" -v sess="$session_name" -v ts="$timestamp" \
    'BEGIN{OFS="|"} $1==id {$3=path; $4=sess; $6=ts} 1' "$REGISTRY_FILE" > "$REGISTRY_FILE.tmp"
  mv "$REGISTRY_FILE.tmp" "$REGISTRY_FILE"
}

registry_update_access() {
  local repo_id="$1"
  local timestamp=$(date '+%Y-%m-%dT%H:%M:%S')

  if [[ ! -f "$REGISTRY_FILE" ]]; then
    return 1
  fi

  # Update last_accessed (column 6)
  awk -F'|' -v id="$repo_id" -v ts="$timestamp" \
    'BEGIN{OFS="|"} $1==id {$6=ts} 1' "$REGISTRY_FILE" > "$REGISTRY_FILE.tmp"
  mv "$REGISTRY_FILE.tmp" "$REGISTRY_FILE"
}

registry_list_repos() {
  if [[ ! -f "$REGISTRY_FILE" ]]; then
    echo "[info] No repository registry found"
    return 1
  fi

  echo "=========================================="
  echo "REGISTERED REPOSITORIES"
  echo "=========================================="

  local idx=1
  while IFS='|' read -r repo_id remote_url clone_path session created accessed; do
    # Skip comments and empty lines
    [[ "$repo_id" =~ ^# ]] && continue
    [[ -z "$repo_id" ]] && continue

    local status="✓"
    [[ ! -d "$clone_path" ]] && status="✗ (missing)"

    printf "[%d] %s\n" "$idx" "$repo_id"
    printf "    Remote:  %s\n" "$remote_url"
    printf "    Path:    %s %s\n" "$clone_path" "$status"
    printf "    Session: %s\n" "$session"
    printf "    Created: %s | Last: %s\n" "$created" "$accessed"
    echo

    idx=$((idx + 1))
  done < "$REGISTRY_FILE"

  return 0
}

registry_remove_repo() {
  local repo_id="$1"

  if [[ ! -f "$REGISTRY_FILE" ]]; then
    echo "[error] Registry file not found"
    return 1
  fi

  # Remove entry
  grep -v "^${repo_id}|" "$REGISTRY_FILE" > "$REGISTRY_FILE.tmp" 2>/dev/null
  mv "$REGISTRY_FILE.tmp" "$REGISTRY_FILE"
  echo "[registry] Removed repository: $repo_id"
}

# ============================================================================
# END REPOSITORY REGISTRY SYSTEM
# ============================================================================

# ============================================================================
# REPAIR FUNCTIONS: Fix nesting and duplication issues
# ============================================================================

# Fix recursive sandbox nesting (sandbox/session-*/repo-*/sandbox/...)
# Args:
#   $1 - Base directory to scan (default: $CLONE_BASE_PATH or current dir)
fix_nested_sandboxes() {
  local base_dir="${1:-${CLONE_BASE_PATH:-.}}"

  echo "═══════════════════════════════════════════════════════════"
  echo "  FIX NESTING: Scanning for recursive sandbox directories"
  echo "═══════════════════════════════════════════════════════════"
  echo "[fix-nesting] Base directory: $base_dir"
  echo ""

  local found_count=0
  local fixed_count=0

  # Find nested patterns: sandbox/session-*/repo-*/sandbox/session-*/repo-*
  while IFS= read -r nested_sandbox; do
    [[ -z "$nested_sandbox" ]] && continue

    ((found_count++))

    local outer_repo=$(dirname "$nested_sandbox")
    local inner_base="$nested_sandbox"

    echo "[fix-nesting] Found nested structure #$found_count:"
    echo "  Outer repo: $outer_repo"
    echo "  Inner sandbox: $inner_base"

    # Move inner repos to proper location
    local moved=0
    for inner_session in "$inner_base"/session-*; do
      [[ ! -d "$inner_session" ]] && continue

      for inner_repo in "$inner_session"/repo-*; do
        [[ ! -d "$inner_repo" ]] && continue

        local session_name=$(basename "$inner_session")
        local repo_name=$(basename "$inner_repo")
        local target="$base_dir/sandbox/$session_name/$repo_name"

        echo "  → Moving: $(basename $inner_session)/$(basename $inner_repo)"
        echo "     From: $inner_repo"
        echo "     To:   $target"

        # Create target directory
        mkdir -p "$(dirname "$target")"

        # Move the repository
        if mv "$inner_repo" "$target" 2>/dev/null; then
          echo "     ✓ Moved successfully"
          ((moved++))
        else
          echo "     ✗ Failed to move (may need manual intervention)"
        fi
      done
    done

    # Remove empty nested sandbox structure
    if [[ $moved -gt 0 ]]; then
      echo "  → Cleaning up empty nested structure"
      rm -rf "$inner_base" 2>/dev/null && echo "     ✓ Cleaned up" || echo "     ⚠ Could not remove (may have remaining files)"
      ((fixed_count++))
    fi

    echo ""
  done < <(find "$base_dir" -type d -path "*/sandbox/session-*/repo-*/sandbox" 2>/dev/null)

  echo "═══════════════════════════════════════════════════════════"
  echo "  FIX NESTING: Summary"
  echo "═══════════════════════════════════════════════════════════"
  echo "  Found:  $found_count nested structures"
  echo "  Fixed:  $fixed_count structures"
  echo "═══════════════════════════════════════════════════════════"
  echo ""
}

# Fix duplicate directory nesting (e.g., SPOKES/SPOKES/file.md)
# Args:
#   $1 - Target directory to scan (default: $RDPATH or current dir)
fix_duplicate_directories() {
  local target_dir="${1:-${RDPATH:-.}}"

  echo "═══════════════════════════════════════════════════════════"
  echo "  FIX EXISTING: Scanning for duplicate directory nesting"
  echo "═══════════════════════════════════════════════════════════"
  echo "[fix-existing] Target directory: $target_dir"
  echo ""
  echo "[info] Strategy: SPOKES/SPOKES/ is CLEAN, moving contents UP to SPOKES/"
  echo ""

  local found_count=0
  local fixed_count=0
  declare -A processed_dirs

  # Find directories that have themselves as a child
  while IFS= read -r dir; do
    [[ -z "$dir" ]] && continue

    local dir_name=$(basename "$dir")
    local child_dup="$dir/$dir_name"

    # Skip if already processed or if duplicate doesn't exist
    [[ -n "${processed_dirs[$dir]}" ]] && continue
    [[ ! -d "$child_dup" ]] && continue
    [[ "$dir" == "$child_dup" ]] && continue

    ((found_count++))

    echo "[fix-existing] Found duplicate #$found_count: $dir_name"
    echo "  Parent (polluted): $dir/"
    echo "  Child (clean):     $child_dup/"

    # Count files in each
    local parent_count=$(find "$dir" -maxdepth 1 -type f 2>/dev/null | wc -l)
    local child_count=$(find "$child_dup" -type f 2>/dev/null | wc -l)

    echo "  Files in parent: $parent_count"
    echo "  Files in child:  $child_count"

    if [[ $child_count -gt 0 ]]; then
      echo "  → Moving clean contents UP to parent"

      # Move all contents from child to parent (overwriting polluted files)
      local moved=0
      while IFS= read -r child_file; do
        local rel_path="${child_file#$child_dup/}"
        local target_file="$dir/$rel_path"

        # Create parent directory if needed
        mkdir -p "$(dirname "$target_file")"

        # Move/overwrite
        if mv -f "$child_file" "$target_file" 2>/dev/null; then
          ((moved++))
        fi
      done < <(find "$child_dup" -type f 2>/dev/null)

      # Move hidden files too
      if compgen -G "$child_dup/.*" > /dev/null 2>&1; then
        mv -f "$child_dup"/.[!.]* "$dir/" 2>/dev/null
      fi

      echo "  ✓ Moved $moved files"

      # Remove now-empty duplicate directory
      if rmdir "$child_dup" 2>/dev/null; then
        echo "  ✓ Removed empty duplicate: $child_dup/"
        ((fixed_count++))
      else
        # Try recursive removal if rmdir failed
        if rm -rf "$child_dup" 2>/dev/null; then
          echo "  ✓ Removed duplicate (had subdirectories): $child_dup/"
          ((fixed_count++))
        else
          echo "  ⚠ Could not remove: $child_dup/ (may need manual check)"
        fi
      fi
    else
      echo "  ⚠ Child directory empty, skipping"
    fi

    processed_dirs["$dir"]=1
    echo ""
  done < <(find "$target_dir" -type d 2>/dev/null | sort)

  echo "═══════════════════════════════════════════════════════════"
  echo "  FIX EXISTING: Summary"
  echo "═══════════════════════════════════════════════════════════"
  echo "  Found:  $found_count duplicate nestings"
  echo "  Fixed:  $fixed_count directories"
  echo "═══════════════════════════════════════════════════════════"
  echo ""
}

# ============================================================================
# END REPAIR FUNCTIONS
# ============================================================================

# ============================================================================
# SYMLAT CHAIN INTEGRATION (External ↔ Internal Path Resolution)
# ============================================================================
# Creates and manages .symlat_chain.tsv manifests for sandbox↔RDPATH mapping
# Integrates with THEIVU forest cutting system and symlation_v2.3src

SYMLAT_CHAIN_FILE=".symlat_chain.tsv"

# Create or update symlat chain mapping
# Args: external_path internal_path identity [status]
create_symlat_chain_mapping() {
  local external_path="$1"
  local internal_path="$2"
  local identity="${3:-unknown}"
  local status="${4:-active}"

  # Determine manifest locations
  local external_manifest="$external_path/$SYMLAT_CHAIN_FILE"
  local internal_manifest="$internal_path/$SYMLAT_CHAIN_FILE"

  # Create timestamp
  local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  # Create TSV entry (tab-separated)
  local entry="${external_path}\t${internal_path}\t${timestamp}\t${identity}\t${status}"

  # Initialize manifests if they don't exist
  if [[ ! -f "$external_manifest" ]]; then
    echo -e "external_path\tinternal_path\ttimestamp\tidentity\tstatus" > "$external_manifest"
    echo "[symlat] Created symlat chain manifest: $external_manifest" >&2
  fi

  if [[ ! -f "$internal_manifest" ]]; then
    echo -e "external_path\tinternal_path\ttimestamp\tidentity\tstatus" > "$internal_manifest"
    echo "[symlat] Created symlat chain manifest: $internal_manifest" >&2
  fi

  # Check if mapping already exists (update vs create)
  local existing_external=$(grep -F "$external_path	" "$external_manifest" 2>/dev/null || true)
  local existing_internal=$(grep -F "	$internal_path	" "$internal_manifest" 2>/dev/null || true)

  if [[ -n "$existing_external" ]] || [[ -n "$existing_internal" ]]; then
    # Update existing mapping (remove old, add new)
    [[ -n "$existing_external" ]] && sed -i "\|^${external_path}\t|d" "$external_manifest" 2>/dev/null || true
    [[ -n "$existing_internal" ]] && sed -i "\|\t${internal_path}\t|d" "$internal_manifest" 2>/dev/null || true
    echo "[symlat] Updated existing mapping" >&2
  fi

  # Append new mapping to both manifests
  echo -e "$entry" >> "$external_manifest"
  echo -e "$entry" >> "$internal_manifest"

  echo "[symlat] ✓ Symlat chain mapping created:" >&2
  echo "[symlat]   External: $external_path" >&2
  echo "[symlat]   Internal: $internal_path" >&2
  echo "[symlat]   Identity: $identity" >&2
}

# Resolve external path to internal path via symlat chain
# Args: external_path [search_base]
# Returns: internal_path if found, empty if not
resolve_symlat_chain_external_to_internal() {
  local external_path="$1"
  local search_base="${2:-.}"

  # Look for symlat chain manifest in search base
  local manifest="$search_base/$SYMLAT_CHAIN_FILE"

  if [[ ! -f "$manifest" ]]; then
    # Try parent directories (up to 3 levels)
    for level in 1 2 3; do
      local parent_manifest="$search_base/$(printf '../%.0s' $(seq 1 $level))$SYMLAT_CHAIN_FILE"
      if [[ -f "$parent_manifest" ]]; then
        manifest="$parent_manifest"
        break
      fi
    done
  fi

  if [[ ! -f "$manifest" ]]; then
    echo "" # Not found
    return 1
  fi

  # Extract internal_path from manifest (field 2)
  local internal_path=$(awk -F'\t' -v ext="$external_path" '$1 == ext && $5 == "active" {print $2; exit}' "$manifest" 2>/dev/null)

  echo "$internal_path"
  [[ -n "$internal_path" ]]
}

# Resolve internal path to external path via symlat chain
# Args: internal_path [search_base]
# Returns: external_path if found, empty if not
resolve_symlat_chain_internal_to_external() {
  local internal_path="$1"
  local search_base="${2:-.}"

  # Look for symlat chain manifest in search base
  local manifest="$search_base/$SYMLAT_CHAIN_FILE"

  if [[ ! -f "$manifest" ]]; then
    # Try parent directories (up to 3 levels)
    for level in 1 2 3; do
      local parent_manifest="$search_base/$(printf '../%.0s' $(seq 1 $level))$SYMLAT_CHAIN_FILE"
      if [[ -f "$parent_manifest" ]]; then
        manifest="$parent_manifest"
        break
      fi
    done
  fi

  if [[ ! -f "$manifest" ]]; then
    echo "" # Not found
    return 1
  fi

  # Extract external_path from manifest (field 1)
  local external_path=$(awk -F'\t' -v int="$internal_path" '$2 == int && $5 == "active" {print $1; exit}' "$manifest" 2>/dev/null)

  echo "$external_path"
  [[ -n "$external_path" ]]
}

# List all active symlat chain mappings
# Args: [manifest_path]
list_symlat_chain_mappings() {
  local manifest="${1:-./$SYMLAT_CHAIN_FILE}"

  if [[ ! -f "$manifest" ]]; then
    echo "[symlat] No symlat chain manifest found: $manifest" >&2
    return 1
  fi

  echo "[symlat] Active symlat chain mappings from: $manifest" >&2
  echo "═══════════════════════════════════════════════════════════" >&2

  # Skip header, filter active mappings
  awk -F'\t' 'NR > 1 && $5 == "active" {
    printf "  External: %s\n", $1
    printf "  Internal: %s\n", $2
    printf "  Identity: %s | Timestamp: %s\n", $4, $3
    printf "  ───────────────────────────────────────────────────────\n"
  }' "$manifest" >&2
}

# Deactivate symlat chain mapping (mark as inactive instead of deleting)
# Args: external_path [manifest_path]
deactivate_symlat_chain_mapping() {
  local external_path="$1"
  local manifest="${2:-./$SYMLAT_CHAIN_FILE}"

  if [[ ! -f "$manifest" ]]; then
    echo "[symlat] No symlat chain manifest found: $manifest" >&2
    return 1
  fi

  # Update status to 'inactive' for matching external_path
  awk -F'\t' -v OFS='\t' -v ext="$external_path" '
    NR == 1 {print; next}
    $1 == ext {$5 = "inactive"}
    {print}
  ' "$manifest" > "${manifest}.tmp" && mv "${manifest}.tmp" "$manifest"

  echo "[symlat] ✓ Deactivated mapping for: $external_path" >&2
}

# ============================================================================
# END SYMLAT CHAIN INTEGRATION
# ============================================================================

# ============================================================================
# PATH SELECTION & RDPATH INTEGRATION
# ============================================================================
# Detects 3src environment and provides three-mode path selection

# Clone path configuration
CLONE_PATH_MODE="${CLONE_PATH_MODE:-auto}"  # auto|custom|tmp
CLONE_BASE_PATH=""  # Set by path selection
PATH_SOURCE="UNSET"  # Track path origin: ARGS|MENU|UNSET
REPO_ID=""  # Repository identifier for registry

# Detect 3src environment and RDPATH
detect_3src_environment() {
  # Check if we're in a 3src execution context
  if [[ -n "${RUN:-}" ]] && [[ "$RUN" == "3src" ]]; then
    echo "/var/www/3src/src/vendor/4liod"
    return 0
  fi

  # Check if RDPATH is already set (from environment or 3src~)
  if [[ -n "${RDPATH:-}" ]]; then
    # RDPATH might be an array, get first element
    if [[ "${RDPATH}" =~ ^[[:space:]]*\( ]]; then
      # It's an array declaration, extract first element
      echo "${RDPATH}" | sed 's/^[[:space:]]*(//' | sed 's/[[:space:]]*)//' | awk '{print $1}' | tr -d '"'
    else
      echo "${RDPATH}"
    fi
    return 0
  fi

  # Try to source 3src~ to get RDPATH by a stub integration hardcoded that should remain authoritative of Crownstrand and properly set in the array
  # Discussion should be open about best practice with vendor directoryand evaluate the possibility using crownstrand subdivised in nXmot (since reserved for condricepted NxMOT) 
  local potential_3src_files=(
    "/var/www/3src/src/vendor/4liod/3src~"
    "/usr/src/3src/3src~"
    "$HOME/4liod/3src~"
  )

  for src_file in "${potential_3src_files[@]}"; do
    if [[ -f "$src_file" ]]; then
      # Source in subshell with timeout to avoid hanging
      local rdpath_value=$(timeout 2s bash -c "source '$src_file' 2>/dev/null && echo \${RDPATH[0]:-\$RDPATH}" 2>/dev/null || echo "")
      if [[ -n "$rdpath_value" ]] && [[ -d "$rdpath_value" ]]; then
        echo "$rdpath_value"
        return 0
      fi
    fi
  done

  # Fallback detection - search for 4liod directory - normally do.3src do this job
  for path in "/var/www/3src/src/vendor/4liod" "/usr/src/3src" "$HOME/4liod"; do
    if [[ -d "$path" ]]; then
      echo "$path"
      return 0
    fi
  done

  # Last resort - current directory
  echo "$(pwd)"
  return 1
}

# Verify RDPATH accessibility via multiple patterns
# Tests common relative path variations to detect actual location
verify_rdpath_multilevel() {
  local base_rdpath="$1"

  # Array of patterns to test - QDL Ready hardcoded <-Set->Go
  local patterns=(
    "$base_rdpath"                    # Direct path
    "../../$base_rdpath"              # Up two levels
    "../../../$base_rdpath"           # Up three levels
    "~/../../$base_rdpath"            # Home + up two
    "/var/www/3src/src/vendor/4liod"  # Known 3src path
    "/home/3src/4liod"                # Alternative 3src path
    "$HOME/4liod"                     # User home + 4liod
  )

  echo "[path-verify] Testing RDPATH accessibility patterns..." >&2

  local found_patterns=()
  for pattern in "${patterns[@]}"; do
    # Expand tilde and resolve path
    local expanded="${pattern/#\~/$HOME}"
    local resolved=$(realpath "$expanded" 2>/dev/null || readlink -f "$expanded" 2>/dev/null || echo "")

    if [[ -n "$resolved" && -d "$resolved" ]]; then
      echo "[path-verify] ✓ Accessible via: $pattern → $resolved" >&2
      found_patterns+=("$pattern → $resolved")
    fi
  done

  if [[ ${#found_patterns[@]} -gt 1 ]]; then
    echo "[path-verify] ⚠️  Multiple path patterns detected (${#found_patterns[@]} variants)" >&2
    echo "[path-verify] This may indicate working directory is inside RDPATH structure" >&2
  elif [[ ${#found_patterns[@]} -eq 1 ]]; then
    echo "[path-verify] ✓ Single path pattern confirmed" >&2
  else
    echo "[path-verify] ⚠️  No accessible patterns found for: $base_rdpath" >&2
  fi

  # Return number of patterns found
  return ${#found_patterns[@]}
}

# Prompt for path selection
select_clone_path() {
  # Display header immediately to stderr (unbuffered)
  {
    echo
    echo "=========================================="
    echo "SANDBOX CLONE PATH CONFIGURATION"
    echo "=========================================="
    echo
    echo "Select clone path configuration:"
    echo
    echo "[info] Detecting 3src environment..."
  } >&2

  # Run detection with aggressive timeout
  local detected_rdpath=""
  local detection_status=1

  # QUICK CHECK: Use environment variables if already set
  if [[ -n "${RDPATH:-}" ]]; then
    detected_rdpath="${RDPATH}"
    detection_status=0
    echo "[info] ✓ Using existing RDPATH: $detected_rdpath" >&2
  elif [[ -n "${RUN:-}" && "$RUN" == "3src" ]]; then
# wathout using hardcoding, do.3src should do this already read .bashrc + do.3src
    detected_rdpath="/var/www/3src/src/vendor/4liod"
    detection_status=0
    echo "[info] ✓ Using 3src context: $detected_rdpath" >&2
  else
    # Skip slow detection, use current directory
    detected_rdpath="$(pwd)"

    # Check if pwd is already inside a sandbox clone (prevent recursion)
    if [[ "$detected_rdpath" =~ /sandbox/session-[^/]+/repo-[^/]+ ]]; then
      # Strip sandbox pattern to get true RDPATH base
      local original_path="$detected_rdpath"
      detected_rdpath=$(echo "$detected_rdpath" | sed 's|/sandbox/session-[^/]*/repo-[^/]*.*$||')
      echo "[info] ⚠ Detected nested sandbox context" >&2
      echo "[info]   Original: $original_path" >&2
      echo "[info]   Base extracted: $detected_rdpath" >&2
    fi

    detection_status=1
    echo "[info] ⚠ Using current directory (skipped slow detection): $detected_rdpath" >&2
  fi

  # Verify path accessibility via multiple patterns
  if [[ -n "$detected_rdpath" ]]; then
    verify_rdpath_multilevel "$detected_rdpath" || true
  fi
  echo >&2

  echo "[1] Auto (3src ecosystem) - RECOMMENDED"
  echo "    → Uses \$RDPATH with automatic discovery"
  if [[ $detection_status -eq 0 ]] && [[ "$detected_rdpath" != "$(pwd)" ]]; then
    echo "    → Detected: $detected_rdpath"
  else
    echo "    → Will search for 3src environment"
  fi
  echo

  echo "[2] Custom base directory"
  echo "    → Specify custom base path"
  echo "    → Path format: /custom/path/sandbox/session-<name>/repo-*"
  echo

  echo "[3] Traditional /tmp (current behavior)"
  echo "    → Uses /tmp/sandbox_repo.XXXXXX"
  echo "    → Temporary, cleaned on reboot"
  echo

  local choice
  read -rp "Choice [1-3, default=1]: " choice
  choice=${choice:-1}

  case "$choice" in
    1)
      CLONE_PATH_MODE="auto"
      CLONE_BASE_PATH="$detected_rdpath"
      PATH_SOURCE="MENU"  # User selected via menu
      echo "[info] Using auto mode: $CLONE_BASE_PATH"
      ;;
    2)
      CLONE_PATH_MODE="custom"
      read -rp "Enter custom base path: " CLONE_BASE_PATH
      # Expand tilde and validate
      CLONE_BASE_PATH="${CLONE_BASE_PATH/#\~/$HOME}"

      # Smart Quantum Leap: Apply $HOME/.. only in 3src ecosystem
      # This creates quantum leap to /var/www/3src/src/vendor/ where we have sandbox with 3src:3src ownership
      if [[ -d "/var/www/3src/src/vendor" && "$CLONE_BASE_PATH" =~ ^/home/ ]]; then
        # 3src environment detected - apply quantum leap
        CLONE_BASE_PATH="${CLONE_BASE_PATH/#$HOME/$HOME/..}"
        echo "[info] Quantum leap active (3src ecosystem detected)" >&2
        # Alternative quantum leap to /var/www/3src/src/ (currently unused):
        # CLONE_BASE_PATH="${CLONE_BASE_PATH/#\~/$HOME/../4liod}"
      fi
      if [[ ! -d "$CLONE_BASE_PATH" ]]; then
        read -rp "Path doesn't exist. Create it? [Y/n]: " create
        if [[ ! "$create" =~ ^[Nn] ]]; then
          mkdir -p "$CLONE_BASE_PATH" || {
            echo "[error] Failed to create directory: $CLONE_BASE_PATH"
            exit 1
          }
        else
          echo "[error] Cannot proceed without valid base path"
          exit 1
        fi
      fi
      PATH_SOURCE="MENU"  # User selected via menu
      echo "[info] Using custom base: $CLONE_BASE_PATH"
      ;;
    3)
      CLONE_PATH_MODE="tmp"
      CLONE_BASE_PATH="/tmp"
      PATH_SOURCE="MENU"  # User selected via menu
      echo "[info] Using traditional /tmp mode"
      ;;
    *)
      echo "[error] Invalid choice: $choice"
      exit 1
      ;;
  esac
}

# Generate structured clone path
generate_clone_path() {
  local session_name="$1"
  local base_path="$2"
  local mode="$3"

  if [[ "$mode" == "tmp" ]]; then
    # Traditional /tmp behavior
    mktemp -d "${TMPDIR:-/tmp}/sandbox_repo.XXXXXX"
    return 0
  fi

  # Structured path generation
  # Detect current git branch for DIV component (if in a git repo)
  local current_branch="main"
  if git rev-parse --git-dir >/dev/null 2>&1; then
    current_branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "main")
  fi

  # Get generation number (how many times session restarted)
  local gen_counter=1
  local session_dir="$base_path/sandbox/session-${session_name}"
  if [[ -d "$session_dir" ]]; then
    # Count existing repo-* directories
    local existing=$(find "$session_dir" -maxdepth 1 -name "repo-*" -type d 2>/dev/null | wc -l)
    gen_counter=$((existing + 1))
  fi

  # Version starts at 0 (increments per archive merge)
  local version=0

  # Generate path: $RDPATH/sandbox/session-<name>/repo-<gen>.<branch>.<ver>
  local repo_dir=$(printf "%s/sandbox/session-%s/repo-%03d.%s.%03d" \
    "$base_path" \
    "$session_name" \
    "$gen_counter" \
    "$current_branch" \
    "$version")

  # Create full directory structure (safety system will add marker after git clone)
  mkdir -p "$repo_dir" || {
    echo "[error] Failed to create clone directory: $repo_dir"
    return 1
  }
  echo "$repo_dir"
}

# ============================================================================
# END PATH SELECTION & RDPATH INTEGRATION
# ============================================================================

# ============================================================================
# THREE-WAY CONFLICT DETECTION & TRIANGULATION
# ============================================================================
# Implements geometric conflict resolution using Triangle Theory

# Detect three-way conflicts across git, sandbox, and RDPATH sources
detect_three_way_conflicts() {
  local git_clone="$1"
  local sandbox_clone="$2"
  local rdpath_candidate="$3"

  # Skip if RDPATH candidate doesn't exist (two-way merge only)
  if [[ ! -d "$rdpath_candidate" ]]; then
    echo "[info] No RDPATH candidate found, using two-way merge"
    return 1
  fi

  echo
  echo "=========================================="
  echo "THREE-WAY CONFLICT DETECTION"
  echo "=========================================="
  echo "[info] Scanning three sources:"
  echo "  Source 1 (Git):     $git_clone"
  echo "  Source 2 (Sandbox): $sandbox_clone"
  echo "  Source 3 (RDPATH):  $rdpath_candidate"
  echo

  declare -A conflict_matrix
  local total_files=0
  local three_way_conflicts=0
  local two_way_conflicts=0
  local no_conflict=0

  # Build complete file inventory from all three sources
  local temp_inventory=$(mktemp)
  {
    find "$git_clone" -type f -printf "%P\n" 2>/dev/null || true
    find "$sandbox_clone" -type f -printf "%P\n" 2>/dev/null || true
    find "$rdpath_candidate" -type f -printf "%P\n" 2>/dev/null || true
  } | sort -u > "$temp_inventory"

  while IFS= read -r rel_path; do
    # Skip if empty
    [[ -z "$rel_path" ]] && continue

    total_files=$((total_files + 1))

    # Check existence in each source
    local exists_git=0
    local exists_sandbox=0
    local exists_rdpath=0

    [[ -f "$git_clone/$rel_path" ]] && exists_git=1
    [[ -f "$sandbox_clone/$rel_path" ]] && exists_sandbox=1
    [[ -f "$rdpath_candidate/$rel_path" ]] && exists_rdpath=1

    # Build pattern (3-bit binary: git|sandbox|rdpath)
    local pattern="${exists_git}${exists_sandbox}${exists_rdpath}"

    case "$pattern" in
      "111")
        # All three exist - potential three-way conflict
        local conflict_type=$(resolve_three_way_file "$rel_path" \
          "$git_clone" "$sandbox_clone" "$rdpath_candidate")

        if [[ "$conflict_type" == "three-way-conflict" ]]; then
          conflict_matrix["$rel_path"]="3way"
          three_way_conflicts=$((three_way_conflicts + 1))
        elif [[ "$conflict_type" =~ divergent ]]; then
          conflict_matrix["$rel_path"]="2way-$conflict_type"
          two_way_conflicts=$((two_way_conflicts + 1))
        else
          no_conflict=$((no_conflict + 1))
        fi
        ;;
      "110"|"101"|"011")
        # Two sources exist - two-way conflict
        conflict_matrix["$rel_path"]="2way"
        two_way_conflicts=$((two_way_conflicts + 1))
        ;;
      *)
        # Only one source or none - no conflict
        no_conflict=$((no_conflict + 1))
        ;;
    esac
  done < "$temp_inventory"

  rm -f "$temp_inventory"

  echo "=========================================="
  echo "CONFLICT ANALYSIS SUMMARY"
  echo "=========================================="
  echo "Total files scanned:     $total_files"
  echo "Three-way conflicts:     $three_way_conflicts"
  echo "Two-way conflicts:       $two_way_conflicts"
  echo "No conflicts:            $no_conflict"
  echo "=========================================="
  echo

  # Export conflict matrix for use by merge process
  declare -g -A CONFLICT_MATRIX
  for key in "${!conflict_matrix[@]}"; do
    CONFLICT_MATRIX["$key"]="${conflict_matrix[$key]}"
  done

  return 0
}

# Resolve individual three-way file conflict
resolve_three_way_file() {
  local rel_path="$1"
  local git_dir="$2"
  local sandbox_dir="$3"
  local rdpath_dir="$4"

  local git_file="$git_dir/$rel_path"
  local sandbox_file="$sandbox_dir/$rel_path"
  local rdpath_file="$rdpath_dir/$rel_path"

  # Compute checksums
  local hash_git=$(sha256sum "$git_file" 2>/dev/null | awk '{print $1}' || echo "missing")
  local hash_sandbox=$(sha256sum "$sandbox_file" 2>/dev/null | awk '{print $1}' || echo "missing")
  local hash_rdpath=$(sha256sum "$rdpath_file" 2>/dev/null | awk '{print $1}' || echo "missing")

  # Case 1: All three identical - no conflict
  if [[ "$hash_git" == "$hash_sandbox" && "$hash_sandbox" == "$hash_rdpath" ]]; then
    echo "no-conflict"
    return 0
  fi

  # Case 2: Two identical, one different - two-way conflict with clear divergent
  if [[ "$hash_git" == "$hash_sandbox" ]]; then
    echo "rdpath-divergent"
    return 0
  elif [[ "$hash_git" == "$hash_rdpath" ]]; then
    echo "sandbox-divergent"
    return 0
  elif [[ "$hash_sandbox" == "$hash_rdpath" ]]; then
    echo "git-divergent"
    return 0
  fi

  # Case 3: All three different - true three-way conflict (requires triangulation)
  echo "three-way-conflict"
  return 1
}

# ============================================================================
# NOTE: This triangulate_merge function is superseded by the unified
# multi-way merge system in multi_way_merge.sh which provides:
# - Universal quadrilate_merge (handles 2, 3, or 4 sources)
# - Algorithm preference storage per file/directory
# - Consensus voting for 4-way merges
# - Backward-compatible triangulate_merge wrapper
#
# This legacy implementation is kept for reference and backward compatibility.
# New code should use: quadrilate_merge from multi_way_merge.sh
# ============================================================================

# Triangulate merge using geometric centroid calculation (LEGACY)
triangulate_merge() {
  local git_file="$1"
  local sandbox_file="$2"
  local rdpath_file="$3"
  local output_file="$4"

  echo "[triangulation] Resolving three-way conflict using geometric method..."

  # Compute "centroids" (geometric mean of line counts)
  # This approximates the mass center G₁ and G₂ from Triangle Theory
  local lines_git=$(wc -l < "$git_file" 2>/dev/null || echo 0)
  local lines_sandbox=$(wc -l < "$sandbox_file" 2>/dev/null || echo 0)
  local lines_rdpath=$(wc -l < "$rdpath_file" 2>/dev/null || echo 0)

  # Calculate centroid (average - represents transformation center X)
  local centroid=$(( (lines_git + lines_sandbox + lines_rdpath) / 3 ))

  echo "[triangulation] Line counts: git=$lines_git, sandbox=$lines_sandbox, rdpath=$lines_rdpath"
  echo "[triangulation] Centroid (transformation center X): $centroid"

  # Compute distances (squared difference from centroid)
  # This approximates |C - G| distance in Triangle Theory
  local dist_git=$(( (lines_git - centroid) * (lines_git - centroid) ))
  local dist_sandbox=$(( (lines_sandbox - centroid) * (lines_sandbox - centroid) ))
  local dist_rdpath=$(( (lines_rdpath - centroid) * (lines_rdpath - centroid) ))

  echo "[triangulation] Distances: git²=$dist_git, sandbox²=$dist_sandbox, rdpath²=$dist_rdpath"

  # Select base (closest to centroid = transformation center X)
  # This implements: X = argmin(distance(source, centroid))
  local base_file=""
  local base_name=""
  local other1_file=""
  local other2_file=""

  if [[ $dist_git -le $dist_sandbox && $dist_git -le $dist_rdpath ]]; then
    base_file="$git_file"
    base_name="git"
    other1_file="$sandbox_file"
    other2_file="$rdpath_file"
  elif [[ $dist_sandbox -le $dist_git && $dist_sandbox -le $dist_rdpath ]]; then
    base_file="$sandbox_file"
    base_name="sandbox"
    other1_file="$git_file"
    other2_file="$rdpath_file"
  else
    base_file="$rdpath_file"
    base_name="rdpath"
    other1_file="$git_file"
    other2_file="$sandbox_file"
  fi

  echo "[triangulation] Selected base: $base_name (closest to transformation center)"

  # Use diff3 for three-way merge with selected base
  # diff3 format: diff3 -m MINE BASE YOURS
  if diff3 -m "$other1_file" "$base_file" "$other2_file" > "$output_file" 2>/dev/null; then
    echo "[triangulation] ✓ Merge successful with no conflicts"
    return 0
  else
    # Conflicts remain - count them
    local conflicts=$(grep -c "^<<<<<" "$output_file" 2>/dev/null || echo 0)
    echo "[triangulation] ⚠ Merge completed with $conflicts conflict markers"
    echo "[triangulation] Manual resolution required for remaining conflicts"
    return $conflicts
  fi
}

# ============================================================================
# END THREE-WAY CONFLICT DETECTION & TRIANGULATION
# ============================================================================

# ============================================================================
# DCPR PHASE INTEGRATION
# ============================================================================
# Maps workflow to Disk-Cone-Pliage-Roulement transformation framework

# Global phase tracking
CURRENT_DCPR_PHASE="NONE"
declare -A DCPR_PHASE_TIMESTAMPS

# Phase D (Disk): Collection & Projection
dcpr_disk_phase() {
  CURRENT_DCPR_PHASE="D"
  DCPR_PHASE_TIMESTAMPS["D"]=$(date '+%Y-%m-%d %H:%M:%S')

  echo
  echo "╔════════════════════════════════════════╗"
  echo "║  DCPR PHASE D: DISK (Collection)      ║"
  echo "╚════════════════════════════════════════╝"
  echo "[Phase D] Collecting sources (2D disk projection)..."
  echo "[Phase D] Flattening 3D file system into manifests..."
  echo
}

# Phase C (Cone): Selection & Elevation
dcpr_cone_phase() {
  CURRENT_DCPR_PHASE="C"
  DCPR_PHASE_TIMESTAMPS["C"]=$(date '+%Y-%m-%d %H:%M:%S')

  echo
  echo "╔════════════════════════════════════════╗"
  echo "║  DCPR PHASE C: CONE (Selection)       ║"
  echo "╚════════════════════════════════════════╝"
  echo "[Phase C] Adding temporal dimension (cone elevation)..."
  echo "[Phase C] Prioritizing merge candidates by conflict count..."
  echo
}

# Phase P (Pliage): Folding & Stratification
dcpr_pliage_phase() {
  CURRENT_DCPR_PHASE="P"
  DCPR_PHASE_TIMESTAMPS["P"]=$(date '+%Y-%m-%d %H:%M:%S')

  echo
  echo "╔════════════════════════════════════════╗"
  echo "║  DCPR PHASE P: PLIAGE (Manifest)      ║"
  echo "╚════════════════════════════════════════╝"
  echo "[Phase P] Folding metadata into layers..."
  echo "[Phase P] Creating stratified merge manifest..."
  echo
}

# Phase R (Roulement): Execution & Compression
dcpr_roulement_phase() {
  CURRENT_DCPR_PHASE="R"
  DCPR_PHASE_TIMESTAMPS["R"]=$(date '+%Y-%m-%d %H:%M:%S')

  echo
  echo "╔════════════════════════════════════════╗"
  echo "║  DCPR PHASE R: ROULEMENT (Execution)  ║"
  echo "╚════════════════════════════════════════╝"
  echo "[Phase R] Rolling files into helicoidal archive..."
  echo "[Phase R] Executing merge with geometric intelligence..."
  echo
}

# Display DCPR status
dcpr_status() {
  echo
  echo "=========================================="
  echo "DCPR TRANSFORMATION STATUS"
  echo "=========================================="
  echo "Current Phase: $CURRENT_DCPR_PHASE"
  echo

  for phase in D C P R; do
    if [[ -n "${DCPR_PHASE_TIMESTAMPS[$phase]:-}" ]]; then
      local status="✓ COMPLETE"
      local timestamp="${DCPR_PHASE_TIMESTAMPS[$phase]}"
    else
      local status="⧗ PENDING"
      local timestamp="Not started"
    fi

    local phase_name=""
    case "$phase" in
      D) phase_name="Disk (Collection)" ;;
      C) phase_name="Cone (Selection)" ;;
      P) phase_name="Pliage (Manifest)" ;;
      R) phase_name="Roulement (Execution)" ;;
    esac

    printf "  Phase %s - %-20s  %s  %s\n" "$phase" "$phase_name" "$status" "$timestamp"
  done

  echo "=========================================="
  echo
}

# ============================================================================
# END DCPR PHASE INTEGRATION
# ============================================================================

# ============================================================================
# TARBALL PROOF & TRANSITION TRACKING
# ============================================================================
# Implements incremental delta stacking with proof-of-transition encoding

# Transition tracking
LAST_TRANSITION_MARKER=""
TRANSITION_COUNTER=0

# Create transition proof tarball
create_transition_proof() {
  local from_pass="$1"
  local to_pass="$2"
  local source="${3:-sandbox}"  # git, sandbox, or rdpath
  local operation="${4:-merge}"  # merge, extract, triangulate

  # Proof directory
  local proof_dir="$GIT_CLONE_DIR/.proofs"
  mkdir -p "$proof_dir"

  # Generate proof filename
  local timestamp=$(date '+%Y%m%d_%H%M%S')
  local proof_file="$proof_dir/state_${source}_${from_pass}_to_${to_pass}_${timestamp}.tar.gz"

  echo "[proof] Creating transition proof: $(basename "$proof_file")"

  # Create transition manifest
  local manifest_file=$(mktemp)
  cat > "$manifest_file" <<EOF
# TRANSITION PROOF MANIFEST
# Automatically generated by sbmerge.sh

META-TRANSITION:
  FROM_PASS: $from_pass
  TO_PASS: $to_pass
  TIMESTAMP: $(date -Iseconds)
  SOURCE: $source
  OPERATION: $operation
  SESSION: $SESSION_NAME
  CLONE_DIR: $GIT_CLONE_DIR
  REMOTE: ${GIT_REMOTE:-unknown}

STATISTICS:
  FILES_CHANGED: 0
  FILES_ADDED: 0
  FILES_REMOVED: 0
  LINES_ADDED: 0
  LINES_REMOVED: 0
  CONFLICT_COUNT_3WAY: ${three_way_conflicts:-0}
  CONFLICT_COUNT_2WAY: ${two_way_conflicts:-0}
  TRIANGULATION_USED: ${TRIANGULATION_USED:-false}

GEOMETRIC:
  DCPR_PHASE: $CURRENT_DCPR_PHASE
  MERGE_PATH: ${MERGE_PATH:-unknown}
  CENTROID_SELECTION: ${CENTROID_SELECTION:-none}

PROOF_SIGNATURE:
  STATE_CHECKSUM_BEFORE: $(calculate_state_checksum "$GIT_CLONE_DIR" 2>/dev/null || echo "unknown")
EOF

  # Find changed files since last transition (incremental delta)
  local file_list=$(mktemp)

  if [[ -n "$LAST_TRANSITION_MARKER" ]] && [[ -f "$LAST_TRANSITION_MARKER" ]]; then
    # Incremental: Only files modified since last transition
    find "$GIT_CLONE_DIR" -type f -newer "$LAST_TRANSITION_MARKER" -not -path "$GIT_CLONE_DIR/.git/*" \
      -not -path "$GIT_CLONE_DIR/.proofs/*" -print > "$file_list"
    echo "[proof] Incremental delta: $(wc -l < "$file_list") files changed since last transition"
  else
    # Foundation: Full snapshot
    find "$GIT_CLONE_DIR" -type f -not -path "$GIT_CLONE_DIR/.git/*" \
      -not -path "$GIT_CLONE_DIR/.proofs/*" -print > "$file_list"
    echo "[proof] Foundation snapshot: $(wc -l < "$file_list") total files"
  fi

  # Update statistics in manifest
  local files_count=$(wc -l < "$file_list")
  sed -i "s/FILES_CHANGED: 0/FILES_CHANGED: $files_count/" "$manifest_file"

  # Calculate state checksum after changes
  local checksum_after=$(calculate_state_checksum "$GIT_CLONE_DIR" 2>/dev/null || echo "unknown")
  echo "  STATE_CHECKSUM_AFTER: $checksum_after" >> "$manifest_file"

  # Create tarball with changed files + manifest
  if [[ -s "$file_list" ]]; then
    tar -czf "$proof_file" \
      --files-from="$file_list" \
      -C "$GIT_CLONE_DIR" \
      2>/dev/null

    # Append manifest to tarball (ouroboros closure)
    tar -rzf "$proof_file" \
      --transform="s|$(basename "$manifest_file")|transition_manifest.txt|" \
      "$manifest_file" \
      2>/dev/null

    echo "[proof] ✓ Proof tarball created: $(du -h "$proof_file" | cut -f1) $(basename "$proof_file")"
  else
    echo "[proof] ⚠ No changed files, skipping tarball creation"
    rm -f "$manifest_file" "$file_list"
    return 1
  fi

  # Update transition marker
  LAST_TRANSITION_MARKER="$proof_dir/.last_transition"
  touch "$LAST_TRANSITION_MARKER"

  # Increment counter
  TRANSITION_COUNTER=$((TRANSITION_COUNTER + 1))

  # Cleanup
  rm -f "$manifest_file" "$file_list"

  return 0
}

# Calculate state checksum (entire repository)
calculate_state_checksum() {
  local dir="$1"

  # Find all files (excluding .git and .proofs), sort, checksum each, then checksum the list
  find "$dir" -type f \
    -not -path "$dir/.git/*" \
    -not -path "$dir/.proofs/*" \
    -print0 2>/dev/null | \
    sort -z | \
    xargs -0 sha256sum 2>/dev/null | \
    sha256sum | \
    awk '{print $1}'
}

# Reconstruct state from proof stack
reconstruct_state_from_proofs() {
  local target_pass="$1"
  local output_dir="$2"
  local proof_dir="${3:-$GIT_CLONE_DIR/.proofs}"

  echo "[reconstruct] Reconstructing state at PASS=$target_pass..."
  echo "[reconstruct] Proof directory: $proof_dir"

  # Find all proof tarballs in order
  local proofs=()
  while IFS= read -r -d '' proof; do
    proofs+=("$proof")
  done < <(find "$proof_dir" -name "state_*.tar.gz" -print0 | sort -z)

  if [[ ${#proofs[@]} -eq 0 ]]; then
    echo "[error] No proof tarballs found in $proof_dir"
    return 1
  fi

  echo "[reconstruct] Found ${#proofs[@]} proof tarball(s)"

  # Extract each proof in sequence up to target PASS
  local current_pass=0
  for proof in "${proofs[@]}"; do
    # Extract PASS numbers from filename: state_SOURCE_FROM_to_TO_TIMESTAMP.tar.gz
    local basename=$(basename "$proof" .tar.gz)
    local from_pass=$(echo "$basename" | cut -d_ -f3)
    local to_pass=$(echo "$basename" | cut -d_ -f5)

    echo "[reconstruct] Applying proof: PASS $from_pass → $to_pass"

    # Extract to output directory
    tar -xzf "$proof" -C "$output_dir" 2>/dev/null

    current_pass=$to_pass

    # Stop if we've reached target PASS
    if [[ $current_pass -ge $target_pass ]]; then
      echo "[reconstruct] ✓ Reached target PASS=$target_pass"
      break
    fi
  done

  # Verify checksum
  echo "[reconstruct] Verifying state checksum..."
  local actual_checksum=$(calculate_state_checksum "$output_dir")
  echo "[reconstruct] State checksum: $actual_checksum"

  echo "[reconstruct] ✓ Reconstruction complete"
  return 0
}

# List all proof tarballs
list_transition_proofs() {
  local proof_dir="${1:-$GIT_CLONE_DIR/.proofs}"

  if [[ ! -d "$proof_dir" ]]; then
    echo "[info] No proof directory found"
    return 1
  fi

  echo "=========================================="
  echo "TRANSITION PROOF TARBALLS"
  echo "=========================================="

  local proofs=()
  while IFS= read -r -d '' proof; do
    proofs+=("$proof")
  done < <(find "$proof_dir" -name "state_*.tar.gz" -print0 | sort -z)

  if [[ ${#proofs[@]} -eq 0 ]]; then
    echo "[info] No proof tarballs found"
    return 1
  fi

  local idx=1
  for proof in "${proofs[@]}"; do
    local size=$(du -h "$proof" | cut -f1)
    local timestamp=$(stat -c %y "$proof" | cut -d'.' -f1)

    printf "[%d] %s\n" "$idx" "$(basename "$proof")"
    printf "    Size:    %s\n" "$size"
    printf "    Created: %s\n" "$timestamp"

    # Try to extract manifest
    if tar -tzf "$proof" transition_manifest.txt >/dev/null 2>&1; then
      local from=$(tar -xzf "$proof" transition_manifest.txt -O 2>/dev/null | grep "FROM_PASS:" | awk '{print $2}')
      local to=$(tar -xzf "$proof" transition_manifest.txt -O 2>/dev/null | grep "TO_PASS:" | awk '{print $2}')
      local operation=$(tar -xzf "$proof" transition_manifest.txt -O 2>/dev/null | grep "OPERATION:" | awk '{print $2}')

      printf "    Transition: PASS %s → %s (%s)\n" "$from" "$to" "$operation"
    fi

    echo
    idx=$((idx + 1))
  done

  echo "=========================================="
  return 0
}

# ============================================================================
# END TARBALL PROOF & TRANSITION TRACKING
# ============================================================================

# ============================================================================
# OWNS.3SRC PASS TRACKING INTEGRATION
# ============================================================================
# Coordinates with owns.3src evolutionary tracking system

# Global PASS tracking
CURRENT_PASS_LINEAR=0
CURRENT_PASS_EPOCH=0
OWNS_SCRIPT_PATH=""

# Locate owns.3src in RDPATH
locate_owns_script() {
  # Try multiple potential locations
  local potential_paths=(
    "$CLONE_BASE_PATH/CORE/owns.3src"
    "$CLONE_BASE_PATH/SPOKES/7_INCOMPLETE_SYSTEMS/con/owns/owns.3src"
    "/var/www/3src/src/vendor/4liod/CORE/owns.3src"
    "/var/www/3src/src/vendor/4liod/SPOKES/7_INCOMPLETE_SYSTEMS/con/owns/owns.3src"
  )

  for path in "${potential_paths[@]}"; do
    if [[ -f "$path" ]]; then
      OWNS_SCRIPT_PATH="$path"
      echo "[owns] Located owns.3src: $path"
      return 0
    fi
  done

  echo "[owns] ⚠ owns.3src not found, PASS tracking disabled"
  return 1
}

# Read current PASS values from owns.3src
read_current_pass() {
  if [[ -z "$OWNS_SCRIPT_PATH" ]] || [[ ! -f "$OWNS_SCRIPT_PATH" ]]; then
    echo "[owns] PASS tracking not available"
    return 1
  fi

  # Extract PASS_LINEAR
  if grep -q "^PASS_LINEAR=" "$OWNS_SCRIPT_PATH"; then
    CURRENT_PASS_LINEAR=$(grep "^PASS_LINEAR=" "$OWNS_SCRIPT_PATH" | cut -d= -f2)
    echo "[owns] Current PASS_LINEAR: $CURRENT_PASS_LINEAR"
  else
    echo "[owns] ⚠ PASS_LINEAR not found in owns.3src"
    CURRENT_PASS_LINEAR=0
  fi

  # Extract PASS_EPOCH (if exists)
  if grep -q "^PASS_EPOCH=" "$OWNS_SCRIPT_PATH"; then
    CURRENT_PASS_EPOCH=$(grep "^PASS_EPOCH=" "$OWNS_SCRIPT_PATH" | cut -d= -f2)
    echo "[owns] Current PASS_EPOCH: $CURRENT_PASS_EPOCH"
  else
    CURRENT_PASS_EPOCH=0
  fi

  return 0
}

# Increment PASS and update owns.3src
increment_pass() {
  local pass_type="${1:-linear}"  # linear or epoch

  if [[ -z "$OWNS_SCRIPT_PATH" ]] || [[ ! -f "$OWNS_SCRIPT_PATH" ]]; then
    echo "[owns] Cannot increment PASS: owns.3src not available"
    return 1
  fi

  case "$pass_type" in
    linear)
      local new_pass=$((CURRENT_PASS_LINEAR + 1))

      echo "[owns] Incrementing PASS_LINEAR: $CURRENT_PASS_LINEAR → $new_pass"

      # Update owns.3src file
      sed -i "s/^PASS_LINEAR=$CURRENT_PASS_LINEAR/PASS_LINEAR=$new_pass/" "$OWNS_SCRIPT_PATH"

      # Verify update
      if grep -q "^PASS_LINEAR=$new_pass" "$OWNS_SCRIPT_PATH"; then
        echo "[owns] ✓ PASS_LINEAR updated successfully"
        CURRENT_PASS_LINEAR=$new_pass
        return 0
      else
        echo "[owns] ✗ Failed to update PASS_LINEAR"
        return 1
      fi
      ;;

    epoch)
      echo "[owns] PASS_EPOCH updates require special handling (tsunami events)"
      echo "[owns] Current PASS_EPOCH: $CURRENT_PASS_EPOCH (no change)"
      return 0
      ;;

    *)
      echo "[owns] Unknown PASS type: $pass_type"
      return 1
      ;;
  esac
}

# Create transition proof with PASS coordination
create_pass_coordinated_proof() {
  local operation="${1:-merge}"

  # Ensure we have current PASS values
  if [[ $CURRENT_PASS_LINEAR -eq 0 ]]; then
    read_current_pass || CURRENT_PASS_LINEAR=1
  fi

  # Calculate next PASS
  local from_pass=$CURRENT_PASS_LINEAR
  local to_pass=$((from_pass + 1))

  echo "[owns] Creating PASS-coordinated proof: PASS $from_pass → $to_pass"

  # Create proof tarball with PASS metadata
  if create_transition_proof "$from_pass" "$to_pass" "sandbox" "$operation"; then
    echo "[owns] ✓ Proof tarball created with PASS $from_pass → $to_pass"

    # Increment PASS in owns.3src
    if increment_pass "linear"; then
      echo "[owns] ✓ owns.3src PASS_LINEAR incremented to $CURRENT_PASS_LINEAR"
      return 0
    else
      echo "[owns] ⚠ Proof created but PASS not incremented"
      return 1
    fi
  else
    echo "[owns] ✗ Failed to create proof tarball"
    return 1
  fi
}

# Display PASS status
pass_status() {
  echo
  echo "=========================================="
  echo "OWNS.3SRC PASS TRACKING STATUS"
  echo "=========================================="

  if [[ -n "$OWNS_SCRIPT_PATH" ]] && [[ -f "$OWNS_SCRIPT_PATH" ]]; then
    echo "owns.3src location: $OWNS_SCRIPT_PATH"
    echo "PASS_LINEAR:        $CURRENT_PASS_LINEAR"
    echo "PASS_EPOCH:         $CURRENT_PASS_EPOCH"

    # Show last few transitions
    echo
    echo "Recent transitions:"
    if [[ -d "$GIT_CLONE_DIR/.proofs" ]]; then
      find "$GIT_CLONE_DIR/.proofs" -name "state_*.tar.gz" -type f \
        -printf "%T@ %p\n" 2>/dev/null | \
        sort -n | tail -5 | \
        while read -r timestamp path; do
          local basename=$(basename "$path" .tar.gz)
          local from=$(echo "$basename" | cut -d_ -f3)
          local to=$(echo "$basename" | cut -d_ -f5)
          printf "  PASS %s → %s  (%s)\n" "$from" "$to" "$(basename "$path")"
        done
    else
      echo "  No proof tarballs found"
    fi
  else
    echo "owns.3src:          Not located"
    echo "PASS tracking:      Disabled"
  fi

  echo "=========================================="
  echo
}

# ============================================================================
# END OWNS.3SRC PASS TRACKING INTEGRATION
# ============================================================================

# ============================================================================
# PERMUTATION ANALYSIS FRAMEWORK
# ============================================================================
# Tracks merge path permutations to discover optimal strategies

# Permutation database
PERMUTATION_DB="${REGISTRY_DIR}/permutations.db"

# Current merge path
MERGE_PATH=""

# Initialize permutation database
permutation_init() {
  mkdir -p "$REGISTRY_DIR"

  if [[ ! -f "$PERMUTATION_DB" ]]; then
    cat > "$PERMUTATION_DB" <<'EOF'
# Permutation Analysis Database
# Format: session|merge_path|conflicts_3way|conflicts_2way|auto_resolved|manual_required|total_time|timestamp
EOF
  fi
}

# Record permutation statistics
record_permutation() {
  local session="$1"
  local merge_path="$2"
  local conflicts_3way="${3:-0}"
  local conflicts_2way="${4:-0}"
  local auto_resolved="${5:-0}"
  local manual_required="${6:-0}"
  local total_time="${7:-0}"

  local timestamp=$(date '+%Y-%m-%dT%H:%M:%S')

  echo "$session|$merge_path|$conflicts_3way|$conflicts_2way|$auto_resolved|$manual_required|$total_time|$timestamp" >> "$PERMUTATION_DB"

  echo "[permutation] Recorded: $merge_path (3way=$conflicts_3way, 2way=$conflicts_2way, time=${total_time}s)"
}

# Analyze permutation patterns
analyze_permutations() {
  if [[ ! -f "$PERMUTATION_DB" ]]; then
    echo "[permutation] No database found"
    return 1
  fi

  echo
  echo "=========================================="
  echo "PERMUTATION ANALYSIS"
  echo "=========================================="

  # Count total sessions
  local total=$(grep -v "^#" "$PERMUTATION_DB" | wc -l)
  echo "Total merge sessions: $total"

  if [[ $total -eq 0 ]]; then
    echo "No data available for analysis"
    return 1
  fi

  echo
  echo "Statistics by merge path:"
  echo

  # Analyze each unique merge path
  local paths=$(grep -v "^#" "$PERMUTATION_DB" | cut -d'|' -f2 | sort -u)

  while IFS= read -r path; do
    [[ -z "$path" ]] && continue

    # Filter records for this path
    local path_data=$(grep "|$path|" "$PERMUTATION_DB")
    local count=$(echo "$path_data" | wc -l)

    # Calculate averages
    local avg_3way=$(echo "$path_data" | cut -d'|' -f3 | awk '{s+=$1} END {print s/NR}')
    local avg_2way=$(echo "$path_data" | cut -d'|' -f4 | awk '{s+=$1} END {print s/NR}')
    local avg_time=$(echo "$path_data" | cut -d'|' -f7 | awk '{s+=$1} END {print s/NR}')

    printf "Path: %s\n" "$path"
    printf "  Sessions:         %d\n" "$count"
    printf "  Avg 3-way:        %.1f conflicts\n" "$avg_3way"
    printf "  Avg 2-way:        %.1f conflicts\n" "$avg_2way"
    printf "  Avg time:         %.1f seconds\n" "$avg_time"

    # Calculate score (lower is better)
    local score=$(echo "$avg_3way $avg_2way $avg_time" | awk '{print ($1*10 + $2*5 + $3/10)}')
    printf "  Score:            %.2f (lower is better)\n" "$score"
    echo
  done < <(echo "$paths")

  echo "=========================================="

  # Recommend best path
  echo
  echo "RECOMMENDATION:"
  local best_path=$(grep -v "^#" "$PERMUTATION_DB" | \
    awk -F'|' '{score=$3*10 + $4*5 + $7/10; print score"|"$2}' | \
    sort -n | head -1 | cut -d'|' -f2)

  if [[ -n "$best_path" ]]; then
    echo "Recommended merge path: $best_path"
    echo "(Based on lowest conflict and time score)"
  else
    echo "Insufficient data for recommendation"
  fi

  echo
}

# Recommend merge path based on context
recommend_merge_path() {
  local file_count="${1:-100}"
  local conflict_history="${2:-0}"

  echo
  echo "=========================================="
  echo "CONTEXT-AWARE PATH RECOMMENDATION"
  echo "=========================================="
  echo "Context:"
  echo "  File count:       $file_count"
  echo "  Conflict history: $conflict_history"
  echo

  # Load historical data if available
  if [[ -f "$PERMUTATION_DB" ]] && [[ $(grep -v "^#" "$PERMUTATION_DB" | wc -l) -gt 0 ]]; then
    echo "Using historical data for recommendation..."
    analyze_permutations | grep -A 2 "RECOMMENDATION:"
  else
    echo "No historical data available, using heuristics..."
    echo

    # Heuristic recommendations
    if [[ $file_count -gt 1000 ]]; then
      echo "Recommended: git→rdpath→sandbox"
      echo "Reason: Large repository - validate candidates first"
    elif [[ $conflict_history -gt 10 ]]; then
      echo "Recommended: rdpath→git→sandbox"
      echo "Reason: High conflict history - use mediation-first approach"
    else
      echo "Recommended: git→sandbox→rdpath"
      echo "Reason: Standard workflow - progressive integration"
    fi
  fi

  echo "=========================================="
  echo
}

# List all permutation records
list_permutations() {
  if [[ ! -f "$PERMUTATION_DB" ]]; then
    echo "[info] No permutation database found"
    return 1
  fi

  echo "=========================================="
  echo "PERMUTATION RECORDS"
  echo "=========================================="

  local idx=1
  while IFS='|' read -r session merge_path c3 c2 auto manual time timestamp; do
    # Skip comments and empty lines
    [[ "$session" =~ ^# ]] && continue
    [[ -z "$session" ]] && continue

    printf "[%d] Session: %s\n" "$idx" "$session"
    printf "    Path:         %s\n" "$merge_path"
    printf "    3-way:        %s | 2-way: %s | Auto: %s | Manual: %s\n" "$c3" "$c2" "$auto" "$manual"
    printf "    Time:         %ss\n" "$time"
    printf "    Timestamp:    %s\n" "$timestamp"
    echo

    idx=$((idx + 1))
  done < "$PERMUTATION_DB"

  echo "=========================================="
  return 0
}

# ============================================================================
# END PERMUTATION ANALYSIS FRAMEWORK
# ============================================================================

# ============================================================================
# PHASE 7: RDPATH BIDIRECTIONAL SYNCHRONIZATION
# ============================================================================
# Intelligent bidirectional sync between RDPATH and Git repository with:
# - Smart file addition (both directions)
# - Conflict resolution using geometric triangulation
# - Intelligent deletion (prune patterns only)
# - Manual deletion detection with pattern suggestion
# - Session restart workflow for re-extraction
# - Visual output of pruned files

# Check if file matches any prune pattern
matches_any_prune_pattern() {
  local file="$1"

  for pattern in "${PRUNE_PATTERNS[@]}"; do
    # Convert glob pattern to regex-like matching
    if [[ "$file" == $pattern ]] || [[ "$file" == *"$pattern"* ]]; then
      return 0  # Matches
    fi
  done

  return 1  # No match
}

# Suggest a prune pattern based on deleted file
suggest_prune_pattern() {
  local deleted_file="$1"

  # Strategy 1: If it's in a directory, suggest dir/*
  if [[ "$deleted_file" =~ ^([^/]+)/ ]]; then
    local dir="${BASH_REMATCH[1]}"
    echo "$dir/*"
    return 0
  fi

  # Strategy 2: If it has an extension, suggest *.ext
  if [[ "$deleted_file" =~ \.([a-z0-9]+)$ ]]; then
    local ext="${BASH_REMATCH[1]}"
    echo "*.$ext"
    return 0
  fi

  # Strategy 3: If it's a specific filename, suggest basename
  if [[ "$deleted_file" =~ /([^/]+)$ ]]; then
    echo "${BASH_REMATCH[1]}"
    return 0
  fi

  # Fallback: exact path
  echo "$deleted_file"
}

# Add a single prune pattern with user editing
add_single_prune_pattern() {
  local deleted_file="$1"
  local suggested=$(suggest_prune_pattern "$deleted_file")

  echo
  echo "Deleted file: $deleted_file"
  read -rp "Pattern to add [$suggested]: " user_pattern
  user_pattern="${user_pattern:-$suggested}"

  # Validation
  if [[ -z "$user_pattern" ]]; then
    echo "[warning] Empty pattern, skipping"
    return 1
  fi

  # Check for duplicates
  for existing in "${PRUNE_PATTERNS[@]}"; do
    if [[ "$existing" == "$user_pattern" ]]; then
      echo "[info] Pattern '$user_pattern' already exists"
      return 0
    fi
  done

  # Add to array
  PRUNE_PATTERNS+=("$user_pattern")
  echo "[info] Added prune pattern: $user_pattern"

  return 0
}

# Rollback patterns added in this session (for cancel operation)
rollback_patterns() {
  local original_count="$1"

  # Remove patterns beyond original count
  if [[ ${#PRUNE_PATTERNS[@]} -gt $original_count ]]; then
    PRUNE_PATTERNS=("${PRUNE_PATTERNS[@]:0:$original_count}")
    echo "[info] Rolled back to $original_count patterns"
  fi
}

# Restart session with pruning mode
restart_session_with_pruning() {
  echo
  echo "[info] Restarting session with new prune patterns..."
  echo

  # Save current session state
  save_session

  # Get session name
  local session_name="$SESSION_NAME"

  # Get script path
  local script_path="$(readlink -f "$0")"

  # Re-execute with --resume flag and --prune-mode
  echo "[info] Executing: $script_path --resume \"$session_name\" --prune-mode"
  exec "$script_path" --resume "$session_name" --prune-mode
}

# Offer to restart session for pruning
offer_session_restart_for_pruning() {
  local original_pattern_count="$1"

  echo
  echo "╔════════════════════════════════════════════════════════╗"
  echo "║  Prune Patterns Updated                                ║"
  echo "╚════════════════════════════════════════════════════════╝"
  echo
  echo "New prune patterns have been added:"
  for ((i=original_pattern_count; i<${#PRUNE_PATTERNS[@]}; i++)); do
    echo "  + ${PRUNE_PATTERNS[$i]}"
  done
  echo
  echo "To apply these patterns, the archive must be re-extracted."
  echo
  echo "Options:"
  echo "  1) Restart now and re-extract (recommended)"
  echo "  2) Continue this session (patterns apply next time)"
  echo "  3) Cancel (remove new patterns)"
  echo
  read -rp "Your choice [1]: " restart_choice
  restart_choice="${restart_choice:-1}"

  case "$restart_choice" in
    1)
      # Save session with new patterns
      save_session
      restart_session_with_pruning
      ;;
    2)
      echo "[info] Patterns saved. They will apply on next extraction."
      # Save patterns
      save_session
      ;;
    3)
      echo "[info] Cancelled. Removing new patterns."
      rollback_patterns "$original_pattern_count"
      ;;
    *)
      echo "[error] Invalid choice, defaulting to option 2"
      save_session
      ;;
  esac
}

# Prompt to add prune patterns for manual deletions
prompt_add_prune_patterns() {
  local -a manual_deletions=("$@")

  echo
  echo "╔════════════════════════════════════════════════════════╗"
  echo "║  Manual Deletions Detected                            ║"
  echo "╚════════════════════════════════════════════════════════╝"
  echo
  echo "The following files were manually deleted:"
  for file in "${manual_deletions[@]}"; do
    echo "  - $file"
  done
  echo
  echo "These deletions don't match any existing prune patterns."
  echo
  read -rp "Add these as prune patterns? [y/N] " add_patterns

  if [[ "$add_patterns" =~ ^[Yy] ]]; then
    local original_count=${#PRUNE_PATTERNS[@]}
    local patterns_added=0

    for file in "${manual_deletions[@]}"; do
      if add_single_prune_pattern "$file"; then
        ((patterns_added++))
      fi
    done

    if [[ $patterns_added -gt 0 ]]; then
      # Offer to restart session
      offer_session_restart_for_pruning "$original_count"
    else
      echo "[info] No patterns added"
    fi
  else
    echo "[info] Skipping pattern addition"
  fi
}

# Detect manual deletions by comparing manifests
detect_manual_deletions() {
  local git_clone_dir="$1"
  local extraction_manifest="$SESSION_DIR/$SESSION_NAME/.extraction_manifest"

  # Get current state (sorted list of files)
  local current_state=$(find "$git_clone_dir" -type f -not -path "$git_clone_dir/.git/*" 2>/dev/null | sed "s|^$git_clone_dir/||" | sort)

  if [[ ! -f "$extraction_manifest" ]]; then
    # First extraction, create manifest
    echo "$current_state" > "$extraction_manifest"
    echo "[info] Created extraction manifest"
    return 0
  fi

  # Load previous state
  local previous_state=$(cat "$extraction_manifest")

  # Find files in previous but not in current (deleted files)
  local missing_files=$(comm -23 <(echo "$previous_state") <(echo "$current_state"))

  if [[ -z "$missing_files" ]]; then
    # No deletions, update manifest
    echo "$current_state" > "$extraction_manifest"
    return 0
  fi

  # Check which deletions are manual (don't match prune patterns)
  local -a manual_deletions=()
  while IFS= read -r file; do
    if [[ -n "$file" ]] && ! matches_any_prune_pattern "$file"; then
      manual_deletions+=("$file")
    fi
  done <<< "$missing_files"

  # If manual deletions found, prompt user
  if [[ ${#manual_deletions[@]} -gt 0 ]]; then
    prompt_add_prune_patterns "${manual_deletions[@]}"
  fi

  # Update manifest with current state
  echo "$current_state" > "$extraction_manifest"
}

# Apply prune patterns with visual output
apply_prune_patterns_visual() {
  local target_dir="$1"

  echo
  echo "╔════════════════════════════════════════════════════════╗"
  echo "║  Applying Prune Patterns                               ║"
  echo "╚════════════════════════════════════════════════════════╝"
  echo

  if [[ ${#PRUNE_PATTERNS[@]} -eq 0 ]]; then
    echo "[info] No prune patterns configured"
    return 0
  fi

  declare -a pruned_files
  declare -a pruned_dirs

  for pattern in "${PRUNE_PATTERNS[@]}"; do
    echo "[prune] Pattern: $pattern"

    # Find matching files and directories
    # Use find with -path for glob patterns
    local matches
    if [[ "$pattern" == *"/*" ]]; then
      # Directory pattern like "node_modules/*"
      local dir_pattern="${pattern%/*}"
      matches=$(find "$target_dir" -type d -name "$dir_pattern" 2>/dev/null)
    else
      # File pattern
      matches=$(find "$target_dir" -name "$pattern" 2>/dev/null)
    fi

    if [[ -n "$matches" ]]; then
      while IFS= read -r match; do
        if [[ -z "$match" ]]; then
          continue
        fi

        local relative_path="${match#$target_dir/}"

        if [[ -d "$match" ]]; then
          pruned_dirs+=("$relative_path")
          echo "  📁 DIR:  $relative_path"
          rm -rf "$match"
        elif [[ -f "$match" ]]; then
          pruned_files+=("$relative_path")
          echo "  📄 FILE: $relative_path"
          rm -f "$match"
        fi
      done <<< "$matches"
    fi
  done

  echo
  echo "╔════════════════════════════════════════════════════════╗"
  echo "║  Pruning Summary                                       ║"
  echo "╚════════════════════════════════════════════════════════╝"
  echo "  Files pruned:       ${#pruned_files[@]}"
  echo "  Directories pruned: ${#pruned_dirs[@]}"
  echo "  Total patterns:     ${#PRUNE_PATTERNS[@]}"
  echo
}

# Main bidirectional synchronization function
sync_rdpath_bidirectional() {
  local git_clone_dir="$1"
  local rdpath_dir="$2"

  # Check if RDPATH exists
  if [[ -z "$rdpath_dir" || ! -d "$rdpath_dir" ]]; then
    echo "[info] RDPATH not found or not configured, skipping bidirectional sync"
    return 0
  fi

  echo
  echo "╔════════════════════════════════════════════════════════╗"
  echo "║  RDPATH Bidirectional Synchronization                  ║"
  echo "╚════════════════════════════════════════════════════════╝"
  echo
  echo "[info] Git Clone:  $git_clone_dir"
  echo "[info] RDPATH:     $rdpath_dir"
  echo

  # Initialize QDL context for quantum leap detection
  if command -v qdl_init_context &>/dev/null; then
    WORKFLOW="sbmerge" qdl_init_context
    echo "[qdl] Quantum leap detection active (WORKFLOW=sbmerge)"
  fi

  # Create symlat chain mapping for external↔internal path resolution
  # This enables THEIVU forest cutting system integration and symlation braiding
  if [[ -n "${SESSION_NAME:-}" ]]; then
    create_symlat_chain_mapping "$git_clone_dir" "$rdpath_dir" "${SESSION_NAME}"
  else
    create_symlat_chain_mapping "$git_clone_dir" "$rdpath_dir" "sandbox-$(basename "$git_clone_dir")"
  fi

  # Initialize counters (not arrays, to avoid subshell issues)
  local added_to_git_count=0
  local added_to_rdpath_count=0
  local conflicts_resolved_count=0
  local quantum_leaps_skipped=0
  local conflicts_manual_count=0

  # Phase 1: Add missing files from RDPATH → Git
  echo "[sync] Phase 1: RDPATH → Git Clone (adding missing files)"

  # Use temporary file to avoid subshell issues with process substitution
  local rdpath_files_tmp=$(mktemp)
  find "$rdpath_dir" -type f 2>/dev/null > "$rdpath_files_tmp"

  while IFS= read -r rdpath_file; do
    # Check for interruption
    if [[ $INTERRUPTED -eq 1 ]]; then
      echo "[interrupt] Processing stopped by user"
      break
    fi

    local rel_path="${rdpath_file#$rdpath_dir/}"

    # Check for duplicate directory nesting (e.g., SPOKES/SPOKES/file.md)
    local first_dir="${rel_path%%/*}"
    if [[ "$rel_path" == "$first_dir/$first_dir/"* ]]; then
      # Duplicate detected - strip one layer
      rel_path="${rel_path#$first_dir/}"
      echo "[debug] Stripped duplicate directory: $first_dir → $rel_path" >&2
    fi

    local git_file="$git_clone_dir/$rel_path"

    # Skip if already exists
    if [[ -f "$git_file" ]]; then
      continue
    fi

    # Check if it matches prune patterns (don't add if it does)
    if matches_any_prune_pattern "$rel_path"; then
      continue
    fi

    # QDL: Check for quantum leap (recursive sandbox nesting)
    if command -v qdl_evaluate &>/dev/null; then
      if qdl_evaluate "$rel_path" 2>/dev/null; then
        ((quantum_leaps_skipped++))
        continue
      fi
    fi

    # File exists in RDPATH but not in git - add it
    mkdir -p "$(dirname "$git_file")"
    cp "$rdpath_file" "$git_file"
    ((added_to_git_count++))
    echo "  ✓ Added: $rel_path"
  done < "$rdpath_files_tmp"
  rm -f "$rdpath_files_tmp"

  # Phase 2: Add missing files from Git → RDPATH
  echo
  echo "[sync] Phase 2: Git Clone → RDPATH (adding missing files)"

  # Use temporary file to avoid subshell issues
  local git_files_tmp=$(mktemp)
  find "$git_clone_dir" -type f -not -path "$git_clone_dir/.git/*" 2>/dev/null > "$git_files_tmp"

  while IFS= read -r git_file; do
    # Check for interruption
    if [[ $INTERRUPTED -eq 1 ]]; then
      echo "[interrupt] Processing stopped by user"
      break
    fi

    local rel_path="${git_file#$git_clone_dir/}"

    # Check for duplicate directory nesting (e.g., SPOKES/SPOKES/file.md)
    local first_dir="${rel_path%%/*}"
    if [[ "$rel_path" == "$first_dir/$first_dir/"* ]]; then
      # Duplicate detected - strip one layer
      rel_path="${rel_path#$first_dir/}"
      echo "[debug] Stripped duplicate directory: $first_dir → $rel_path" >&2
    fi

    local rdpath_file="$rdpath_dir/$rel_path"

    # Skip git internals
    if [[ "$rel_path" == ".git"* ]]; then
      continue
    fi

    # Skip if already exists
    if [[ -f "$rdpath_file" ]]; then
      continue
    fi

    # QDL: Check for quantum leap (recursive sandbox nesting)
    if command -v qdl_evaluate &>/dev/null; then
      if qdl_evaluate "$rel_path" 2>/dev/null; then
        ((quantum_leaps_skipped++))
        continue
      fi
    fi

    # File exists in git but not in RDPATH - add it
    mkdir -p "$(dirname "$rdpath_file")"
    cp "$git_file" "$rdpath_file"
    ((added_to_rdpath_count++))
    echo "  ✓ Added: $rel_path"
  done < "$git_files_tmp"
  rm -f "$git_files_tmp"

  # Phase 3: Resolve conflicts for files that exist in both but differ
  echo
  echo "[sync] Phase 3: Conflict Resolution (files exist in both)"

  # Use temporary file to avoid subshell issues
  local conflict_files_tmp=$(mktemp)
  find "$git_clone_dir" -type f -not -path "$git_clone_dir/.git/*" 2>/dev/null > "$conflict_files_tmp"

  while IFS= read -r git_file; do
    # Check for interruption
    if [[ $INTERRUPTED -eq 1 ]]; then
      echo "[interrupt] Processing stopped by user"
      break
    fi

    local rel_path="${git_file#$git_clone_dir/}"
    local rdpath_file="$rdpath_dir/$rel_path"

    # Skip git internals
    if [[ "$rel_path" == ".git"* ]]; then
      continue
    fi

    # Check if RDPATH version exists
    if [[ ! -f "$rdpath_file" ]]; then
      continue
    fi

    # QDL: Check for quantum leap (recursive sandbox nesting)
    if command -v qdl_evaluate &>/dev/null; then
      if qdl_evaluate "$rel_path" 2>/dev/null; then
        ((quantum_leaps_skipped++))
        continue
      fi
    fi

    # Both exist - check if they differ (smart backup system)
    if ! files_are_identical "$git_file" "$rdpath_file"; then
      echo "  ⚠️  Conflict: $rel_path"

      # Try universal multi-way merge if sandbox exists
      if [[ -n "${SANDBOX:-}" && -f "$SANDBOX/$rel_path" ]]; then
        # Use unified quadrilate_merge (handles 2, 3, or 4 sources intelligently)
        merged_file="$git_file.merged"

        # Call unified merge with 3 sources (git, rdpath, sandbox)
        # The function will automatically select the best algorithm
        if command -v quadrilate_merge &>/dev/null; then
          quadrilate_merge "$git_file" "$rdpath_file" "$SANDBOX/$rel_path" "" "$merged_file" "auto" 2>/dev/null

          if [[ -f "$merged_file" ]] && ! grep -q "<<<<<<< " "$merged_file"; then
            # Clean merge - apply to both
            mv "$merged_file" "$git_file"
            cp "$git_file" "$rdpath_file"
            ((conflicts_resolved_count++))
            echo "      ✓ Auto-resolved using intelligent multi-way merge"
            continue
          else
            # Merge had conflicts
            rm -f "$merged_file" 2>/dev/null
          fi
        fi
      fi

      # Files diverged - create session-tracked backups
      if create_divergent_backup "$git_file" "$rdpath_file" "$SESSION_NAME" "$git_file"; then
        # Backups created successfully
        # Create conflict markers with session-tracked names
        cp "$git_file" "${git_file}.$SESSION_NAME.git"
        cp "$rdpath_file" "${git_file}.$SESSION_NAME.rdpath"
        ((conflicts_manual_count++))
        echo "      ⚠️  Manual resolution required"
        echo "         Created: ${rel_path}.$SESSION_NAME.git and ${rel_path}.$SESSION_NAME.rdpath"
      else
        # Files are identical (shouldn't reach here, but safe fallback)
        echo "      ✓ Files identical (no conflict)"
      fi
    else
      # Files are identical - no backup needed
      echo "  ✓ $rel_path (identical)"
    fi
  done < "$conflict_files_tmp"
  rm -f "$conflict_files_tmp"

  # Summary
  echo
  echo "╔════════════════════════════════════════════════════════╗"
  echo "║  Synchronization Summary                               ║"
  echo "╚════════════════════════════════════════════════════════╝"
  echo "  Files added to Git:      $added_to_git_count"
  echo "  Files added to RDPATH:   $added_to_rdpath_count"
  echo "  Conflicts auto-resolved: $conflicts_resolved_count"
  echo "  Conflicts (manual):      $conflicts_manual_count"
  if [[ $quantum_leaps_skipped -gt 0 ]]; then
    echo "  Quantum leaps skipped:   $quantum_leaps_skipped (recursive sandbox detected)"
  fi
  echo

  # Update extraction manifest
  # Ensure session directory exists before writing manifest
  mkdir -p "$SESSION_DIR/$SESSION_NAME"

  find "$git_clone_dir" -type f -not -path "$git_clone_dir/.git/*" 2>/dev/null | \
    sed "s|^$git_clone_dir/||" | sort > \
    "$SESSION_DIR/$SESSION_NAME/.extraction_manifest"

  # Return status based on conflicts
  if [[ $conflicts_manual_count -gt 0 ]]; then
    return 1  # Manual conflicts need resolution
  fi

  return 0
}

# ============================================================================
# END PHASE 7: RDPATH BIDIRECTIONAL SYNCHRONIZATION
# ============================================================================

# ============================================================================
# PHASE 8: INTELLIGENT ARGUMENT INTERPRETATION
# ============================================================================
# NOTE: Classification functions are now provided by enhanced_classification.sh
#
# Functions available from library (sourced at line 9):
#   - is_archive()                     : Detect archive files (30+ formats)
#   - is_git_url()                     : Detect Git URLs and GitHub shorthand
#   - normalize_git_url()              : Expand user/repo → full GitHub URL
#   - classify_argument()              : Single argument classifier
#   - classify_arguments_batch()       : Batch processing with smart detection
#   - display_classification_summary() : Visual results display
#   - parse_scope_tag()                : Tag-based scope parser
#
# Tag system: git:, path:, archive:, tag:, toggle:, hidden:, not-hidden:,
#             sandbox:, encrypt:
#
# Philosophy: Ready → Set → Go (orthogonal --scope and --compress)
# ============================================================================

try_merge_all_sessions() {
  echo
  echo "=========================================="
  echo "TRY MERGE ALL - MASSIVE MERGE DISCOVERY"
  echo "=========================================="
  echo

  # Get all sessions
  if [[ ! -d "$SESSION_DIR" ]]; then
    echo "[error] No sessions directory found"
    return 1
  fi

  local sessions=()
  while IFS= read -r -d '' session_file; do
    sessions+=("$session_file")
  done < <(find "$SESSION_DIR" -name "session_*.conf" -print0 2>/dev/null)

  if [ ${#sessions[@]} -lt 2 ]; then
    echo "[warn] Need at least 2 sessions to test merging"
    echo "[info] Current sessions: ${#sessions[@]}"
    return 1
  fi

  echo "[info] Found ${#sessions[@]} sessions to test"
  echo "[info] Testing all possible combinations for conflicts..."
  echo

  # Build conflict matrix
  declare -A conflict_matrix
  declare -A session_names
  local mergeable_pairs=()

  # Extract session names
  for session_file in "${sessions[@]}"; do
    local name=$(basename "$session_file" .conf | sed 's/^session_//')
    session_names["$session_file"]="$name"
  done

  # Test all pairs
  local total_tests=$(( ${#sessions[@]} * (${#sessions[@]} - 1) / 2 ))
  local current_test=0

  for ((i=0; i<${#sessions[@]}; i++)); do
    for ((j=i+1; j<${#sessions[@]}; j++)); do
      local session1="${sessions[$i]}"
      local session2="${sessions[$j]}"
      local name1="${session_names[$session1]}"
      local name2="${session_names[$session2]}"

      ((current_test++))
      echo -n "[$current_test/$total_tests] Testing $name1 ↔ $name2 ... "

      # Load session data
      local s1_clone=$(grep "^GIT_CLONE_DIR=" "$session1" | cut -d= -f2- | tr -d "'\"")
      local s2_clone=$(grep "^GIT_CLONE_DIR=" "$session2" | cut -d= -f2- | tr -d "'\"")

      # Check if clones exist
      if [[ ! -d "$s1_clone" || ! -d "$s2_clone" ]]; then
        echo "SKIP (clone missing)"
        conflict_matrix["$name1:$name2"]="missing"
        continue
      fi

      # Test for conflicts
      local conflict_count=0
      while IFS= read -r -d '' file; do
        local rel="${file#$s2_clone/}"
        local target="$s1_clone/$rel"
        if [ -f "$target" ]; then
          if ! cmp -s "$file" "$target"; then
            ((conflict_count++))
          fi
        fi
      done < <(find "$s2_clone" -type f -print0 2>/dev/null)

      if [ "$conflict_count" -eq 0 ]; then
        echo "✓ COMPATIBLE (no conflicts)"
        conflict_matrix["$name1:$name2"]="compatible"
        mergeable_pairs+=("$name1:$name2")
      else
        echo "✗ CONFLICTS ($conflict_count files)"
        conflict_matrix["$name1:$name2"]="conflicts:$conflict_count"
      fi
    done
  done

  echo
  echo "=========================================="
  echo "COMPATIBILITY MATRIX"
  echo "=========================================="
  echo

  # Display matrix
  printf "%-20s" ""
  for session_file in "${sessions[@]}"; do
    printf "%-8s" "${session_names[$session_file]}"
  done
  echo

  for ((i=0; i<${#sessions[@]}; i++)); do
    local name1="${session_names[${sessions[$i]}]}"
    printf "%-20s" "$name1"

    for ((j=0; j<${#sessions[@]}; j++)); do
      local name2="${session_names[${sessions[$j]}]}"

      if [ "$i" -eq "$j" ]; then
        printf "%-8s" "-"
      elif [ "$i" -lt "$j" ]; then
        local status="${conflict_matrix[$name1:$name2]}"
        case "$status" in
          compatible)
            printf "%-8s" "✓"
            ;;
          missing)
            printf "%-8s" "?"
            ;;
          conflicts:*)
            printf "%-8s" "✗"
            ;;
          *)
            printf "%-8s" "?"
            ;;
        esac
      else
        # Mirror the upper triangle
        local status="${conflict_matrix[$name2:$name1]}"
        case "$status" in
          compatible)
            printf "%-8s" "✓"
            ;;
          missing)
            printf "%-8s" "?"
            ;;
          conflicts:*)
            printf "%-8s" "✗"
            ;;
          *)
            printf "%-8s" "?"
            ;;
        esac
      fi
    done
    echo
  done

  echo
  echo "Legend: ✓ = Compatible  ✗ = Conflicts  ? = Cannot test"
  echo

  # Summary
  if [ ${#mergeable_pairs[@]} -eq 0 ]; then
    echo "[warn] No conflict-free pairs found"
    echo "[info] All session pairs have conflicts - manual resolution required"
    return 0
  fi

  echo "[info] Found ${#mergeable_pairs[@]} compatible pair(s):"
  for pair in "${mergeable_pairs[@]}"; do
    echo "       - $pair"
  done

  echo
  read -rp "Create 'massive_merge' session from all compatible sessions? [y/N] " create_massive
  create_massive=${create_massive,,}

  if [[ "$create_massive" != "y" && "$create_massive" != "yes" ]]; then
    echo "[info] Massive merge cancelled"
    return 0
  fi

  # Create massive merge session
  echo
  echo "[info] Creating 'massive_merge' session..."

  # Find all sessions involved in mergeable pairs
  local -A sessions_to_merge
  for pair in "${mergeable_pairs[@]}"; do
    local s1="${pair%:*}"
    local s2="${pair#*:}"
    sessions_to_merge["$s1"]=1
    sessions_to_merge["$s2"]=1
  done

  local merge_list=("${!sessions_to_merge[@]}")
  echo "[info] Sessions to merge: ${merge_list[*]}"

  # Start with first session as base
  local base_session="${merge_list[0]}"
  local base_file="$SESSION_DIR/session_${base_session}.conf"

  if [[ ! -f "$base_file" ]]; then
    echo "[error] Base session file not found: $base_file"
    return 1
  fi

  # Load base session
  echo "[info] Using '$base_session' as base..."
  local base_clone=$(grep "^GIT_CLONE_DIR=" "$base_file" | cut -d= -f2- | tr -d "'\"")
  local base_remote=$(grep "^GIT_REMOTE=" "$base_file" | cut -d= -f2- | tr -d "'\"")
  local base_patterns=$(grep "^PRUNE_PATTERNS=" "$base_file" | cut -d= -f2-)

  # Create temporary clone for massive merge
  local massive_clone=$(mktemp -d "${TMPDIR:-/tmp}/massive_merge.XXXXXX")
  echo "[info] Creating massive merge clone at: $massive_clone"

  # Copy base clone
  rsync -a "$base_clone"/ "$massive_clone"/

  # Merge each compatible session sequentially
  for ((i=1; i<${#merge_list[@]}; i++)); do
    local merge_session="${merge_list[$i]}"
    local merge_file="$SESSION_DIR/session_${merge_session}.conf"

    echo "[info] Merging session '$merge_session'..."

    local merge_clone=$(grep "^GIT_CLONE_DIR=" "$merge_file" | cut -d= -f2- | tr -d "'\"")

    if [[ ! -d "$merge_clone" ]]; then
      echo "[warn] Clone missing for '$merge_session', skipping"
      continue
    fi

    # Merge files
    rsync -a "$merge_clone"/ "$massive_clone"/
    echo "       ✓ Merged"
  done

  # Merge all prune patterns
  echo "[info] Merging prune patterns..."
  local -a all_patterns=()

  for session_name in "${merge_list[@]}"; do
    local session_file="$SESSION_DIR/session_${session_name}.conf"
    local patterns=$(grep "^PRUNE_PATTERNS=" "$session_file" | cut -d= -f2-)

    if [[ -n "$patterns" ]]; then
      eval "local -a session_patterns=$patterns"
      for pattern in "${session_patterns[@]}"; do
        # Only add if not already present
        local found=0
        for existing in "${all_patterns[@]}"; do
          if [[ "$existing" == "$pattern" ]]; then
            found=1
            break
          fi
        done
        if [[ $found -eq 0 ]]; then
          all_patterns+=("$pattern")
        fi
      done
    fi
  done

  echo "[info] Combined ${#all_patterns[@]} unique pattern(s)"

  # Create massive_merge session
  GIT_CLONE_DIR="$massive_clone"
  GIT_REMOTE="$base_remote"
  PRUNE_PATTERNS=("${all_patterns[@]}")
  SESSION_NAME="massive_merge"

  save_session "massive_merge"

  echo
  echo "[info] ✓ Massive merge session created successfully!"
  echo "[info] Session name: massive_merge"
  echo "[info] Repository clone: $massive_clone"
  echo "[info] Merged sessions: ${merge_list[*]}"
  echo "[info] Total patterns: ${#all_patterns[@]}"
  echo
  echo "[info] You can now resume 'massive_merge' session to continue workflow"
  echo "[info] Or use session manager to merge more sessions into it"
}

# ============================================================================
# ENHANCED DASHBOARD WITH AUTO-SELECTION
# ============================================================================

enhanced_dashboard() {
  echo
  echo "╔════════════════════════════════════════════════════════════════╗"
  echo "║          SANDBOX MERGE - ENHANCED DASHBOARD                    ║"
  echo "╚════════════════════════════════════════════════════════════════╝"
  echo

  # Collect all items and classify them
  declare -a dashboard_items=()
  declare -a item_types=()
  declare -a item_counts=()
  declare -a item_data=()

  local archive_count=0
  local lower_count=0  # Sessions without commitment
  local greater_count=0  # Sessions with commitment

  # Add archives from arguments
  if [[ ${#ARCHIVE_ARGS[@]} -gt 0 ]]; then
    for archive in "${ARCHIVE_ARGS[@]}"; do
      local basename_archive=$(basename "$archive")
      dashboard_items+=("archive:$basename_archive")
      item_types+=("archive")
      item_counts+=(0)
      item_data+=("$archive")
      ((archive_count++))
    done
  fi

  # Add sessions (classify as lower/greater based on PROCESSED_ARCHIVES)
  if [[ -d "$SESSION_DIR" ]]; then
    while IFS= read -r session_file; do
      [[ -f "$session_file" ]] || continue

      local session_name=$(basename "$session_file" | sed 's/^session_//' | sed 's/\.conf$//')

      # Check if session has processed archives (commitment)
      local has_commitment=0
      if grep -q "^PROCESSED_ARCHIVES=([^)]*[^)]" "$session_file" 2>/dev/null; then
        has_commitment=1
        ((greater_count++))
        dashboard_items+=("session:$session_name")
        item_types+=("greater")
        item_counts+=(0)
        item_data+=("$session_file")
      else
        ((lower_count++))
        dashboard_items+=("session:$session_name")
        item_types+=("lower")
        item_counts+=(0)
        item_data+=("$session_file")
      fi
    done < <(find "$SESSION_DIR" -name "session_*.conf" 2>/dev/null)
  fi

  # Add special items
  dashboard_items+=("quit")
  item_types+=("special")
  item_counts+=(0)
  item_data+=("")

  dashboard_items+=("new")
  item_types+=("special")
  item_counts+=(0)
  item_data+=("")

  local total_items=${#dashboard_items[@]}

  echo "[info] Dashboard Summary:"
  echo "  Archives in arguments: $archive_count"
  echo "  Sessions (with commitment): $greater_count"
  echo "  Sessions (without commitment): $lower_count"
  echo "  Total items: $total_items"
  echo

  # Run cycling tournament to find most distinctive item
  local selected_index=0
  local cycles_needed=0

  selected_index=$(run_cycling_tournament)
  cycles_needed=$?

  # Display dashboard with all items
  display_dashboard_items "$selected_index"

  # Auto-selection timing: 5s delay, then 7s to execute
  echo
  echo "[auto-select] Selection will change in 5 seconds..."
  sleep 5

  # Move selection to the winner
  display_dashboard_items "$selected_index"
  echo
  echo "[auto-select] Press Enter to continue, or wait 7s for auto-execute..."

  local user_input=""
  if read -t 7 -r user_input; then
    echo "[info] User input received"
  else
    echo "[info] Auto-executing selection..."
  fi

  # Execute the selected item
  execute_dashboard_selection "$selected_index" "$cycles_needed"
}

run_cycling_tournament() {
  # Returns selected index via exit code (0-255 max, but we'll use echo for larger values)
  # Also returns cycles_needed for session naming

  local total=${#dashboard_items[@]}

  # Edge case: No archives AND no committed sessions
  if [[ $archive_count -eq 0 && $greater_count -eq 0 ]]; then
    # Run special cycling algorithm
    local cycles=0
    local max_cycles=4  # 2x2

    while [[ $cycles -lt $max_cycles ]]; do
      for ((i=0; i<total; i++)); do
        item_counts[$i]=$((${item_counts[$i]} + 1))
      done
      ((cycles++))
    done

    # Find item with count != average
    local sum=0
    for count in "${item_counts[@]}"; do
      sum=$((sum + count))
    done
    local avg=$((sum / total))

    # Find greater alone
    local greater_alone=-1
    local greater_count_found=0
    for ((i=0; i<total; i++)); do
      if [[ ${item_counts[$i]} -gt $avg ]]; then
        greater_alone=$i
        ((greater_count_found++))
      fi
    done

    if [[ $greater_count_found -eq 1 ]]; then
      echo "$greater_alone"
      return $max_cycles
    fi

    # Find lower alone
    local lower_alone=-1
    local lower_count_found=0
    for ((i=0; i<total; i++)); do
      if [[ ${item_counts[$i]} -lt $avg ]]; then
        lower_alone=$i
        ((lower_count_found++))
      fi
    done

    if [[ $lower_count_found -eq 1 ]]; then
      echo "$lower_alone"
      return $max_cycles
    fi

    # If still not found, cycle 2 more times through lowers only
    ((max_cycles += 2))
    while [[ $cycles -lt $max_cycles ]]; do
      for ((i=0; i<total; i++)); do
        if [[ ${item_counts[$i]} -lt $avg ]]; then
          item_counts[$i]=$((${item_counts[$i]} + 1))
        fi
      done
      ((cycles++))
    done

    # Re-check for greater alone
    for ((i=0; i<total; i++)); do
      if [[ ${item_counts[$i]} -gt ${item_counts[0]} ]]; then
        echo "$i"
        return $max_cycles
      fi
    done

    # All equal - select "new" item (second to last)
    echo "$((total - 1))"
    return $max_cycles
  fi

  # Priority selection logic
  # 1. Archive in arguments (if provided)
  if [[ $archive_count -gt 0 ]]; then
    echo "0"  # First archive
    return 0
  fi

  # 2. Last session with commitment (greatest PROCESSED_ARCHIVES timestamp)
  if [[ $greater_count -gt 0 ]]; then
    local latest_index=-1
    local latest_timestamp=""

    for ((i=0; i<total; i++)); do
      if [[ "${item_types[$i]}" == "greater" ]]; then
        local session_file="${item_data[$i]}"
        local last_processed=$(grep "^PROCESSED_ARCHIVES=" "$session_file" | sed "s/PROCESSED_ARCHIVES=(//" | sed "s/)//" | tr ' ' '\n' | tail -1 | cut -d'|' -f1)

        if [[ -n "$last_processed" ]]; then
          if [[ -z "$latest_timestamp" || "$last_processed" > "$latest_timestamp" ]]; then
            latest_timestamp="$last_processed"
            latest_index=$i
          fi
        fi
      fi
    done

    if [[ $latest_index -ge 0 ]]; then
      echo "$latest_index"
      return 0
    fi
  fi

  # 3. Default session
  for ((i=0; i<total; i++)); do
    if [[ "${dashboard_items[$i]}" == "session:default" ]]; then
      echo "$i"
      return 0
    fi
  done

  # Fallback: quit
  echo "$((total - 2))"
  return 0
}

display_dashboard_items() {
  local selected_index=$1

  echo "┌──────────────────────────────────────────────────────────────┐"

  for ((i=0; i<${#dashboard_items[@]}; i++)); do
    local item="${dashboard_items[$i]}"
    local type="${item_types[$i]}"
    local marker=" "

    if [[ $i -eq $selected_index ]]; then
      marker="►"
    fi

    if [[ "$type" == "archive" ]]; then
      local archive_name=$(echo "$item" | cut -d: -f2)
      printf "│ %s [ARCHIVE]  %-45s │\n" "$marker" "$archive_name"
    elif [[ "$type" == "greater" ]]; then
      local session_name=$(echo "$item" | cut -d: -f2)
      printf "│ %s ●%-50s [committed] │\n" "$marker" "$session_name"
    elif [[ "$type" == "lower" ]]; then
      local session_name=$(echo "$item" | cut -d: -f2)
      printf "│ %s ○%-50s [active]    │\n" "$marker" "$session_name"
    elif [[ "$item" == "quit" ]]; then
      printf "│ %s %-55s │\n" "$marker" "Quit"
    elif [[ "$item" == "new" ]]; then
      printf "│ %s %-55s │\n" "$marker" "Create New Session"
    fi
  done

  echo "└──────────────────────────────────────────────────────────────┘"
}

execute_dashboard_selection() {
  local selected_index=$1
  local cycles_needed=$2

  local item="${dashboard_items[$selected_index]}"
  local type="${item_types[$selected_index]}"
  local data="${item_data[$selected_index]}"

  if [[ "$type" == "archive" ]]; then
    # Create new session with archive
    local archive_path="$data"
    local archive_basename=$(basename "$archive_path")

    # Generate automatic session name
    local session_name=$(generate_automatic_session_name "$cycles_needed")

    SESSION_NAME="$session_name"
    RESUMED=0  # Critical: Mark this as a NEW session, not resumed
    echo "[info] Creating new session '$session_name' for archive: $archive_basename"
    return 0

  elif [[ "$type" == "greater" || "$type" == "lower" ]]; then
    # Resume existing session
    local session_file="$data"
    load_session "$session_file"
    return 0

  elif [[ "$item" == "quit" ]]; then
    echo "[info] Exiting..."
    exit 0

  elif [[ "$item" == "new" ]]; then
    # Both categories equal - create new session automatically
    local session_name=$(generate_automatic_session_name "$cycles_needed")
    SESSION_NAME="$session_name"
    RESUMED=0  # Critical: Mark this as a NEW session, not resumed
    echo "[info] Creating new session '$session_name' (auto-generated from equal tournament)"
    return 0
  fi
}

generate_automatic_session_name() {
  local cycles_needed=$1

  # Format: <anon|user@server><identity>-<word>-<date>-<gen>.<div>.<ver>.resume

  local user_part="${SESSION_IDENTITY_USER}@${SESSION_IDENTITY_SERVER}"
  local identity_part="${SESSION_IDENTITY_SPECTRUM}"

  local user_word=""

  # Only ask for word if cycles > 0
  if [[ $cycles_needed -gt 0 ]]; then
    # Ask user for N-letter word
    echo
    echo "[auto-name] Session naming requires a ${cycles_needed}-letter word"
    echo "[auto-name] This word will be converted to lowercase and used as session tag"

    while true; do
      read -rp "Enter ${cycles_needed}-letter word: " user_word
      user_word=$(echo "$user_word" | tr '[:upper:]' '[:lower:]')

      if [[ ${#user_word} -eq $cycles_needed ]]; then
        break
      else
        echo "[error] Word must be exactly $cycles_needed letters (you entered ${#user_word})"
      fi
    done
  else
    # 0 cycles = immediate selection (archive or committed session)
    # Use archive basename or "auto" as word
    if [[ ${#ARCHIVE_ARGS[@]} -gt 0 ]]; then
      local archive_base=$(basename "${ARCHIVE_ARGS[0]}")
      # Extract meaningful part from archive name (remove extension and date/time stamps)
      user_word=$(echo "$archive_base" | sed 's/\.[^.]*$//' | sed 's/[_-][0-9]\{6,\}.*$//' | tr '[:upper:]' '[:lower:]' | head -c 10)
    else
      user_word="auto"
    fi
    echo
    echo "[auto-name] Auto-generated tag: '$user_word' (0 cycles, immediate selection)"
  fi

  # Generate date (mid-short format)
  local date_part=$(date '+%y%m%d')

  # Generate version (gen.div.ver)
  # Count existing sessions for generation number
  local gen_num=1
  if [[ -d "$SESSION_DIR" ]]; then
    gen_num=$(find "$SESSION_DIR" -name "session_*.conf" 2>/dev/null | wc -l)
    gen_num=$((gen_num + 1))
  fi

  local version_part="${gen_num}.1.0"

  # Combine all parts
  if [[ -n "$user_word" ]]; then
    local full_name="${user_part}${identity_part:+-}${identity_part}-${user_word}-${date_part}-${version_part}.resume"
  else
    # No word (shouldn't happen, but fallback)
    local full_name="${user_part}${identity_part:+-}${identity_part}-${date_part}-${version_part}.resume"
  fi

  echo "$full_name"
}

session_manager() {
  while true; do
    echo
    echo "=========================================="
    echo "SESSION MANAGER"
    echo "=========================================="
    echo "  1) List all sessions"
    echo "  2) Resume a session"
    echo "  3) Create new session"
    echo "  4) Merge two sessions"
    echo "  5) Delete a session"
    echo "  6) Try merge all (massive merge)"
    echo "  7) Exit to main workflow"
    echo "  8) Dashboard (enhanced auto-selection)"
    read -rp "Choice [1-8]: " sm_choice

    case "$sm_choice" in
      1)
        list_sessions || echo "[info] Create a session to get started"
        ;;

      2)
        if ! list_sessions; then
          echo "[warn] No sessions to resume"
          continue
        fi

        read -rp "Enter session name to resume: " resume_name
        local resume_file="$SESSION_DIR/session_${resume_name}.conf"

        if [[ -f "$resume_file" ]]; then
          load_session "$resume_file"
          return 0
        else
          echo "[error] Session '$resume_name' not found"
        fi
        ;;

      3)
        read -rp "Enter new session name: " new_name
        if [[ -z "$new_name" ]]; then
          echo "[error] Session name cannot be empty"
          continue
        fi

        # Check if session already exists
        local new_session_file="$SESSION_DIR/session_${new_name}.conf"
        if [[ -f "$new_session_file" ]]; then
          echo "[error] Session '$new_name' already exists"
          echo "[info] Existing sessions:"
          list_sessions
          echo
          read -rp "Choose different name or resume existing? [different/Resume] " choice
          choice=${choice:-resume}
          choice=${choice,,}

          if [[ "$choice" == "r" || "$choice" == "resume" ]]; then
            load_session "$new_session_file"
            return 0
          else
            continue  # Ask for name again
          fi
        fi

        SESSION_NAME="$new_name"
        echo "[info] New session '$new_name' will be created"
        return 0
        ;;

      4)
        merge_sessions
        ;;

      5)
        if ! list_sessions; then
          echo "[warn] No sessions to delete"
          continue
        fi

        read -rp "Enter session name to delete: " delete_name
        local delete_file="$SESSION_DIR/session_${delete_name}.conf"

        if [[ -f "$delete_file" ]]; then
          # Load to get clone dir
          local clone_to_delete
          clone_to_delete=$(grep "^GIT_CLONE_DIR=" "$delete_file" | cut -d= -f2- | tr -d "'\"")

          echo "[warn] This will delete:"
          echo "       - Session file: $delete_file"
          if [[ -n "$clone_to_delete" && -d "$clone_to_delete" ]]; then
            echo "       - Repository clone: $clone_to_delete"
          fi

          read -rp "Confirm deletion? [y/N] " confirm_delete
          confirm_delete=${confirm_delete,,}

          if [[ "$confirm_delete" == "y" || "$confirm_delete" == "yes" ]]; then
            rm -f "$delete_file"
            echo "[info] Session file deleted"

            if [[ -n "$clone_to_delete" && -d "$clone_to_delete" ]]; then
              read -rp "Also delete repository clone? [y/N] " delete_clone
              delete_clone=${delete_clone,,}
              if [[ "$delete_clone" == "y" || "$delete_clone" == "yes" ]]; then
                rm -rf "$clone_to_delete"
                echo "[info] Repository clone deleted"
              fi
            fi
          fi
        else
          echo "[error] Session '$delete_name' not found"
        fi
        ;;

      6)
        try_merge_all_sessions
        ;;

      7)
        echo "[info] Exiting session manager"
        return 1
        ;;

      8)
        enhanced_dashboard
        ;;

      *)
        echo "[error] Invalid choice"
        ;;
    esac
  done
}

merge_sessions() {
  if ! list_sessions; then
    echo "[warn] Need at least 2 sessions to merge"
    return
  fi

  echo
  echo "[info] SESSION MERGING"
  echo "[info] This will merge the contents of two repository clones"
  echo

  read -rp "Enter first session name (base): " session1_name
  read -rp "Enter second session name (merge from): " session2_name

  local session1_file="$SESSION_DIR/session_${session1_name}.conf"
  local session2_file="$SESSION_DIR/session_${session2_name}.conf"

  if [[ ! -f "$session1_file" ]]; then
    echo "[error] Session '$session1_name' not found"
    return
  fi

  if [[ ! -f "$session2_file" ]]; then
    echo "[error] Session '$session2_name' not found"
    return
  fi

  # Load session 1 (base)
  echo "[info] Loading base session: $session1_name"
  local s1_clone s1_remote s1_patterns
  s1_clone=$(grep "^GIT_CLONE_DIR=" "$session1_file" | cut -d= -f2- | tr -d "'\"")
  s1_remote=$(grep "^GIT_REMOTE=" "$session1_file" | cut -d= -f2- | tr -d "'\"")
  s1_patterns=$(grep "^PRUNE_PATTERNS=" "$session1_file" | cut -d= -f2-)

  # Load session 2 (source)
  echo "[info] Loading source session: $session2_name"
  local s2_clone s2_remote s2_patterns
  s2_clone=$(grep "^GIT_CLONE_DIR=" "$session2_file" | cut -d= -f2- | tr -d "'\"")
  s2_remote=$(grep "^GIT_REMOTE=" "$session2_file" | cut -d= -f2- | tr -d "'\"")
  s2_patterns=$(grep "^PRUNE_PATTERNS=" "$session2_file" | cut -d= -f2-)

  # Validate both clones exist
  if [[ ! -d "$s1_clone" ]]; then
    echo "[error] Session '$session1_name' clone missing: $s1_clone"
    return
  fi

  if [[ ! -d "$s2_clone" ]]; then
    echo "[error] Session '$session2_name' clone missing: $s2_clone"
    return
  fi

  echo
  echo "[info] Merge plan:"
  echo "       Base:   $s1_clone ($s1_remote)"
  echo "       Source: $s2_clone ($s2_remote)"
  echo

  if [[ "$s1_remote" != "$s2_remote" ]]; then
    echo "[warn] Different remotes detected!"
    echo "       This may cause issues if branches diverged"
  fi

  read -rp "Proceed with merge? [y/N] " merge_confirm
  merge_confirm=${merge_confirm,,}

  if [[ "$merge_confirm" != "y" && "$merge_confirm" != "yes" ]]; then
    echo "[info] Merge cancelled"
    return
  fi

  # Perform merge (using rsync like sandbox merge)
  echo "[info] Checking for conflicts between sessions..."
  local conflicts=()
  while IFS= read -r -d '' file; do
    local rel="${file#$s2_clone/}"
    local target="$s1_clone/$rel"
    if [ -f "$target" ]; then
      if ! cmp -s "$file" "$target"; then
        conflicts+=("$rel")
      fi
    fi
  done < <(find "$s2_clone" -type f -print0)

  if [ "${#conflicts[@]}" -gt 0 ]; then
    echo "[error] Conflicts detected (same path, different content):"
    for path in "${conflicts[@]}"; do
      echo "  - $path"
    done
    echo
    echo "[prompt] How to handle conflicts?"
    echo "  1) Keep base (session '$session1_name') versions"
    echo "  2) Keep source (session '$session2_name') versions"
    echo "  3) Cancel merge"
    read -rp "Choice [1-3]: " conflict_choice

    case "$conflict_choice" in
      1)
        echo "[info] Keeping base versions for conflicts"
        # Remove conflicting files from source before merge
        for path in "${conflicts[@]}"; do
          rm -f "$s2_clone/$path"
        done
        ;;
      2)
        echo "[info] Keeping source versions for conflicts"
        # Will overwrite during rsync
        ;;
      3)
        echo "[info] Merge cancelled"
        return
        ;;
      *)
        echo "[error] Invalid choice"
        return
        ;;
    esac
  fi

  echo "[info] Merging $session2_name into $session1_name..."
  rsync -a "$s2_clone"/ "$s1_clone"/

  # Merge prune patterns
  echo "[info] Merging prune patterns..."
  eval "local -a patterns1=$s1_patterns"
  eval "local -a patterns2=$s2_patterns"

  local -a merged_patterns=("${patterns1[@]}")
  for pattern in "${patterns2[@]}"; do
    # Only add if not already present
    local found=0
    for existing in "${merged_patterns[@]}"; do
      if [[ "$existing" == "$pattern" ]]; then
        found=1
        break
      fi
    done
    if [[ $found -eq 0 ]]; then
      merged_patterns+=("$pattern")
    fi
  done

  echo "[info] Merged ${#merged_patterns[@]} unique pattern(s)"

  # Update session1 with merged content
  GIT_CLONE_DIR="$s1_clone"
  GIT_REMOTE="$s1_remote"
  PRUNE_PATTERNS=("${merged_patterns[@]}")

  read -rp "Save merged result to session '$session1_name'? [Y/n] " save_merged
  save_merged=${save_merged:-y}
  save_merged=${save_merged,,}

  if [[ "$save_merged" != "n" && "$save_merged" != "no" ]]; then
    SESSION_NAME="$session1_name"
    save_session "$session1_name"
    echo "[info] Merged session saved"
  fi

  read -rp "Delete source session '$session2_name'? [y/N] " delete_source
  delete_source=${delete_source,,}

  if [[ "$delete_source" == "y" || "$delete_source" == "yes" ]]; then
    rm -f "$session2_file"
    echo "[info] Session '$session2_name' deleted"

    read -rp "Also delete source clone? [y/N] " delete_source_clone
    delete_source_clone=${delete_source_clone,,}
    if [[ "$delete_source_clone" == "y" || "$delete_source_clone" == "yes" ]]; then
      rm -rf "$s2_clone"
      echo "[info] Source clone deleted"
    fi
  fi

  echo "[info] Session merge complete!"
}

usage() {
  cat <<'USAGE'
Usage: sbmerge.sh [--init-session <identity>] <archive1> [archive2 ...]

Creates a sandbox for extraction and merges it into a private Git repository.
  - The first archive is extracted at the sandbox root.
  - Subsequent archives are extracted under SANDBOX/SPOKES/<archive-name>/.
  - The script prompts for the Git remote, detects conflicts, merges trees,
    shows a structured listing, then asks for confirmation before pushing.
  - Supports multiple named sessions with session manager.
  - Can merge two sessions together.

Options:
  --init-session <identity>  - Create session with identity (no merge if alone)
                               Identity must not have git:/path:/archive: prefix
                               No-tag arguments are kept for subsequent merge

Environment variables:
  SESSION_NAME=<name>  - Specify session name (default: "default")
  SESSION_DIR=<path>   - Sessions directory (default: ./.sbmerge_sessions)

Examples:
  # Create session only (no merge)
  ./sbmerge.sh --init-session myproject

  # Create session and merge archive
  ./sbmerge.sh --init-session myproject archive.tar.gz

  # Use environment variable (legacy)
  SESSION_NAME=myproject ./sbmerge.sh archive.tar.gz
USAGE
}

# ============================================================================
# PHASE 0: FLAG PARSING (--init-session, --scope, --hidden, --not-hidden, etc.)
# ============================================================================
# Ready→Set→Go Philosophy:
#   Ready: --initialize (prepare skeleton)
#   Set:   --scope [tag:]/path (configure WHAT)
#   Go:    --compress <MODE> (execute with temporal WHEN)

INIT_SESSION_MODE=0
INIT_SESSION_IDENTITY=""
INITIALIZE_MODE=0
COMPRESS_MODE=""
FIX_NESTING=0
FIX_EXISTING=0
LIST_SYMLAT_CHAINS=0
RESOLVE_SYMLAT_PATH=""
DEACTIVATE_SYMLAT_PATH=""
declare -a REMAINING_ARGS=()
declare -a SCOPE_ARGS=()
declare -a HIDDEN_ARGS=()
declare -a NOT_HIDDEN_ARGS=()
FORCE_AUTH_REPAIR=0

# Parse flags
while [[ $# -gt 0 ]]; do
  case "$1" in
    --init-session)
      INIT_SESSION_MODE=1
      shift

      # Identity must follow --init-session
      if [[ $# -lt 1 ]]; then
        echo "[error] --init-session requires an identity argument"
        usage
        exit 1
      fi

      # Validate identity: must not have explicit tag prefix
      candidate_identity="$1"
      if [[ "$candidate_identity" =~ ^(git|path|archive): ]]; then
        echo "[error] Identity cannot have explicit tag prefix (git:/path:/archive:)"
        echo "[error] Invalid identity: $candidate_identity"
        exit 1
      fi

      # No-tag argument: use as identity
      INIT_SESSION_IDENTITY="$candidate_identity"
      echo "[info] Session identity: $INIT_SESSION_IDENTITY"
      shift
      ;;
    --initialize|--pathway)
      # Ready phase: prepare skeleton
      INITIALIZE_MODE=1
      echo "[ready] Initialization mode enabled"
      shift
      ;;
    --scope)
      # Set phase: configure WHAT to include/exclude
      shift
      if [[ $# -lt 1 ]]; then
        echo "[error] --scope requires an argument (tag: or path)"
        exit 1
      fi
      SCOPE_ARGS+=("$1")
      echo "[set] Scope configured: $1"
      shift
      ;;
    --hidden)
      # Mark path as hidden (exclude from skeleton)
      shift
      if [[ $# -lt 1 ]]; then
        echo "[error] --hidden requires a path argument"
        exit 1
      fi
      HIDDEN_ARGS+=("$1")
      echo "[set] Marked as hidden: $1"
      shift
      ;;
    --not-hidden)
      # Mark path as not-hidden (include in skeleton)
      shift
      if [[ $# -lt 1 ]]; then
        echo "[error] --not-hidden requires a path argument"
        exit 1
      fi
      NOT_HIDDEN_ARGS+=("$1")
      echo "[set] Marked as not-hidden: $1"
      shift
      ;;
    --repair-auth)
      FORCE_AUTH_REPAIR=1
      echo "[info] Auth repair requested for this run"
      shift
      ;;
    --compress)
      # Go phase: execute with temporal window
      shift
      if [[ $# -lt 1 ]]; then
        echo "[error] --compress requires a mode argument (e.g., 56HR, 2DAY, auto)"
        exit 1
      fi
      COMPRESS_MODE="$1"
      echo "[go] Compress mode: $1"
      shift
      ;;
    --fix-nesting)
      # Fix recursive sandbox nesting (sandbox/session-*/repo-*/sandbox/...)
      FIX_NESTING=1
      echo "[fix] Nesting repair mode enabled"
      shift
      ;;
    --fix-existing)
      # Fix duplicate directory nesting (SPOKES/SPOKES/...)
      FIX_EXISTING=1
      echo "[fix] Duplicate directory repair mode enabled"
      shift
      ;;
    --list-symlat-chains)
      # List all active symlat chain mappings
      LIST_SYMLAT_CHAINS=1
      echo "[symlat] List mode enabled"
      shift
      ;;
    --resolve-symlat)
      # Resolve path using symlat chain manifest
      shift
      if [[ $# -lt 1 ]]; then
        echo "[error] --resolve-symlat requires a path argument"
        exit 1
      fi
      RESOLVE_SYMLAT_PATH="$1"
      echo "[symlat] Resolve mode: $1"
      shift
      ;;
    --deactivate-symlat)
      # Deactivate symlat chain mapping
      shift
      if [[ $# -lt 1 ]]; then
        echo "[error] --deactivate-symlat requires a path argument"
        exit 1
      fi
      DEACTIVATE_SYMLAT_PATH="$1"
      echo "[symlat] Deactivate mode: $1"
      shift
      ;;
    *)
      # Keep all other arguments for merge processing
      REMAINING_ARGS+=("$1")
      shift
      ;;
  esac
done

# Restore arguments for subsequent processing
set -- "${REMAINING_ARGS[@]}"

# Execute repair functions if requested (exit after repair)
if [[ "$FIX_NESTING" -eq 1 ]]; then
  echo "[fix] Running sandbox nesting repair..."
  fix_nested_sandboxes "${CLONE_BASE_PATH:-$(pwd)}"
  echo "[fix] ✓ Nesting repair complete"
  exit 0
fi

if [[ "$FIX_EXISTING" -eq 1 ]]; then
  echo "[fix] Running duplicate directory repair..."
  fix_duplicate_directories "${RDPATH:-$(pwd)}"
  echo "[fix] ✓ Duplicate directory repair complete"
  exit 0
fi

# Execute symlat chain operations if requested (exit after operation)
if [[ "$LIST_SYMLAT_CHAINS" -eq 1 ]]; then
  echo "[symlat] Listing active symlat chain mappings..."
  list_symlat_chain_mappings "$(pwd)/$SYMLAT_CHAIN_FILE"
  exit 0
fi

if [[ -n "$RESOLVE_SYMLAT_PATH" ]]; then
  echo "[symlat] Resolving path: $RESOLVE_SYMLAT_PATH"

  # Try external→internal resolution first
  internal_path=$(resolve_symlat_chain_external_to_internal "$RESOLVE_SYMLAT_PATH" "$(pwd)")
  if [[ -n "$internal_path" ]]; then
    echo "[symlat] ✓ Resolved (external→internal):"
    echo "[symlat]   External: $RESOLVE_SYMLAT_PATH"
    echo "[symlat]   Internal: $internal_path"
    exit 0
  fi

  # Try internal→external resolution
  external_path=$(resolve_symlat_chain_internal_to_external "$RESOLVE_SYMLAT_PATH" "$(pwd)")
  if [[ -n "$external_path" ]]; then
    echo "[symlat] ✓ Resolved (internal→external):"
    echo "[symlat]   Internal: $RESOLVE_SYMLAT_PATH"
    echo "[symlat]   External: $external_path"
    exit 0
  fi

  echo "[symlat] ✗ No mapping found for: $RESOLVE_SYMLAT_PATH"
  exit 1
fi

if [[ -n "$DEACTIVATE_SYMLAT_PATH" ]]; then
  echo "[symlat] Deactivating mapping for: $DEACTIVATE_SYMLAT_PATH"
  deactivate_symlat_chain_mapping "$DEACTIVATE_SYMLAT_PATH" "$(pwd)/$SYMLAT_CHAIN_FILE"
  exit 0
fi

# Check if we have arguments to process
if [ $# -lt 1 ] && [ "$INIT_SESSION_MODE" -eq 0 ]; then
  usage
  exit 1
fi

# If only --init-session (no merge arguments), create session and exit
if [ "$INIT_SESSION_MODE" -eq 1 ] && [ $# -eq 0 ]; then
  echo "[info] Creating session without merge (--init-session only mode)"

  # Set session name from identity
  if [[ -n "$INIT_SESSION_IDENTITY" ]]; then
    SESSION_NAME="$INIT_SESSION_IDENTITY"
    SESSION_NAME_EXPLICIT=1
  fi

  # Create minimal session
  mkdir -p "$SESSION_DIR"
  SESSION_FILE="$SESSION_DIR/session_${SESSION_NAME}.conf"

  # Initialize session variables
  SESSION_STATE="initialized"
  SESSION_IDENTITY_USER="${INIT_SESSION_IDENTITY}"
  SESSION_IDENTITY_SERVER="$(hostname)"
  SESSION_IDENTITY_SPECTRUM=""
  CLONE_PATH_MODE="tmp"
  CLONE_BASE_PATH=""
  GIT_CLONE_DIR=""
  GIT_REMOTE=""
  AUTH_MODE=""
  AUTH_REMOTE=""
  REPO_ID=""
  declare -a PROCESSED_ARCHIVES=()
  declare -a PENDING_ARCHIVES=()
  declare -a PRUNE_PATTERNS=()

  # Save session
  save_session "$SESSION_NAME"

  echo "[info] Session '$SESSION_NAME' created successfully"
  echo "[info] Session file: $SESSION_FILE"
  echo "[info] To use this session, run:"
  echo "       SESSION_NAME=$SESSION_NAME ./sbmerge.sh <archive>"
  echo "  or:  ./sbmerge.sh --init-session $SESSION_NAME <archive>"

  exit 0
fi

# If --init-session with merge arguments, set session name and continue
if [ "$INIT_SESSION_MODE" -eq 1 ] && [[ -n "$INIT_SESSION_IDENTITY" ]]; then
  SESSION_NAME="$INIT_SESSION_IDENTITY"
  SESSION_NAME_EXPLICIT=1
  echo "[info] Session name set to: $SESSION_NAME"
fi

# Check if SESSION_NAME was set via environment variable (not default)
if [[ "${SESSION_NAME}" != "default" ]] && [[ -z "${SESSION_NAME_EXPLICIT:-}" ]]; then
  # SESSION_NAME was set via environment variable
  SESSION_NAME_EXPLICIT=1
  echo "[info] Using session name from environment: $SESSION_NAME"
fi

# ============================================================================
# PHASE 8 (EARLY): CLASSIFY ARGUMENTS BEFORE SESSION SELECTION (ENHANCED)
# ============================================================================
# Enhanced classification with smart fallback chain:
#   1. Explicit prefix (git:/path:/archive:) → use directly
#   2. Archive validation → test with unzip/tar
#   3. Path exists → check if git repo/symlink/directory
#   4. Non-existent path → create alternatives/ with warning
# (Full Phase 8 processing happens later after session selection)

declare -a ARCHIVE_ARGS=()
declare -a GIT_URL_ARGS=()
declare -a PATH_ARGS=()

echo "[info] Classifying arguments with enhanced detection..."

# Use enhanced classification with smart fallback chain
classify_arguments_batch GIT_URL_ARGS ARCHIVE_ARGS PATH_ARGS "$@"

# Display classification summary
display_classification_summary GIT_URL_ARGS ARCHIVE_ARGS PATH_ARGS

# Memorize classified arguments in identity memory system
echo "[info] Memorizing arguments in identity memory..."
memorize_classified_arguments GIT_URL_ARGS ARCHIVE_ARGS PATH_ARGS

# ============================================================================
# SET PHASE: PROCESS SCOPE, HIDDEN, AND NOT-HIDDEN FLAGS
# ============================================================================

if [[ ${#SCOPE_ARGS[@]} -gt 0 ]] || [[ ${#HIDDEN_ARGS[@]} -gt 0 ]] || [[ ${#NOT_HIDDEN_ARGS[@]} -gt 0 ]]; then
  echo
  echo "[set] Processing scope configuration..."

  # Process --scope arguments
  for scope_arg in "${SCOPE_ARGS[@]}"; do
    if [[ "$scope_arg" =~ ^tag: ]]; then
      # Tag reference
      memorize_argument "scope" "$scope_arg" 0 "scope-config"
      echo "[set] Scope tag registered: $scope_arg"
    elif [[ "$scope_arg" =~ ^toggle: ]]; then
      # Toggle hidden state
      local target_path="${scope_arg#toggle:}"
      toggle_hidden_state "$target_path"
    else
      # Regular path scope
      memorize_argument "scope" "$scope_arg" 0 "scope-config"
      echo "[set] Scope path registered: $scope_arg"
    fi
  done

  # Process --hidden arguments
  for hidden_path in "${HIDDEN_ARGS[@]}"; do
    set_hidden_state "$hidden_path" 1
  done

  # Process --not-hidden arguments
  for not_hidden_path in "${NOT_HIDDEN_ARGS[@]}"; do
    set_hidden_state "$not_hidden_path" 0
  done

  echo "[set] Scope configuration complete"
fi

# Set primary Git URL if detected
if [[ ${#GIT_URL_ARGS[@]} -gt 0 && -z "${GIT_URL:-}" ]]; then
  export GIT_URL="${GIT_URL_ARGS[0]}"
  echo "[info] Primary Git repository: $GIT_URL"
fi

echo

# ============================================================================
# READY: SESSION SELECTION
# ============================================================================

# Note: trap cleanup EXIT is set after cleanup() function is defined (see line ~1540)

# Check if SESSION_NAME was explicitly set (via --init-session or environment)
if [[ -n "${SESSION_NAME_EXPLICIT:-}" ]]; then
  # Explicit session name provided - use it directly
  SESSION_FILE="$SESSION_DIR/session_${SESSION_NAME}.conf"

  if [[ -f "$SESSION_FILE" ]]; then
    echo "[info] Using explicitly specified session: $SESSION_NAME"
    load_session "$SESSION_FILE"
  else
    echo "[info] Creating new session: $SESSION_NAME"
  fi
else
  # No explicit session name - use smart session selection
  smart_session_selection
fi

# ============================================================================
# SET: ARCHIVE EXTRACTION (conditional based on session state)
# ============================================================================

extract_archive() {
  local archive="$1"
  local dest="$2"

  mkdir -p "$dest"

  # Detect format
  local ext="${archive##*.}"
  local basename="${archive%.*}"

  # Handle double extensions (tar.gz, tar.bz2, etc)
  if [[ "$basename" =~ \.tar$ ]]; then
    ext="tar.$ext"
  fi

  echo "[extract] $archive → $dest (format: $ext)"

  case "${ext,,}" in
    tar)
      tar -xf "$archive" -C "$dest"
      ;;
    tar.gz|tgz)
      tar -xzf "$archive" -C "$dest"
      ;;
    tar.bz2|tbz|tbz2)
      tar -xjf "$archive" -C "$dest"
      ;;
    tar.xz|txz)
      tar -xJf "$archive" -C "$dest"
      ;;
    tar.lz)
      tar --lzip -xf "$archive" -C "$dest" 2>/dev/null || \
        echo "[warning] lzip not available, trying generic tar"
      ;;
    tar.lzma)
      tar --lzma -xf "$archive" -C "$dest" 2>/dev/null || \
        echo "[warning] lzma not available"
      ;;
    tar.lzo)
      tar --lzop -xf "$archive" -C "$dest" 2>/dev/null || \
        echo "[warning] lzop not available"
      ;;
    tar.zst|tzst)
      tar --zstd -xf "$archive" -C "$dest" 2>/dev/null || \
        echo "[warning] zstd not available"
      ;;
    gz)
      gzip -dc "$archive" > "$dest/$(basename "${basename}")"
      ;;
    bz2)
      bzip2 -dc "$archive" > "$dest/$(basename "${basename}")"
      ;;
    xz)
      xz -dc "$archive" > "$dest/$(basename "${basename}")"
      ;;
    lz)
      lzip -dc "$archive" > "$dest/$(basename "${basename}")" 2>/dev/null || \
        echo "[error] lzip not available"
      ;;
    lzma)
      lzma -dc "$archive" > "$dest/$(basename "${basename}")" 2>/dev/null || \
        echo "[error] lzma not available"
      ;;
    zst)
      zstd -dc "$archive" > "$dest/$(basename "${basename}")" 2>/dev/null || \
        echo "[error] zstd not available"
      ;;
    Z)
      uncompress -c "$archive" > "$dest/$(basename "${basename}")" 2>/dev/null || \
        echo "[error] uncompress not available"
      ;;
    zip|apk|jar|war|ear)
      if command -v unzip &>/dev/null; then
        unzip -q "$archive" -d "$dest"
      else
        echo "[error] unzip not available"
        return 1
      fi
      ;;
    7z)
      if command -v 7z &>/dev/null; then
        7z x "$archive" -o"$dest" -y >/dev/null
      else
        echo "[error] 7z not available"
        return 1
      fi
      ;;
    rar)
      if command -v unrar &>/dev/null; then
        unrar x -y "$archive" "$dest/" >/dev/null
      else
        echo "[error] unrar not available"
        return 1
      fi
      ;;
    arj)
      if command -v arj &>/dev/null; then
        arj x -y "$archive" "$dest/" >/dev/null
      else
        echo "[error] arj not available"
        return 1
      fi
      ;;
    lha|lzh)
      if command -v lha &>/dev/null; then
        lha x "$archive" "$dest/" >/dev/null
      else
        echo "[error] lha not available"
        return 1
      fi
      ;;
    cab)
      if command -v cabextract &>/dev/null; then
        cabextract -d "$dest" "$archive" >/dev/null
      else
        echo "[error] cabextract not available"
        return 1
      fi
      ;;
    deb)
      if command -v dpkg-deb &>/dev/null; then
        dpkg-deb -x "$archive" "$dest"
      else
        echo "[error] dpkg-deb not available"
        return 1
      fi
      ;;
    rpm)
      if command -v rpm2cpio &>/dev/null && command -v cpio &>/dev/null; then
        (cd "$dest" && rpm2cpio "$archive" | cpio -id 2>/dev/null)
      else
        echo "[error] rpm2cpio or cpio not available"
        return 1
      fi
      ;;
    iso)
      echo "[warning] ISO extraction requires mounting (sudo), skipping"
      return 1
      ;;
    squashfs)
      if command -v unsquashfs &>/dev/null; then
        unsquashfs -d "$dest" "$archive" >/dev/null
      else
        echo "[error] unsquashfs not available"
        return 1
      fi
      ;;
    cpio)
      if command -v cpio &>/dev/null; then
        (cd "$dest" && cpio -id < "$archive" 2>/dev/null)
      else
        echo "[error] cpio not available"
        return 1
      fi
      ;;
    shar)
      (cd "$dest" && sh "$archive")
      ;;
    *)
      echo "[error] Unknown archive format: $ext"
      return 1
      ;;
  esac

  echo "[success] Extracted: $archive"
  return 0
}

# Decide whether to extract archives
SHOULD_EXTRACT_ARCHIVES=0

# Only extract if we have archives
if [[ ${#ARCHIVE_ARGS[@]} -eq 0 ]]; then
  echo "[info] No archives to extract (Git URL provided)"
  SHOULD_EXTRACT_ARCHIVES=0
elif [[ "$RESUMED" -eq 1 ]]; then
  # Session resumed - ask if user wants to merge new archives
  echo
  echo "[info] This is a resumed session"
  echo "[info] Current repository: $GIT_CLONE_DIR"
  echo "[info] Provided archives: ${#ARCHIVE_ARGS[@]} file(s)"
  echo
  read -rp "Do you want to merge these new archives into the existing session? [Y/n] " merge_archives
  merge_archives=${merge_archives:-y}
  merge_archives=${merge_archives,,}

  if [[ "$merge_archives" == "y" || "$merge_archives" == "yes" ]]; then
    echo "[info] Will extract and merge new archives"
    SHOULD_EXTRACT_ARCHIVES=1
  else
    echo "[info] Skipping archive extraction - working with existing repository only"
    SHOULD_EXTRACT_ARCHIVES=0
  fi
else
  # New session with archives - extract them
  echo "[info] Will extract ${#ARCHIVE_ARGS[@]} archive(s)"
  SHOULD_EXTRACT_ARCHIVES=1
fi

# Create sandbox (always needed for temporary workspace)
SANDBOX=$(mktemp -d "${TMPDIR:-/tmp}/sandbox_extract.XXXXXX")
SPOKES_DIR="$SANDBOX/SPOKES"
mkdir -p "$SPOKES_DIR"

echo "[info] Sandbox created at: $SANDBOX"

# Extract archives only if needed
if [[ "$SHOULD_EXTRACT_ARCHIVES" -eq 1 && ${#ARCHIVE_ARGS[@]} -gt 0 ]]; then
  first_archive="${ARCHIVE_ARGS[0]}"
  echo "[info] Extracting $first_archive into sandbox root..."
  extract_archive "$first_archive" "$SANDBOX"

  # Process remaining archives
  idx=1
  for ((i=1; i<${#ARCHIVE_ARGS[@]}; i++)); do
    archive="${ARCHIVE_ARGS[$i]}"
    slug=$(basename "$archive")

    if [ "$idx" -eq 1 ]; then
      # Second archive: extract directly into SPOKES root
      target="$SPOKES_DIR"
      echo "[info] Extracting $archive into $target (primary SPOKES payload)..."
    else
      # Subsequent archives: isolate under SPOKES/<archive-name>/
      target="$SPOKES_DIR/$slug"
      echo "[info] Extracting $archive into $target..."
    fi

    extract_archive "$archive" "$target"
    idx=$((idx + 1))
  done

  echo "[info] Sandbox tree:"
  if command -v tree >/dev/null 2>&1; then
    tree -a "$SANDBOX"
  else
    find "$SANDBOX" -print
  fi
else
  echo "[info] Archive extraction skipped (working with existing repository)"
fi

# ============================================================================
# INTERRUPT HANDLER SETUP (applies to all sessions)
# ============================================================================

handle_interrupt() {
  # Set interrupt flag to stop processing loops
  INTERRUPTED=1

  echo
  echo
  echo "[interrupt] Ctrl+C detected"

  # Auto-save: On interrupt (preserve work)
  local auto_saved=0
  if [[ -n "${SESSION_NAME:-}" && "${SESSION_MODIFIED:-0}" -eq 1 ]]; then
    echo "[session] Auto-saving: preserving work on interrupt"
    save_session
    auto_saved=1
  fi

  echo
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "  Interrupt Menu"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo
  echo "  [Enter]  Open Session Manager"
  echo "  [s]      Fast save and continue workflow"
  echo "  [r]      Fast resume -> workflow (skip menu)"
  echo "  [q]      Quit immediately"
  echo
  if [[ $auto_saved -eq 1 ]]; then
    echo "[info] Session already auto-saved"
  fi
  echo

  local choice=""

  # Wait indefinitely for user choice (no timeout, no auto-quit)
  while true; do
    # Read one character in silent mode
    if read -n 1 -s choice 2>/dev/null; then
      if [[ "$choice" == "" || "$choice" == $'\n' ]]; then
        # Enter pressed - open session manager
        echo "[info] Opening Session Manager..."
        if session_manager; then
          echo "[info] Resuming workflow..."
          INTERRUPTED=0  # Reset interrupt flag
          return 0
        else
          echo "[info] Exiting..."
          exit 0
        fi
      elif [[ "$choice" == "s" || "$choice" == "S" ]]; then
        # 's' pressed - fast save and continue
        echo "[info] Fast save..."
        if [[ $auto_saved -eq 0 ]]; then
          if [[ -n "${SESSION_NAME:-}" ]]; then
            save_session
            echo "[info] Session saved successfully"
          else
            echo "[warn] No active session to save"
          fi
        else
          echo "[info] Already saved, continuing workflow"
        fi
        INTERRUPTED=0  # Reset interrupt flag
        return 0
      elif [[ "$choice" == "r" || "$choice" == "R" ]]; then
        # 'r' pressed - fast resume to workflow (skip menu)
        echo "[info] Fast resume -> workflow..."
        # If not auto-saved yet, save now
        if [[ $auto_saved -eq 0 && -n "${SESSION_NAME:-}" && "${SESSION_MODIFIED:-0}" -eq 1 ]]; then
          save_session
          echo "[info] Session saved"
        fi
        echo "[info] Continuing workflow (menu skipped)"
        INTERRUPTED=0  # Reset interrupt flag
        return 0
      elif [[ "$choice" == "q" || "$choice" == "Q" ]]; then
        # 'q' pressed - quit immediately
        echo "[info] Quitting immediately..."
        exit 0
      else
        # Invalid key - show brief warning and continue waiting
        printf "\r[warn] Invalid key. Use Enter/s/r/q only.%50s\r" " "
        sleep 0.3
        printf "\r%70s\r" " "  # Clear the warning line
        # Loop continues, waiting for valid input
      fi
    fi
  done
}

# Set up interrupt trap (active for both new and resumed sessions)
trap handle_interrupt SIGINT
echo "[DEBUG] CTRL+C interrupt handler configured" >&2

# ============================================================================
# CLONE SETUP (skipped if resuming session)
# ============================================================================
echo "[DEBUG] CLONE SETUP section - RESUMED=$RESUMED"
if [[ "$RESUMED" -eq 0 ]]; then
echo "[DEBUG] RESUMED=0, entering authentication setup"

read -rp "Enter private git remote (ssh/https) to push the sandbox to (e.g. 4liod/4liod): " GIT_REMOTE || {
  echo "[error] Failed to read git remote (stdin closed or redirected)"
  echo "[error] This script requires interactive input"
  exit 1
}
GIT_REMOTE=${GIT_REMOTE:-}
if [ -z "$GIT_REMOTE" ]; then
  echo "[error] No Git remote provided."
  exit 1
fi

# Basic sanitize (trim)
GIT_REMOTE="${GIT_REMOTE#"${GIT_REMOTE%%[![:space:]]*}"}"
GIT_REMOTE="${GIT_REMOTE%"${GIT_REMOTE##*[![:space:]]}"}"

sanitize_remote() {
  local remote="$1"
  remote="${remote#"${remote%%[![:space:]]*}"}"
  remote="${remote%"${remote##*[![:space:]]}"}"
  printf '%s\n' "$remote"
}

to_ssh_remote() {
  local remote
  remote="$(sanitize_remote "$1")"
  if [[ "$remote" =~ ^git@ ]]; then
    printf '%s\n' "$remote"
  elif [[ "$remote" =~ ^https://github.com/(.+)\.git$ ]]; then
    printf 'git@github.com:%s.git\n' "${BASH_REMATCH[1]}"
  elif [[ "$remote" == */* && "$remote" != *"://"* && "$remote" != *":"* ]]; then
    printf 'git@github.com:%s.git\n' "$remote"
  else
    printf '%s\n' "$remote"
  fi
}

to_https_remote() {
  local remote
  remote="$(sanitize_remote "$1")"
  if [[ "$remote" =~ ^https:// ]]; then
    printf '%s\n' "$remote"
  elif [[ "$remote" =~ ^git@github.com:(.+)\.git$ ]]; then
    printf 'https://github.com/%s.git\n' "${BASH_REMATCH[1]}"
  elif [[ "$remote" == */* && "$remote" != *"://"* && "$remote" != *":"* ]]; then
    printf 'https://github.com/%s.git\n' "$remote"
  else
    printf '%s\n' "$remote"
  fi
}

fix_ssh_key_permissions(){
  local ssh_dir="$HOME/.ssh"
  [ -d "$ssh_dir" ] || return
  local dir_perm
  dir_perm=$(stat -c %a "$ssh_dir" 2>/dev/null || echo 700)
  if [ "$dir_perm" -gt 700 ]; then
    chmod 700 "$ssh_dir"
    echo "[info] Adjusted permissions on $ssh_dir to 700"
  fi
  local key perm
  for key in "$ssh_dir"/id_*; do
    [ -f "$key" ] || continue
    perm=$(stat -c %a "$key" 2>/dev/null || echo 600)
    if [ "$perm" -gt 600 ]; then
      chmod 600 "$key"
      echo "[info] Adjusted permissions on $key to 600"
    fi
  done
}

fix_ssh_key_permissions

fallback_clone_with_key() {
  local remote="$1"
  local tmp_key="$SANDBOX/.deploy_key"
  local persist_path=""

  echo "[info] SSH fallback: you can provide an existing deploy key or let me generate a sandbox-scoped one."

  read -rp "Provide existing deploy key file? [y/N] " provide_key
  provide_key=${provide_key,,}
  if [[ "$provide_key" == "y" || "$provide_key" == "yes" ]]; then
    read -rp "Paste deploy key path (or leave empty to paste key contents manually): " KEY_PATH
    if [ -n "$KEY_PATH" ] && [ -f "$KEY_PATH" ]; then
      cp "$KEY_PATH" "$tmp_key"
    else
      echo "[info] Paste the PRIVATE key below (end with Ctrl-D):"
      cat > "$tmp_key"
    fi
  else
    echo "[warn] Generate a temporary SSH key for admin approval?"
    read -rp "Generate key? [y/N] " gen_key
    gen_key=${gen_key,,}
    if [[ "$gen_key" == "y" || "$gen_key" == "yes" ]]; then
      tmp_key="$SANDBOX/.sandbox_deploy_key"
      ssh-keygen -t ed25519 -f "$tmp_key" -N "" -C "sandbox@$(hostname)" >/dev/null
      chmod 600 "$tmp_key"
      echo "[info] Public key generated. Provide this key to a GitHub admin:" >&2
      echo "------------------------------------------------------------" >&2
      cat "$tmp_key.pub" >&2
      echo "------------------------------------------------------------" >&2

      # Try to copy to clipboard
      if command -v xclip &>/dev/null; then
        cat "$tmp_key.pub" | xclip -selection clipboard 2>/dev/null && \
          echo "[info] ✓ Public key copied to clipboard!" >&2 || \
          echo "[info] Key file: ${tmp_key}.pub" >&2
      elif command -v pbcopy &>/dev/null; then
        cat "$tmp_key.pub" | pbcopy 2>/dev/null && \
          echo "[info] ✓ Public key copied to clipboard!" >&2 || \
          echo "[info] Key file: ${tmp_key}.pub" >&2
      else
        echo "[info] Clipboard not available (install 'xclip' for auto-copy)" >&2
        echo "[info] Key file: ${tmp_key}.pub" >&2
        echo "[info] Copy command: cat ${tmp_key}.pub" >&2
      fi

      read -rp "Press Enter after the key has been approved and added..." _

      # Offer to persist the private key for future sessions (explicit consent)
      local default_persist="$HOME/.ssh/$(basename "$remote" .git)_sandbox_deploy"
      echo "[info] If this key is now an approved deploy key, you may keep it for future runs."
      read -rp "Persist this private key for reuse? [y/N] " persist_choice
      persist_choice=${persist_choice,,}
      if [[ "$persist_choice" == "y" || "$persist_choice" == "yes" ]]; then
        read -rp "Path to save private key [$default_persist]: " persist_path
        persist_path=${persist_path:-$default_persist}
        mkdir -p "$(dirname "$persist_path")"
        cp "$tmp_key" "$persist_path"
        chmod 600 "$persist_path"
        echo "[info] Saved persistent key to: $persist_path"
        echo "[info] Next time, choose 'Use specific SSH private key file' and provide this path."
      fi
    else
      echo "[error] No key provided; cannot continue."
      return 1
    fi
  fi

  chmod 600 "$tmp_key"
  export GIT_SSH_COMMAND="ssh -i $tmp_key -o IdentitiesOnly=yes"
  echo "[info] Retrying clone with provided/generated key..."
  if git clone "$remote" "$GIT_CLONE_DIR"; then
    # Clean only sandbox copies; do NOT touch persist_path
    rm -f "$tmp_key" "$tmp_key.pub" 2>/dev/null || true
    unset GIT_SSH_COMMAND
    return 0
  fi

  rm -f "$tmp_key" "$tmp_key.pub" 2>/dev/null || true
  unset GIT_SSH_COMMAND
  echo "[error] Clone failed even with provided/generated key."
  return 1
}

AUTH_MODE=""
AUTH_REMOTE=""
AUTH_TMP_KEY=""
AUTH_ASKPASS=""
AUTH_STATE="none"
LEGACY_AUTH_SESSION=0
AUTH_SELECTION_DONE=0

cleanup_auth() {
  # Wipe only auth-related temp artifacts and env
  if [[ -n "${AUTH_TMP_KEY:-}" && -f "$AUTH_TMP_KEY" ]]; then
    rm -f "$AUTH_TMP_KEY" "$AUTH_TMP_KEY.pub" 2>/dev/null || true
  fi
  if [[ -n "${AUTH_ASKPASS:-}" && -f "$AUTH_ASKPASS" ]]; then
    rm -f "$AUTH_ASKPASS" 2>/dev/null || true
  fi
  unset GIT_SSH_COMMAND GIT_ASKPASS GIT_TERMINAL_PROMPT GIT_SANDBOX_USER GIT_SANDBOX_PAT
  AUTH_STATE="none"
}

cleanup() {
  local ans

  cleanup_auth

  # ========================================================================
  # SESSION STATE MANAGEMENT
  # ========================================================================

  # If session was resumed but modified and NOT saved, ask about reversion
  if [[ "$RESUMED" -eq 1 && "$SESSION_MODIFIED" -eq 1 && -n "${ORIGINAL_SESSION_FILE:-}" && -f "$ORIGINAL_SESSION_FILE" ]]; then
    echo
    echo "[warn] Session '${SESSION_NAME}' was modified but not saved!"
    echo "[warn] Changes include: new files merged, patterns added, etc."
    echo
    read -rp "Revert session to original state (before this run)? [y/N] " ans || true
    ans=${ans,,}

    if [[ "$ans" == "y" || "$ans" == "yes" ]]; then
      # Restore original session
      if [[ -n "${SESSION_FILE:-}" && -f "$ORIGINAL_SESSION_FILE" ]]; then
        mv "$ORIGINAL_SESSION_FILE" "$SESSION_FILE"
        echo "[info] Session reverted to original state"
        echo "[info] Repository clone remains at: $GIT_CLONE_DIR"
        echo "[info] You can manually clean up or rerun script to resume"
      fi
    else
      echo "[info] Keeping modified session state"
      # Ask if user wants to save the modifications
      read -rp "Save current modifications to session? [y/N] " save_ans || true
      save_ans=${save_ans,,}
      if [[ "$save_ans" == "y" || "$save_ans" == "yes" ]]; then
        save_session
        echo "[info] Session saved with modifications"
      else
        # Remove backup but keep current state
        rm -f "$ORIGINAL_SESSION_FILE" 2>/dev/null || true
      fi
    fi
  elif [[ -n "${ORIGINAL_SESSION_FILE:-}" && -f "$ORIGINAL_SESSION_FILE" ]]; then
    # Session was not modified or was saved, just clean up backup
    rm -f "$ORIGINAL_SESSION_FILE" 2>/dev/null || true
  fi

  # ========================================================================
  # SANDBOX CLEANUP
  # ========================================================================

  if [[ -n "${SANDBOX:-}" && -d "$SANDBOX" ]]; then
    echo
    echo "[info] Sandbox directory remains: $SANDBOX"
    read -rp "Delete sandbox directory? [Y/n] " ans || true
    ans=${ans,,}
    if [[ "$ans" == "n" || "$ans" == "no" ]]; then
      echo "[info] Keeping sandbox directory."
    else
      rm -rf "$SANDBOX"
      echo "[info] Sandbox directory deleted."
    fi
  fi

  # ========================================================================
  # REPOSITORY CLONE CLEANUP
  # ========================================================================

  if [[ -n "${GIT_CLONE_DIR:-}" && -d "$GIT_CLONE_DIR" ]]; then
    if [[ "${KEEP_REPO:-0}" -eq 1 ]]; then
      # Check if other sessions reference this clone
      local other_sessions_count=0
      if [[ -d "$SESSION_DIR" ]]; then
        other_sessions_count=$(grep -l "GIT_CLONE_DIR='$GIT_CLONE_DIR'" "$SESSION_DIR"/session_*.conf 2>/dev/null | wc -l || echo 0)
      fi

      if [[ "$other_sessions_count" -gt 1 ]]; then
        echo "[info] Keeping repository clone: $GIT_CLONE_DIR"
        echo "[info] (Referenced by $other_sessions_count session(s))"
      elif [[ "$other_sessions_count" -eq 1 ]]; then
        echo "[info] Keeping repository clone: $GIT_CLONE_DIR"
        echo "[info] (Referenced by session '${SESSION_NAME}')"
      else
        echo "[info] Keeping repository clone: $GIT_CLONE_DIR"
      fi
    else
      # Not keeping repo (new session that was never saved)
      echo
      echo "[warn] Repository clone was created but session not saved"
      read -rp "Delete repository clone? [Y/n] " ans || true
      ans=${ans,,}
      if [[ "$ans" == "n" || "$ans" == "no" ]]; then
        echo "[info] Keeping repository clone: $GIT_CLONE_DIR"
        echo "[warn] This clone is not tracked by any session"
      else
        rm -rf "$GIT_CLONE_DIR"
        echo "[info] Temporary repository clone deleted: $GIT_CLONE_DIR"
      fi
    fi
  fi
}

# Set EXIT trap now that cleanup() is defined
trap cleanup EXIT

setup_ssh_key_auth() {
  local context="${1:-this git operation}"

  AUTH_TMP_KEY="$SANDBOX/.deploy_key"
  local key_provided=0
  local max_retries=3
  local retry_count=0

  echo "[info] Provide SSH private key for ${context}."

  while [[ $key_provided -eq 0 && $retry_count -lt $max_retries ]]; do
    read -rp "Path to SSH private key (leave empty to paste key contents, 'exit' to cancel): " AUTH_KEY_PATH || {
      echo "[error] Failed to read input (stdin closed or redirected)"
      echo "[error] Cannot continue with authentication setup"
      exit 1
    }

    if [[ "$AUTH_KEY_PATH" == "exit" || "$AUTH_KEY_PATH" == "quit" ]]; then
      echo "[info] Authentication setup cancelled by user."
      exit 1
    fi

    if [[ -n "$AUTH_KEY_PATH" ]]; then
      if [[ ! -f "$AUTH_KEY_PATH" ]]; then
        ((retry_count++))
        echo "[error] Key file not found: $AUTH_KEY_PATH"
        if [[ $retry_count -lt $max_retries ]]; then
          echo "[info] Please try again ($retry_count/$max_retries attempts used)."
        fi
      else
        if ! cp "$AUTH_KEY_PATH" "$AUTH_TMP_KEY" 2>/dev/null; then
          echo "[error] Failed to copy key file: $AUTH_KEY_PATH"
          exit 1
        fi
        if ! chmod 600 "$AUTH_TMP_KEY"; then
          echo "[error] Failed to set permissions on temporary key file"
          exit 1
        fi
        key_provided=1
      fi
    else
      break
    fi
  done

  if [[ $key_provided -eq 0 ]]; then
    echo "[info] Paste the PRIVATE key block below,"
    echo "       including the -----BEGIN ...----- and -----END ...----- lines."
    echo "       Press Ctrl-D when done."
    cat > "$AUTH_TMP_KEY"

    tr -d '\r' < "$AUTH_TMP_KEY" > "${AUTH_TMP_KEY}.clean" || {
      echo "[error] Failed to normalize pasted key."
      rm -f "$AUTH_TMP_KEY"
      exit 1
    }
    awk 'NF || keep {keep=1; print}' "${AUTH_TMP_KEY}.clean" | tac | awk 'NF || keep {keep=1; print}' | tac > "$AUTH_TMP_KEY"
    rm -f "${AUTH_TMP_KEY}.clean"

    if ! grep -q "BEGIN OPENSSH PRIVATE KEY" "$AUTH_TMP_KEY" \
       && ! grep -q "BEGIN RSA PRIVATE KEY" "$AUTH_TMP_KEY" \
       && ! grep -q "BEGIN EC PRIVATE KEY" "$AUTH_TMP_KEY"; then
      echo "[error] Pasted content does not look like a valid private key block."
      rm -f "$AUTH_TMP_KEY"
      exit 1
    fi

    chmod 600 "$AUTH_TMP_KEY"
  fi

  export GIT_SSH_COMMAND="ssh -i $AUTH_TMP_KEY -o IdentitiesOnly=yes"
  AUTH_STATE="ready"
  echo "[info] SSH key authentication configured for ${context}"
}

setup_https_pat_auth() {
  local context="${1:-this git operation}"

  read -rp "GitHub username: " GIT_SANDBOX_USER
  read -rsp "GitHub Personal Access Token (input hidden): " GIT_SANDBOX_PAT
  echo

  AUTH_ASKPASS="$SANDBOX/.git_askpass_sandbox.sh"
  cat > "$AUTH_ASKPASS" <<'EOF'
#!/usr/bin/env bash
case "$1" in
  *username*) printf '%s\n' "${GIT_SANDBOX_USER:-}";;
  *Password*) printf '%s\n' "${GIT_SANDBOX_PAT:-}";;
  *) exit 1;;
esac
EOF
  chmod 700 "$AUTH_ASKPASS"
  export GIT_ASKPASS="$AUTH_ASKPASS"
  export GIT_TERMINAL_PROMPT=0
  AUTH_STATE="ready"
  echo "[info] HTTPS authentication configured for ${context}"
}

ensure_auth_ready() {
  local context="${1:-git operation}"

  if [[ -z "${AUTH_MODE:-}" || "${AUTH_STATE:-none}" == "ready" ]]; then
    return 0
  fi

  case "$AUTH_MODE" in
    ssh-key)
      setup_ssh_key_auth "$context"
      ;;
    https-pat)
      setup_https_pat_auth "$context"
      ;;
    ssh-default|ssh-temp|auto)
      AUTH_STATE="ready"
      ;;
    *)
      echo "[warn] Unknown authentication mode: ${AUTH_MODE}"
      AUTH_STATE="ready"
      ;;
  esac
}

# ============================================================================
# INTERRUPT HANDLER (Ctrl+C) - MOVED EARLIER
# ============================================================================
# The handle_interrupt() function and trap have been moved to before the
# CLONE SETUP block so they work for both new and resumed sessions.
# See lines 3957-4042 for the actual implementation.
# ============================================================================

# ============================================================================
# PHASE 8: INTELLIGENT ARGUMENT PROCESSING
# ============================================================================
# Process command-line arguments to detect archives, Git URLs, and paths

# Arrays to track detected arguments
declare -a ARCHIVES_TO_EXTRACT=()
declare -a GIT_REPOS_TO_CLONE=()
declare -a PATHS_TO_ADD=()
declare -a UNKNOWN_ARGS=()

echo
echo "╔════════════════════════════════════════════════════════╗"
echo "║  Phase 8: Intelligent Argument Interpretation          ║"
echo "╚════════════════════════════════════════════════════════╝"
echo

# Process all positional arguments
for arg in "$@"; do
  # Skip flags
  if [[ "$arg" == --* ]]; then
    continue
  fi

  # Classify argument (no 'local' at script top level)
  arg_type=$(classify_argument "$arg")

  # Strip prefix if present
  clean_arg="$arg"
  if [[ "$arg" =~ ^path: ]]; then
    clean_arg="${arg#path:}"
  elif [[ "$arg" =~ ^git: ]]; then
    clean_arg="${arg#git:}"
  fi

  case "$arg_type" in
    archive)
      ARCHIVES_TO_EXTRACT+=("$clean_arg")
      echo "[detected] 📦 Archive: $clean_arg"
      ;;
    git)
      normalized_url=$(normalize_git_url "$clean_arg")
      GIT_REPOS_TO_CLONE+=("$normalized_url")
      if [[ "$arg" =~ ^git: ]]; then
        echo "[detected] 🌳 Git repository (explicit): $normalized_url"
      else
        echo "[detected] 🌳 Git repository: $normalized_url"
      fi
      ;;
    path)
      PATHS_TO_ADD+=("$clean_arg")
      echo "[detected] 📁 Directory path: $clean_arg"
      ;;
    relative_path)
      # Relative path = merge child directory into parent repo
      echo "[detected] 📂 Relative path (merge into parent): $clean_arg"
      # Store as-is for later processing
      UNKNOWN_ARGS+=("relative:$clean_arg")
      ;;
    potential_path)
      echo "[detected] ❓ Potential path (not yet created): $clean_arg"
      UNKNOWN_ARGS+=("$clean_arg")
      ;;
    file|unknown)
      echo "[detected] ❓ Unknown argument: $clean_arg"
      UNKNOWN_ARGS+=("$clean_arg")
      ;;
  esac
done

# Summary
echo
if [[ ${#ARCHIVES_TO_EXTRACT[@]} -gt 0 || ${#GIT_REPOS_TO_CLONE[@]} -gt 0 || ${#PATHS_TO_ADD[@]} -gt 0 ]]; then
  echo "[summary] Detected:"
  [[ ${#ARCHIVES_TO_EXTRACT[@]} -gt 0 ]] && echo "  - ${#ARCHIVES_TO_EXTRACT[@]} archive(s) to extract"
  [[ ${#GIT_REPOS_TO_CLONE[@]} -gt 0 ]] && echo "  - ${#GIT_REPOS_TO_CLONE[@]} Git repositor(ies) to clone"
  [[ ${#PATHS_TO_ADD[@]} -gt 0 ]] && echo "  - ${#PATHS_TO_ADD[@]} path(s) to add to bashrc"
  [[ ${#UNKNOWN_ARGS[@]} -gt 0 ]] && echo "  - ${#UNKNOWN_ARGS[@]} unknown argument(s)"
  echo
fi

# Process detected paths: Add to bashrc if requested
if [[ ${#PATHS_TO_ADD[@]} -gt 0 ]]; then
  echo "[info] Found ${#PATHS_TO_ADD[@]} director(ies) to add to PATH"
  echo

  for path_to_add in "${PATHS_TO_ADD[@]}"; do
    echo "[path] Processing: $path_to_add"

    read -rp "Add '$path_to_add' to PATH in bashrc? [Y/n] " add_path_choice
    add_path_choice=${add_path_choice:-y}
    add_path_choice=${add_path_choice,,}

    if [[ "$add_path_choice" == "y" || "$add_path_choice" == "yes" ]]; then
      read -rp "Add at start (higher priority) or end of PATH? [start/End] " position_choice
      position_choice=${position_choice:-end}
      position_choice=${position_choice,,}

      # Use bashrc_manager.3src to add path
      script_dir=$(dirname "$(realpath "${BASH_SOURCE[0]}")")
      if [[ -f "$script_dir/bashrc_manager.3src" ]]; then
        bash "$script_dir/bashrc_manager.3src" add-path "$path_to_add" "$position_choice"
      else
        echo "[error] bashrc_manager.3src not found at: $script_dir"
        echo "[info] PATH not modified"
      fi
    else
      echo "[info] Skipping PATH addition for: $path_to_add"
    fi
    echo
  done
fi

# Process detected archives: Extract to SANDBOX
if [[ ${#ARCHIVES_TO_EXTRACT[@]} -gt 0 ]]; then
  echo "[info] Found ${#ARCHIVES_TO_EXTRACT[@]} archive(s) to extract"
  echo

  for archive in "${ARCHIVES_TO_EXTRACT[@]}"; do
    echo "[archive] Extracting: $archive"

    # Create extraction directory
    archive_name=$(basename "$archive" | sed 's/\.[^.]*$//')
    extract_dir="/tmp/sandbox_extract_${archive_name}_$$"

    if extract_archive "$archive" "$extract_dir"; then
      echo "[success] Archive extracted to: $extract_dir"
      echo "[info] This directory will be merged into the Git repository"
      PENDING_ARCHIVES+=("$extract_dir")
    else
      echo "[error] Failed to extract: $archive"
    fi
    echo
  done
fi

# Process detected Git repositories
if [[ ${#GIT_REPOS_TO_CLONE[@]} -gt 0 ]]; then
  echo "[info] Found ${#GIT_REPOS_TO_CLONE[@]} Git repositor(ies)"
  echo "[info] These will be processed by the main workflow"
  echo

  # Set the first detected Git repo as the primary GIT_URL if not already set
  if [[ -z "${GIT_URL:-}" && ${#GIT_REPOS_TO_CLONE[@]} -gt 0 ]]; then
    export GIT_URL="${GIT_REPOS_TO_CLONE[0]}"
    echo "[info] Primary Git repository: $GIT_URL"
    echo
  fi
fi

echo "[Phase 8] Argument processing complete"
echo

# Update ARCHIVE_ARGS to use Phase 8 classified archives
# This replaces the old ARCHIVE_ARGS=("$@") which included non-archives
ARCHIVE_ARGS=("${ARCHIVES_TO_EXTRACT[@]}")

if [[ ${#ARCHIVE_ARGS[@]} -gt 0 ]]; then
  echo "[info] Archives for extraction: ${#ARCHIVE_ARGS[@]}"
  for archive in "${ARCHIVE_ARGS[@]}"; do
    echo "  - $archive"
  done
  echo
fi

# ============================================================================
# END PHASE 8: INTELLIGENT ARGUMENT PROCESSING
# ============================================================================

# ============================================================================
# GO: AUTHENTICATION & CLONE SETUP
# ============================================================================

# If session was resumed, handle authentication restoration
if [[ "$RESUMED" -eq 1 ]]; then
    # ========================================================================
    # RESTORE AUTHENTICATION FOR RESUMED SESSION
    # ========================================================================
    echo
    echo "[info] Restoring authentication from session..."

    if [[ -n "${AUTH_MODE:-}" && -n "${AUTH_REMOTE:-}" ]]; then
        echo "[info] Previous session used: $AUTH_MODE authentication"
        echo "[info] Remote: ${AUTH_REMOTE}"
        echo

        read -rp "Use the same authentication method? [Y/n] " use_saved_auth
        use_saved_auth=${use_saved_auth:-y}
        use_saved_auth=${use_saved_auth,,}

        if [[ "$use_saved_auth" == "y" || "$use_saved_auth" == "yes" ]]; then
            case "$AUTH_MODE" in
                ssh-default|ssh-temp|auto)
                    echo "[info] Using existing configuration for upcoming git operations."
                    AUTH_STATE="ready"
                    ;;
                ssh-key|https-pat)
                    echo "[info] Authentication details will be requested when Git contacts: ${AUTH_REMOTE}"
                    AUTH_STATE="pending"
                    ;;
                *)
                    echo "[warn] Unknown authentication mode recorded: $AUTH_MODE"
                    echo "[warn] You will be prompted for a new authentication method."
                    AUTH_MODE=""
                    AUTH_REMOTE=""
                    ;;
            esac
        else
            echo "[info] You can choose a different authentication method later"
            # Clear auth mode so it will be prompted later
            AUTH_MODE=""
            AUTH_REMOTE=""
        fi
    else
        echo "[info] No authentication information in session"
        echo "[info] You will be prompted for authentication when needed"
    fi

    # ========================================================================
    # REPO UPDATE CHECK (for resumed sessions)
    # ========================================================================
    echo
    read -rp "Check repository status with remote now? [y/N] " remote_check
    remote_check=${remote_check,,}

    if [[ "$remote_check" == "y" || "$remote_check" == "yes" ]]; then
      echo "[info] Checking repository status..."

      ensure_auth_ready "git fetch"
      (
        cd "$GIT_CLONE_DIR"
        current_branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "unknown")
        last_commit=$(git log -1 --format="%h - %s (%cr)" 2>/dev/null || echo "unknown")
        echo "[info] Current branch: $current_branch"
        echo "[info] Last commit: $last_commit"

        # Fetch to check if updates are available
        echo "[info] Checking for remote updates..."
        if git fetch origin 2>/dev/null; then
          local_hash=$(git rev-parse HEAD 2>/dev/null || echo "")
          remote_hash=$(git rev-parse origin/"$current_branch" 2>/dev/null || echo "")

          if [[ -n "$local_hash" && -n "$remote_hash" ]]; then
            if [[ "$local_hash" == "$remote_hash" ]]; then
              echo "[info] Repository is up-to-date with remote"
            else
              commits_behind=$(git rev-list --count HEAD..origin/"$current_branch" 2>/dev/null || echo "?")
              commits_ahead=$(git rev-list --count origin/"$current_branch"..HEAD 2>/dev/null || echo "?")
              echo "[info] Remote status: $commits_behind commit(s) behind, $commits_ahead ahead"
            fi
          fi
        else
          echo "[warn] Could not fetch from remote (network issue or auth problem)"
        fi
      )

      echo
      read -rp "Pull latest changes from remote before merging new sandbox? [Y/n] " pull_choice
      pull_choice=${pull_choice:-y}  # Default to 'y' if empty
      pull_choice=${pull_choice,,}

      if [[ "$pull_choice" != "n" && "$pull_choice" != "no" ]]; then
        echo "[info] Pulling latest changes from remote..."

        ensure_auth_ready "git pull"
        if (cd "$GIT_CLONE_DIR" && git pull); then
          echo "[info] Repository updated successfully"
          SESSION_MODIFIED=1  # Mark session as modified after pull
          (
            cd "$GIT_CLONE_DIR"
            new_commit=$(git log -1 --format="%h - %s (%cr)" 2>/dev/null || echo "unknown")
            echo "[info] Now at: $new_commit"
          )
        else
          echo "[warn] Git pull failed or had conflicts"
          echo "[warn] You may need to resolve conflicts manually in: $GIT_CLONE_DIR"
          read -rp "Continue anyway? [y/N] " continue_choice
          continue_choice=${continue_choice,,}
          if [[ "$continue_choice" != "y" && "$continue_choice" != "yes" ]]; then
            echo "[info] Aborting. Repository remains at: $GIT_CLONE_DIR"
            exit 1
          fi
        fi
      else
        echo "[info] Skipping git pull, using existing repository state"
      fi
    else
      echo "[info] Skipping remote status check for now."
    fi
    # ========================================================================
    # END REPO UPDATE CHECK
    # ========================================================================
fi

choose_auth_and_prepare_remote(){
  local input_remote="$1"

  echo
  echo "[info] Choose authentication method for this run:"
  echo "  1) Use existing SSH keys / agent (~/.ssh)"
  echo "  2) Use specific SSH private key file"
  echo "  3) Use HTTPS with Personal Access Token (no token stored in git config)"
  echo "  4) Generate sandbox-scoped SSH deploy key (admin approval required)"
  echo "  5) Auto: SSH → HTTPS → deploy-key helper"
  read -rp "Choice [1-5, default 5]: " auth_choice
  auth_choice=${auth_choice:-5}

  case "$auth_choice" in
    1)
      AUTH_MODE="ssh-default"
      AUTH_REMOTE="$(to_ssh_remote "$input_remote")"
      AUTH_STATE="ready"
      ;;
    2)
      AUTH_MODE="ssh-key"
      AUTH_REMOTE="$(to_ssh_remote "$input_remote")"
      setup_ssh_key_auth "initial clone"
      ;;
    3)
      AUTH_MODE="https-pat"
      AUTH_REMOTE="$(to_https_remote "$input_remote")"
      setup_https_pat_auth "initial clone"
      ;;
    4)
      AUTH_MODE="ssh-temp"
      AUTH_REMOTE="$(to_ssh_remote "$input_remote")"
      AUTH_STATE="ready"
      ;;
    *)
      AUTH_MODE="auto"
      AUTH_REMOTE="$input_remote"
      AUTH_STATE="ready"
      ;;
  esac
}

run_auth_selection() {
  echo "[DEBUG] About to call choose_auth_and_prepare_remote"
  choose_auth_and_prepare_remote "$GIT_REMOTE"
  echo "[DEBUG] Returned from choose_auth_and_prepare_remote"
  AUTH_SELECTION_DONE=1
  LEGACY_AUTH_SESSION=0
}

if [[ "$RESUMED" -eq 1 && "$LEGACY_AUTH_SESSION" -eq 1 ]]; then
  echo
  echo "[warn] Session '$SESSION_NAME' was created before the upgraded auth workflow."
  echo "[warn] Remote operations may fail until credentials are re-linked."
  read -rp "Repair session authentication metadata now? [Y/n] " repair_choice
  repair_choice=${repair_choice:-y}
  repair_choice=${repair_choice,,}

  if [[ "$repair_choice" == "y" || "$repair_choice" == "yes" ]]; then
    echo "[info] Re-establishing authentication for legacy session..."
    run_auth_selection
    LEGACY_AUTH_SESSION=0
    AUTH_STATE="ready"
    if [[ -n "${SESSION_FILE:-}" ]]; then
      save_session
      echo "[info] Session authentication metadata updated and saved."
    fi
  else
    echo "[warn] Skipping repair; you can rerun authentication later if needed."
  fi
fi

if [[ "$AUTH_SELECTION_DONE" -eq 0 ]]; then
  need_auth_selection=0
  if [[ "$RESUMED" -eq 0 ]]; then
    need_auth_selection=1
  elif [[ -z "${AUTH_MODE:-}" || -z "${AUTH_REMOTE:-}" || "$AUTH_STATE" == "legacy" ]]; then
    need_auth_selection=1
  fi

  if [[ "$need_auth_selection" -eq 1 ]]; then
    run_auth_selection
  else
    echo "[info] Reusing saved authentication mode '$AUTH_MODE' for remote ${AUTH_REMOTE:-<unknown>}"
  fi
fi

# Verify authentication setup completed successfully
echo "[DEBUG] Checking AUTH_MODE='${AUTH_MODE:-<not set>}' AUTH_REMOTE='${AUTH_REMOTE:-<not set>}'"
if [[ -z "${AUTH_MODE:-}" || -z "${AUTH_REMOTE:-}" ]]; then
  echo "[error] Authentication setup failed - AUTH_MODE or AUTH_REMOTE not set" >&2
  echo "[error] AUTH_MODE='${AUTH_MODE:-}' AUTH_REMOTE='${AUTH_REMOTE:-}'" >&2
  exit 1
fi
echo "[DEBUG] Authentication variables validated successfully"

# ============================================================================
# PATH SELECTION & REPOSITORY REGISTRY INTEGRATION
# ============================================================================

# Initialize repository registry
echo "[DEBUG] Initializing repository registry..."
registry_init

# Path selection interface (only if not resumed)
if [[ "$RESUMED" -eq 0 ]]; then
  select_clone_path
fi

# Generate or use existing clone directory
echo "[DEBUG] Creating GIT_CLONE_DIR..."
if [[ "$CLONE_PATH_MODE" == "tmp" ]]; then
  # Traditional /tmp behavior
  GIT_CLONE_DIR=$(mktemp -d "${TMPDIR:-/tmp}/sandbox_repo.XXXXXX")
else
  # Structured path using RDPATH or custom base
  GIT_CLONE_DIR=$(generate_clone_path "$SESSION_NAME" "$CLONE_BASE_PATH" "$CLONE_PATH_MODE")
fi

if [[ -z "$GIT_CLONE_DIR" || ! -d "$GIT_CLONE_DIR" ]]; then
  echo "[error] Failed to create clone directory" >&2
  exit 1
fi
echo "[DEBUG] GIT_CLONE_DIR created: $GIT_CLONE_DIR"

# NOTE: We don't mark as managed yet - that happens AFTER successful git clone
# This prevents git clone from failing due to non-empty directory (marker file)
# See POST-CLONE section after git clone completes

# Add to repository registry
REPO_ID="${SESSION_NAME}-$(basename "$GIT_CLONE_DIR")"
registry_add_repo "$REPO_ID" "$GIT_REMOTE" "$GIT_CLONE_DIR" "$SESSION_NAME"

# ============================================================================
# END PATH SELECTION & REPOSITORY REGISTRY INTEGRATION
# ============================================================================

# Auto-save: Authentication configured (incremental save)
# NOTE: Must happen AFTER GIT_CLONE_DIR is created, as save_session validates it exists
if [[ "$RESUMED" -eq 0 ]]; then
  echo "[session] Auto-saving: authentication configured"
  echo "[DEBUG] About to call save_session"
  save_session
  echo "[DEBUG] save_session completed"
fi

echo "[info] Using auth mode '$AUTH_MODE'"
echo "[info] Remote: $AUTH_REMOTE"

# Safety check for live directory before cloning
# Check the actual clone directory, not its parent (CLONE_BASE_PATH)
# Pass PATH_SOURCE to distinguish between menu-selected and arg-provided paths
safety_check_before_merge "$GIT_CLONE_DIR" "$SESSION_NAME" "ready" "$PATH_SOURCE"

# Check if directory already has content (handle resume/stale directory cases)
SKIP_CLONE=0
if [[ -d "$GIT_CLONE_DIR/.git" ]]; then
  # Directory has a git repository
  if [[ "$RESUMED" -eq 1 ]]; then
    echo "[info] Resumed session detected - using existing repository"
    echo "[info] Repository: $GIT_CLONE_DIR"
    SKIP_CLONE=1
  else
    # New session but .git exists (stale from previous run?)
    echo "[warn] Target directory already contains a git repository: $GIT_CLONE_DIR"
    echo "[warn] This may be from a previous run"

    read -rp "Reuse existing repository? [Y/n] " reuse_choice
    reuse_choice=${reuse_choice:-y}
    reuse_choice=${reuse_choice,,}

    if [[ "$reuse_choice" =~ ^[Yy] ]]; then
      echo "[info] Reusing existing repository"
      SKIP_CLONE=1
    else
      echo "[warn] Will clean and re-clone..."
      rm -rf "${GIT_CLONE_DIR:?}"
      # Don't create directory or marker yet - let git clone create it fresh
    fi
  fi
elif [[ -n "$(ls -A "$GIT_CLONE_DIR" 2>/dev/null)" ]]; then
  # Directory is not empty but no .git (corrupted/incomplete clone?)
  echo "[warn] Target directory is not empty but missing .git: $GIT_CLONE_DIR"
  echo "[warn] Directory may be from an incomplete/failed clone"

  if [[ -f "$GIT_CLONE_DIR/.sbmerge_managed" ]]; then
    read -rp "Clean directory and re-clone? [Y/n] " clean_choice
    clean_choice=${clean_choice:-y}
    clean_choice=${clean_choice,,}

    if [[ "$clean_choice" =~ ^[Yy] ]]; then
      echo "[info] Cleaning directory..."
      rm -rf "${GIT_CLONE_DIR:?}"
      # Don't create directory or marker yet - let git clone create it fresh
    else
      echo "[error] Cannot proceed with non-empty directory"
      exit 1
    fi
  else
    echo "[error] Directory not managed by sbmerge - cannot clean safely"
    exit 1
  fi
fi

# Only perform git clone if SKIP_CLONE is false
if [[ "$SKIP_CLONE" -eq 0 ]]; then
  echo "[info] Cloning into $GIT_CLONE_DIR ..."

  case "$AUTH_MODE" in
  ssh-default|ssh-key|https-pat)
    # Pre-flight check so we fail early if creds are wrong
    echo "[info] Verifying authentication..."
    ensure_auth_ready "git ls-remote"
    echo "[DEBUG] Running: git ls-remote \"$AUTH_REMOTE\" HEAD"
    echo "[DEBUG] GIT_SSH_COMMAND='${GIT_SSH_COMMAND:-<not set>}'"
    if ! git ls-remote "$AUTH_REMOTE" HEAD >/dev/null 2>&1; then
      echo "[error] Authentication / remote check failed for $AUTH_REMOTE" >&2
      echo "[error] This could mean:" >&2
      echo "[error]   - SSH key doesn't have access to the repository" >&2
      echo "[error]   - Repository doesn't exist" >&2
      echo "[error]   - Network connectivity issues" >&2
      if [[ "$AUTH_MODE" == "ssh-key" && -n "${GIT_SSH_COMMAND:-}" ]]; then
        echo "[error] SSH command: $GIT_SSH_COMMAND" >&2
      fi
      echo "[DEBUG] git ls-remote failed, exiting with error"
      exit 1
    fi
    echo "[info] Authentication verified successfully"
    echo "[DEBUG] git ls-remote succeeded"

    # Auto-save: Before git clone (before long-running operation)
    if [[ "$RESUMED" -eq 0 ]]; then
      echo "[session] Auto-saving: before git clone"
      save_session
    fi

    git clone "$AUTH_REMOTE" "$GIT_CLONE_DIR"
    ;;
  ssh-temp)
    # Directly use the sandbox key helper with the normalized SSH remote
    if ! fallback_clone_with_key "$AUTH_REMOTE"; then
      echo "[error] Clone failed with sandbox deploy key."
      exit 1
    fi
    ;;
  auto)
    # 1) Try SSH from normalized form
    SSH_REMOTE="$(to_ssh_remote "$AUTH_REMOTE")"
    if git clone "$SSH_REMOTE" "$GIT_CLONE_DIR"; then
      :
    else
      # 2) Try HTTPS from normalized form
      HTTPS_REMOTE="$(to_https_remote "$AUTH_REMOTE")"
      echo "[warn] SSH clone failed, trying $HTTPS_REMOTE"
      if git clone "$HTTPS_REMOTE" "$GIT_CLONE_DIR"; then
        :
      else
        # 3) Interactive helper (deploy key / temp key)
        echo "[warn] SSH and HTTPS both failed; invoking deploy key helper..."
        if ! fallback_clone_with_key "$SSH_REMOTE"; then
          echo "[error] Clone failed after all methods."
          exit 1
        fi
      fi
    fi
    ;;
  esac

  # ============================================================================
  # POST-CLONE: Mark directory as managed
  # ============================================================================
  # After successful git clone, add managed directory marker
  if [[ -d "$GIT_CLONE_DIR/.git" ]]; then
    echo "[info] Clone successful - marking directory as managed"
    create_managed_directory "$GIT_CLONE_DIR" "$SESSION_NAME"
  else
    echo "[error] Clone appears to have failed - .git directory not found"
    exit 1
  fi

  # ============================================================================
  # END OF CLONE SETUP (when SKIP_CLONE=0)
  # ============================================================================
fi

# ============================================================================
# END OF RESUMED=0 BLOCK (Close authentication/clone setup conditional)
# ============================================================================
fi

# Initialize SKIP_CLONE for resumed sessions
if [[ "$RESUMED" -eq 1 ]]; then
  # Check if repository actually exists
  if [[ -d "$GIT_CLONE_DIR/.git" ]]; then
    SKIP_CLONE=1
    echo "[DEBUG] RESUMED=1 and repository exists, setting SKIP_CLONE=1 (using existing repository)" >&2
  else
    SKIP_CLONE=0
    echo "[DEBUG] RESUMED=1 but repository missing, setting SKIP_CLONE=0 (will attempt clone)" >&2
    echo "[warn] Expected repository not found: $GIT_CLONE_DIR/.git" >&2
    echo "[warn] Will attempt to clone repository..." >&2
  fi
fi

echo "[DEBUG] After CLONE SETUP block - RESUMED=$RESUMED, SKIP_CLONE=${SKIP_CLONE:-unset}, about to check workflow trigger" >&2

# ============================================================================
# RESUMED SESSION WORKFLOW TRIGGER
# ============================================================================
# When resuming a session, provide workflow options for what to do next
if [[ "$RESUMED" -eq 1 ]]; then

  # Pre-trap for Session Resumed menu (CTRL+C abstraction layer)
  # First CTRL+C: Display help message and re-show menu
  # Second CTRL+C: Call main interrupt handler (SIGTERM menu)
  local menu_interrupt_count=0

  handle_menu_interrupt() {
    ((menu_interrupt_count++))
    echo

    if [[ $menu_interrupt_count -eq 1 ]]; then
      echo "[info] Press CTRL+C again to exit to interrupt menu, or choose an option below"
      return  # Continue showing menu
    else
      # Second CTRL+C - delegate to main interrupt handler
      menu_interrupt_count=0  # Reset for next time
      handle_interrupt  # Calls main SIGTERM menu
      return
    fi
  }

  # Install menu-specific CTRL+C trap
  trap handle_menu_interrupt SIGINT

  # Loop to handle interrupts and re-display menu
  while true; do
    # Reset interrupt count when menu re-displays
    menu_interrupt_count=0

    echo
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  Session Resumed - Choose Workflow"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo
    echo "[info] Session '$SESSION_NAME' loaded successfully"
    echo "[info] Repository: $GIT_CLONE_DIR"
    echo "[info] Remote: ${GIT_REMOTE:-not set}"

    # Show what archives were extracted (if any)
    if [[ ${#ARCHIVE_ARGS[@]} -gt 0 ]]; then
      echo "[info] Archives extracted: ${#ARCHIVE_ARGS[@]} file(s)"
    fi

    echo
    echo "What would you like to do?"
    echo "  1) Continue to merge workflow (merge archives/paths into repository)"
    echo "  2) Review current repository state"
    echo "  3) Open session manager"
    echo "  4) Repair/reconfigure authentication"
    echo "  5) Exit (save session)"
    echo

    # Read with explicit handling of interrupts
    workflow_choice=""
    if read -rp "Choice [1-5, default 1]: " workflow_choice; then
      # Read succeeded (no interrupt during read)
      workflow_choice=${workflow_choice:-1}

      case "$workflow_choice" in
        1)
          echo "[info] Continuing to merge workflow..."
          echo
          break  # Exit loop, continue to merge
          ;;
        2)
          echo "[info] Repository state:"
          echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
          cd "$GIT_CLONE_DIR" || exit 1
          echo
          echo "Git status:"
          git status
          echo
          echo "Recent commits (last 10):"
          git log --oneline -10
          echo
          echo "Branch information:"
          git branch -vv
          echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
          echo
          read -rp "Press Enter to exit..." dummy
          exit 0
          ;;
        3)
          echo "[info] Opening session manager..."
          session_manager
          exit $?
          ;;
        4)
          echo "[info] Re-establishing authentication for session..."
          echo
          run_auth_selection

          # Save updated auth metadata
          if [[ -n "${SESSION_FILE:-}" ]]; then
            save_session
            echo "[info] ✓ Session authentication metadata updated and saved."
          fi

          echo
          read -rp "Press Enter to return to menu..." dummy
          continue  # Re-display menu
          ;;
        5)
          echo "[info] Saving and exiting session..."
          save_session
          echo "[info] Session saved: $SESSION_NAME"
          exit 0
          ;;
        *)
          echo "[warn] Invalid choice: $workflow_choice"
          echo "[info] Defaulting to merge workflow..."
          echo
          break  # Exit loop, continue to merge
          ;;
      esac
    else
      # Read was interrupted or failed
      # After interrupt handler returns, loop will re-display menu
      echo "[info] Menu interrupted - re-displaying choices..." >&2
      continue  # Re-display menu
    fi
  done

  # Restore original interrupt handler after exiting menu
  trap handle_interrupt SIGINT
fi
# ============================================================================
# END RESUMED SESSION WORKFLOW TRIGGER
# ============================================================================

# If repository is missing for resumed session, attempt to clone now
if [[ "$RESUMED" -eq 1 && "$SKIP_CLONE" -eq 0 ]]; then
  echo "[info] Repository missing for resumed session - attempting to clone..."
  echo "[info] Remote: ${AUTH_REMOTE:-${GIT_REMOTE}}"
  echo "[info] Target: $GIT_CLONE_DIR"

  # Ensure target directory is clean
  if [[ -e "$GIT_CLONE_DIR" ]]; then
    echo "[info] Cleaning incomplete clone directory..."
    rm -rf "$GIT_CLONE_DIR"
  fi

  mkdir -p "$GIT_CLONE_DIR"

  # Use saved authentication from session
  if [[ -n "${AUTH_REMOTE:-}" ]]; then
    echo "[info] Using saved authentication: $AUTH_MODE"
    if git clone "$AUTH_REMOTE" "$GIT_CLONE_DIR"; then
      echo "[info] Clone successful!"
      # Mark as managed directory
      create_managed_directory "$GIT_CLONE_DIR" "$SESSION_NAME"
      SKIP_CLONE=1
    else
      echo "[error] Clone failed for resumed session"
      echo "[error] You may need to start a new session with fresh authentication"
      exit 1
    fi
  else
    echo "[error] No authentication info saved in session"
    echo "[error] Please start a new session to set up authentication"
    exit 1
  fi
fi

# If we skipped clone (resumed session or reused existing), just verify repo exists
if [[ "$SKIP_CLONE" -eq 1 ]]; then
  if [[ ! -d "$GIT_CLONE_DIR/.git" ]]; then
    echo "[error] Expected existing repository but .git directory not found"
    echo "[error] Directory: $GIT_CLONE_DIR"
    exit 1
  fi
  echo "[info] Using existing repository clone"
fi

# ============================================================================
# FILE METADATA FORMATTING FOR CONFLICT DISPLAY
# ============================================================================

format_file_metadata() {
  local file_path="$1"
  local source_label="$2"  # "sandbox" or "repo"
  local base_dir="$3"      # Base directory where file is located

  local full_path="$base_dir/$file_path"

  # Get file size (bytes and human-readable)
  local size_bytes=""
  local size_human=""
  if [[ -f "$full_path" ]]; then
    if [[ "$(uname)" == "Darwin" ]]; then
      size_bytes=$(stat -f%z "$full_path" 2>/dev/null || echo "0")
    else
      size_bytes=$(stat -c%s "$full_path" 2>/dev/null || echo "0")
    fi

    # Human-readable size
    if [[ $size_bytes -lt 1024 ]]; then
      size_human="${size_bytes}B"
    elif [[ $size_bytes -lt 1048576 ]]; then
      size_human="$(awk "BEGIN {printf \"%.1f\", $size_bytes/1024}")K"
    elif [[ $size_bytes -lt 1073741824 ]]; then
      size_human="$(awk "BEGIN {printf \"%.1f\", $size_bytes/1048576}")M"
    else
      size_human="$(awk "BEGIN {printf \"%.1f\", $size_bytes/1073741824}")G"
    fi
  else
    size_bytes="0"
    size_human="0B"
  fi

  # Get modification date (mid-short format: "13 November 2025 14:23")
  local mod_date=""
  if [[ -f "$full_path" ]]; then
    if [[ "$(uname)" == "Darwin" ]]; then
      mod_date=$(stat -f%Sm -t "%d %B %Y %H:%M" "$full_path" 2>/dev/null || echo "unknown date")
    else
      mod_date=$(stat -c%y "$full_path" 2>/dev/null | awk '{print $1, $2}' | xargs -I {} date -d {} "+%d %B %Y %H:%M" 2>/dev/null || echo "unknown date")
    fi
  else
    mod_date="unknown date"
  fi

  # Format base directory name (extract last component or show full path in brackets)
  local dir_display
  if [[ "$source_label" == "sandbox" ]]; then
    dir_display="[$(basename "$base_dir")]"
  else
    dir_display="[$(basename "$base_dir")]"
  fi

  # Output format: "  sandbox: 1.2M (1231230b) - 13 November 2025 14:23 [/tmp/sandbox_extract.QAtno2]"
  printf "      %-8s %6s (%sb) - %s %s\n" "$source_label:" "$size_human" "$size_bytes" "$mod_date" "$dir_display"
}

echo "[info] Checking for conflicts between sandbox and repository..."
conflicts=()
while IFS= read -r -d '' file; do
  rel="${file#$SANDBOX/}"
  target="$GIT_CLONE_DIR/$rel"
  if [ -f "$target" ]; then
    if ! cmp -s "$file" "$target"; then
      conflicts+=("$rel")
    fi
  fi
done < <(find "$SANDBOX" -type f -print0)

if [ "${#conflicts[@]}" -gt 0 ]; then
  echo "[error] Conflicts detected (same path, different content):"
  echo ""

  for path in "${conflicts[@]}"; do
    # Get SB classifications (if manifests exist)
    sandbox_class=$(classify_file "$path" "conflict" "$SANDBOX" 2>/dev/null || echo "")
    repo_class=$(get_classification "$path" "$GIT_CLONE_DIR" "${SESSION_IDENTITY_USER}@${SESSION_IDENTITY_SERVER}" 2>/dev/null || echo "")

    # Default to auto-classification if not in manifest
    if [[ -z "$sandbox_class" ]]; then
      sandbox_class="SBATA"  # New/modified files default to pending archival
    fi
    if [[ -z "$repo_class" ]]; then
      repo_class="SBAIA"  # Existing repo files default to already archived
    fi

    # Display conflict with classifications
    echo "  - $path [$sandbox_class vs $repo_class]"

    # Show file metadata (sizes, dates, directories)
    format_file_metadata "$path" "sandbox" "$SANDBOX"
    format_file_metadata "$path" "repo" "$GIT_CLONE_DIR"

    # Show SB classification resolution hint
    resolution_hint=$(get_resolution_hint "$path" "$sandbox_class" "$repo_class" 2>/dev/null || echo "")
    if [[ -n "$resolution_hint" ]]; then
      echo "      $resolution_hint"
    fi

    # Add note for SBATA files
    if [[ "$sandbox_class" == "SBATA" || "$repo_class" == "SBATA" ]]; then
      echo "      → Note: Archive SBATA files before overwriting (use: ./smcompress.sh --sb-cycle)"
    fi

    echo ""
  done

  echo "[prompt] How do you want to handle these conflicts?"
  echo "  1) Keep repository versions for ALL conflicts"
  echo "  2) Keep sandbox/archive versions for ALL conflicts"
  echo "  3) Quit now and save session (reuse clone next time, with a fresh sandbox)"
  read -rp "Choice [1-3]: " conflict_choice

  case "$conflict_choice" in
    1)
      echo "[info] Keeping repository versions for all conflicting paths."
      # Remove conflicting files from sandbox so rsync won't overwrite them
      for path in "${conflicts[@]}"; do
        if [[ -f "$SANDBOX/$path" ]]; then
          rm -f "$SANDBOX/$path"
          echo "  [skip] $path (kept repo version)"
        fi
      done
      ;;

    2)
      echo "[info] Overwriting repository with sandbox versions for all conflicts."
      for path in "${conflicts[@]}"; do
        if [[ -f "$SANDBOX/$path" ]]; then
          mkdir -p "$(dirname "$GIT_CLONE_DIR/$path")"
          cp -f "$SANDBOX/$path" "$GIT_CLONE_DIR/$path"
          echo "  [ok] $path <- sandbox"
        else
          echo "  [warn] Missing in sandbox: $SANDBOX/$path (repo kept)"
        fi
      done
      ;;

    3)
      echo "[info] Saving session and exiting. The repository clone will be reused."
      save_session
      echo "[info] Next run:"
      echo "       - will reuse: $GIT_CLONE_DIR"
      echo "       - will extract new archives into a fresh sandbox from the arguments you pass."
      exit 1
      ;;

    *)
      echo "[error] Invalid choice."
      exit 1
      ;;
  esac
fi

# Only merge sandbox if archives were extracted or user explicitly requested merge
if [[ "$SHOULD_EXTRACT_ARCHIVES" -eq 1 ]]; then
  echo "[info] Merging sandbox into repository..."
  rsync -a "$SANDBOX"/ "$GIT_CLONE_DIR"/
  SESSION_MODIFIED=1  # Mark session as modified after merge

  echo "[info] Repository tree after merge:"
  if command -v tree >/dev/null 2>&1; then
    (cd "$GIT_CLONE_DIR" && tree -a)
  else
    (cd "$GIT_CLONE_DIR" && find . -print)
  fi
else
  echo "[info] Skipping sandbox merge (no archives extracted)"
  echo "[info] Working with existing repository only"
fi

# ============================================================================
# PHASE 7: RDPATH BIDIRECTIONAL SYNCHRONIZATION (INTEGRATION POINT)
# ============================================================================
# Sync changes bidirectionally between Git clone and RDPATH
if [[ -n "${CLONE_BASE_PATH:-}" && "$CLONE_PATH_MODE" != "tmp" ]]; then
  echo
  echo "╔════════════════════════════════════════════════════════╗"
  echo "║  RDPATH Bidirectional Sync Available                   ║"
  echo "╚════════════════════════════════════════════════════════╝"
  echo
  echo "[info] RDPATH detected: $CLONE_BASE_PATH"
  echo "[info] Repository: $GIT_CLONE_DIR"
  echo
  echo "Bidirectional sync will:"
  echo "  • Add missing files from RDPATH → Git"
  echo "  • Add missing files from Git → RDPATH"
  echo "  • Auto-merge simple conflicts"
  echo "  • Prompt for manual conflict resolution"
  echo
  read -rp "Proceed with RDPATH bidirectional sync? [y/N] " sync_confirm
  sync_confirm=${sync_confirm:-n}
  sync_confirm=${sync_confirm,,}

  if [[ "$sync_confirm" == "y" || "$sync_confirm" == "yes" ]]; then
    if ! sync_rdpath_bidirectional "$GIT_CLONE_DIR" "$CLONE_BASE_PATH"; then
    # Manual conflicts detected - offer interactive resolution
    # Loop to allow returning to menu after showing list
    while true; do
      echo
      echo "╔════════════════════════════════════════════════════════╗"
      echo "║  ⚠️  Manual Conflict Resolution Required              ║"
      echo "╚════════════════════════════════════════════════════════╝"
      echo
      echo "Conflicts have been detected and marked with .git and .rdpath suffixes."
      echo
      echo "Options:"
      echo "  [1] Open conflict files in editor (default)"
      echo "  [2] Show conflict file list"
      echo "  [3] Continue without resolving (conflicts remain)"
      echo
      read -rp "Choice [1-3]: " conflict_choice
      conflict_choice=${conflict_choice:-1}

      case "$conflict_choice" in
      1)
        # Find all .git/.rdpath conflict pairs and open in editor
        echo "[info] Opening conflict files in editor..."
        editor="${EDITOR:-vim}"

        # Find all .git files (conflict markers) - use temp file to avoid subshell
        conflict_list_tmp=$(mktemp)
        find "$GIT_CLONE_DIR" -name "*.git" -type f 2>/dev/null > "$conflict_list_tmp"

        while IFS= read -r git_conflict; do
          base_file="${git_conflict%.git}"
          rdpath_conflict="${base_file}.rdpath"

          # Get file metadata for comparison
          git_size=$(stat -c%s "$git_conflict" 2>/dev/null || stat -f%z "$git_conflict" 2>/dev/null || echo "?")
          rdpath_size=$(stat -c%s "$rdpath_conflict" 2>/dev/null || stat -f%z "$rdpath_conflict" 2>/dev/null || echo "?")
          git_date=$(stat -c%y "$git_conflict" 2>/dev/null | cut -d. -f1 || stat -f%Sm "$git_conflict" 2>/dev/null || echo "?")
          rdpath_date=$(stat -c%y "$rdpath_conflict" 2>/dev/null | cut -d. -f1 || stat -f%Sm "$rdpath_conflict" 2>/dev/null || echo "?")

          # Format sizes for readability
          if [[ "$git_size" =~ ^[0-9]+$ ]]; then
            if [[ $git_size -lt 1024 ]]; then
              git_size_display="${git_size}B"
            elif [[ $git_size -lt 1048576 ]]; then
              git_size_display="$(( git_size / 1024 ))KB"
            else
              git_size_display="$(( git_size / 1048576 ))MB"
            fi
          else
            git_size_display="?"
          fi

          if [[ "$rdpath_size" =~ ^[0-9]+$ ]]; then
            if [[ $rdpath_size -lt 1024 ]]; then
              rdpath_size_display="${rdpath_size}B"
            elif [[ $rdpath_size -lt 1048576 ]]; then
              rdpath_size_display="$(( rdpath_size / 1024 ))KB"
            else
              rdpath_size_display="$(( rdpath_size / 1048576 ))MB"
            fi
          else
            rdpath_size_display="?"
          fi

          # Resolution loop - allow viewing and re-deciding
          while true; do
            echo
            echo "╔═════════════════════════════════════════════════════╗"
            echo "║  Conflict Detected: $(basename "$base_file")"
            echo "╚═════════════════════════════════════════════════════╝"
            echo
            echo "Two versions of this file exist:"
            echo
            printf "  Git version:     %s\n" "$git_conflict"
            printf "    Size: %-10s  Modified: %s\n" "$git_size_display" "$git_date"
            echo
            printf "  RDPATH version:  %s\n" "$rdpath_conflict"
            printf "    Size: %-10s  Modified: %s\n" "$rdpath_size_display" "$rdpath_date"
            echo
            echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
            echo "How do you want to resolve this conflict?"
            echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
            echo
            echo "  [v] View files in editor first"
            echo "      → Open vimdiff/editor to review differences before deciding"
            echo
            echo "  [g] Keep Git version"
            echo "      → Discard RDPATH changes, use what's in the repository"
            echo
            echo "  [r] Keep RDPATH version"
            echo "      → Discard Git changes, use what's in your working directory"
            echo
            echo "  [s] Skip for now"
            echo "      → Leave conflict unresolved, I'll fix it later"
            echo
            read -rp "Your choice [v/g/r/s]: " initial_choice </dev/tty
            initial_choice=${initial_choice,,}
            echo

            case "$initial_choice" in
              v)
                # User wants to view files first
                echo "[info] Opening files for review..."
                echo

                # Open both files in editor (vimdiff if available, otherwise sequential)
                if command -v vimdiff &>/dev/null; then
                  vimdiff "$git_conflict" "$rdpath_conflict" </dev/tty
                else
                  echo "[Viewing Git version - close editor when done reviewing]"
                  $editor "$git_conflict" </dev/tty
                  echo
                  echo "[Viewing RDPATH version - close editor when done reviewing]"
                  $editor "$rdpath_conflict" </dev/tty
                fi

                echo
                echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
                echo "After viewing, how do you want to resolve?"
                echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
                echo
                echo "  [g] Keep Git version"
                echo "      → Discard RDPATH changes, use what's in the repository"
                echo
                echo "  [r] Keep RDPATH version"
                echo "      → Discard Git changes, use what's in your working directory"
                echo
                echo "  [m] I manually merged the files"
                echo "      → I edited one of the files and saved my merged version"
                echo "      → Use this if you combined changes from both versions"
                echo
                echo "  [s] Skip for now"
                echo "      → Leave conflict unresolved, I'll fix it later"
                echo
                echo "  [b] View files again"
                echo "      → Go back and review the files once more"
                echo
                read -rp "Your choice [g/r/m/s/b]: " post_view_choice </dev/tty
                post_view_choice=${post_view_choice,,}
                echo

                if [[ "$post_view_choice" == "b" ]]; then
                  # User wants to view again, loop back
                  continue
                elif [[ "$post_view_choice" =~ ^[grms]$ ]]; then
                  resolve_choice="$post_view_choice"
                  break
                else
                  echo "⚠  Invalid choice '$post_view_choice' - showing options again..."
                  continue
                fi
                ;;
              g|r|s)
                # User made a decision without viewing
                resolve_choice="$initial_choice"
                break
                ;;
              *)
                echo "⚠  Invalid choice '$initial_choice' - please select v, g, r, or s"
                # Loop back to ask again
                continue
                ;;
            esac
          done

          # Process the resolution choice with session tracking
          echo

          case "$resolve_choice" in
            g|r)
              # Use session-tracked resolution with .rej rejection trail
              resolve_conflict_with_tracking \
                "$git_conflict" \
                "$rdpath_conflict" \
                "$base_file" \
                "$SESSION_NAME" \
                "$resolve_choice"

              # NOTE: File is NOT copied to RDPATH here (Set phase)
              # Will be copied after user confirmation (Go phase)

              if [[ "$resolve_choice" == "g" ]]; then
                echo "✓ Resolved: Kept Git version"
                echo "  ❌ Rejected: RDPATH version → ${base_file##*/}.$SESSION_NAME.rdpath.rej"
              else
                echo "✓ Resolved: Kept RDPATH version"
                echo "  ❌ Rejected: Git version → ${base_file##*/}.$SESSION_NAME.git.rej"
              fi
              ;;
            m)
              if [[ -f "$base_file" ]]; then
                # Manual merge - create .rej files for both originals
                mv "$git_conflict" "$base_file.$SESSION_NAME.git.rej"
                mv "$rdpath_conflict" "$base_file.$SESSION_NAME.rdpath.rej"

                # NOTE: File is NOT copied to RDPATH here (Set phase)
                # Will be copied after user confirmation (Go phase)

                echo "✓ Resolved: Using your manually merged version"
                echo "  ❌ Original versions saved with .rej extension"
              else
                echo "⚠  Error: No resolved file found at:"
                echo "   $base_file"
                echo "   You need to manually create this file with your merged changes."
                echo "   The conflict files remain for you to merge later."
              fi
              ;;
            s)
              echo "⚠  Skipped: Conflict remains unresolved"
              echo "   You can resolve it later by editing:"
              echo "   • $git_conflict"
              echo "   • $rdpath_conflict"
              ;;
            *)
              echo "⚠  Invalid choice '$resolve_choice' - skipping this conflict"
              ;;
          esac
        done < "$conflict_list_tmp"
        rm -f "$conflict_list_tmp"
        break  # Exit menu loop after resolving
        ;;
      2)
        # Show conflict list
        echo
        echo "Conflict files:"
        find "$GIT_CLONE_DIR" \( -name "*.git" -o -name "*.rdpath" \) -print 2>/dev/null | sed "s|^$GIT_CLONE_DIR/||"
        echo
        # Loop back to menu (no break)
        ;;
      3)
        echo "[info] Continuing with unresolved conflicts..."
        break  # Exit menu loop
        ;;
      *)
        echo "[error] Invalid choice. Please select 1, 2, or 3."
        ;;
      esac
    done  # End of conflict resolution menu loop
    fi
  else
    echo "[info] Skipping RDPATH bidirectional sync (user declined)"
    echo "[info] Repository and RDPATH remain independent"
  fi
fi

# Phase 7: Apply prune patterns visually if in prune mode
if [[ "$PRUNE_MODE" -eq 1 ]]; then
  apply_prune_patterns_visual "$GIT_CLONE_DIR"
  echo "[info] Prune mode complete. Continuing with normal workflow..."
fi

# ============================================================================
# PATTERN MANAGEMENT (for resumed sessions)
# ============================================================================
if [[ "$RESUMED" -eq 1 && ${#PRUNE_PATTERNS[@]} -gt 0 ]]; then
  echo
  echo "[info] Found ${#PRUNE_PATTERNS[@]} saved prune pattern(s) from previous session:"
  for i in "${!PRUNE_PATTERNS[@]}"; do
    echo "       [$((i+1))] ${PRUNE_PATTERNS[$i]}"
  done
  echo
  read -rp "Manage saved patterns? [y/N] " manage_patterns
  manage_patterns=${manage_patterns,,}

  if [[ "$manage_patterns" == "y" || "$manage_patterns" == "yes" ]]; then
    while true; do
      echo
      echo "[info] Current patterns:"
      if [ ${#PRUNE_PATTERNS[@]} -eq 0 ]; then
        echo "       (none)"
        break
      fi
      for i in "${!PRUNE_PATTERNS[@]}"; do
        echo "       [$((i+1))] ${PRUNE_PATTERNS[$i]}"
      done
      echo
      echo "  r) Remove a pattern by number"
      echo "  c) Clear all patterns"
      echo "  d) Done managing patterns"
      read -rp "Choice: " pattern_action
      pattern_action=${pattern_action,,}

      case "$pattern_action" in
        r)
          read -rp "Remove pattern number: " remove_num
          if [[ "$remove_num" =~ ^[0-9]+$ ]] && [ "$remove_num" -ge 1 ] && [ "$remove_num" -le ${#PRUNE_PATTERNS[@]} ]; then
            removed="${PRUNE_PATTERNS[$((remove_num-1))]}"
            unset 'PRUNE_PATTERNS[$((remove_num-1))]'
            PRUNE_PATTERNS=("${PRUNE_PATTERNS[@]}")  # Re-index array
            echo "[info] Removed pattern: $removed"
          else
            echo "[warn] Invalid pattern number"
          fi
          ;;
        c)
          PRUNE_PATTERNS=()
          echo "[info] Cleared all patterns"
          ;;
        d)
          echo "[info] Done managing patterns"
          break
          ;;
        *)
          echo "[warn] Invalid choice"
          ;;
      esac
    done
  fi
fi

# ============================================================================
# FILE PATTERN PRUNING
# ============================================================================
echo
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  File Selection: Prune Unwanted Files"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo
echo "You can exclude files from the merge by pattern (e.g., *.log, node_modules/*, etc.)"
echo "This helps you select only the files you want to work with."
echo
read -rp "Do you want to filter files by pattern? [y/N] " prune_choice
prune_choice=${prune_choice,,}

if [[ "$prune_choice" == "y" || "$prune_choice" == "yes" ]]; then
  cd "$GIT_CLONE_DIR"

  # Auto-apply saved patterns first
  if [ ${#PRUNE_PATTERNS[@]} -gt 0 ]; then
    echo
    echo "[info] Applying ${#PRUNE_PATTERNS[@]} saved pattern(s)..."
    for pattern in "${PRUNE_PATTERNS[@]}"; do
      echo "[info] Searching for files matching: $pattern"
      mapfile -t matching_files < <(find . -path "./.git" -prune -o -name "$pattern" -print)
      matching_files=("${matching_files[@]/.git/}")

      if [ ${#matching_files[@]} -gt 0 ]; then
        echo "[info] Found ${#matching_files[@]} file(s) matching '$pattern'"
        for file in "${matching_files[@]}"; do
          if [[ -n "$file" && -e "$file" ]]; then
            rm -rf "$file"
            echo "  [deleted] $file"
          fi
        done
      else
        echo "[info] No files match '$pattern' (skipped)"
      fi
    done
  fi

  # Interactive pattern entry loop
  while true; do
    echo
    echo "[info] Enter a file pattern to prune (e.g., '*.log', 'node_modules', '.DS_Store')"
    echo "       Patterns support shell globbing and find syntax"
    read -rp "Pattern (or 'done' to finish pruning): " prune_pattern
    prune_pattern=$(echo "$prune_pattern" | xargs)  # trim whitespace

    if [[ -z "$prune_pattern" || "$prune_pattern" == "done" ]]; then
      echo "[info] Finished adding new patterns."
      break
    fi

    # Find matching files (excluding .git directory)
    echo "[info] Searching for files matching: $prune_pattern"
    mapfile -t matching_files < <(find . -path "./.git" -prune -o -name "$prune_pattern" -print)

    # Remove the .git entry if it appears
    matching_files=("${matching_files[@]/.git/}")

    if [ ${#matching_files[@]} -eq 0 ]; then
      echo "[warn] No files match pattern: $prune_pattern"
      read -rp "Save this pattern anyway for next session? [y/N] " save_anyway
      save_anyway=${save_anyway,,}
      if [[ "$save_anyway" == "y" || "$save_anyway" == "yes" ]]; then
        PRUNE_PATTERNS+=("$prune_pattern")
        SESSION_MODIFIED=1  # Mark session as modified after adding pattern
        echo "[info] Pattern saved for next session"

        # Auto-save: Prune pattern added (incremental save)
        echo "[session] Auto-saving: prune pattern added"
        save_session
      fi
      continue
    fi

    echo "[info] Found ${#matching_files[@]} file(s) matching '$prune_pattern':"
    printf '  - %s\n' "${matching_files[@]}"

    echo
    read -rp "Delete these ${#matching_files[@]} file(s)? [y/N] " delete_confirm
    delete_confirm=${delete_confirm,,}

    if [[ "$delete_confirm" == "y" || "$delete_confirm" == "yes" ]]; then
      for file in "${matching_files[@]}"; do
        if [[ -n "$file" && -e "$file" ]]; then
          rm -rf "$file"
          echo "  [deleted] $file"
        fi
      done
      echo "[info] Deleted ${#matching_files[@]} file(s)."

      # Save pattern for next session
      PRUNE_PATTERNS+=("$prune_pattern")
      SESSION_MODIFIED=1  # Mark session as modified after adding pattern
      echo "[info] Pattern saved for next session"

      # Auto-save: Prune pattern added (incremental save)
      echo "[session] Auto-saving: prune pattern added"
      save_session
    else
      echo "[info] Skipped deletion of '$prune_pattern' matches."
    fi
  done

  # Show updated tree after pruning
  if [ -n "${matching_files+x}" ]; then
    echo
    echo "[info] Repository tree after pruning:"
    if command -v tree >/dev/null 2>&1; then
      tree -a
    else
      find . -print
    fi
  fi

  cd - > /dev/null
fi

# Display pre-merge summary with session tracking
display_merge_summary "$SESSION_NAME"

echo
read -rp "Proceed with git add/commit/push? [y/N] " confirm
confirm=${confirm,,}
if [[ "$confirm" != "y" && "$confirm" != "yes" ]]; then
  echo "[info] Push aborted."
  echo
  read -rp "Save session for next run (keeps clone and patterns)? [Y/n] " save_choice
  save_choice=${save_choice:-y}
  save_choice=${save_choice,,}

  if [[ "$save_choice" != "n" && "$save_choice" != "no" ]]; then
    save_session
    echo "[info] Next run will reuse:"
    echo "       - Repository clone: $GIT_CLONE_DIR"
    echo "       - Prune patterns: ${#PRUNE_PATTERNS[@]} saved"

    # Offer to rename default session to a custom name
    if [[ "$SESSION_NAME" == "default" ]]; then
      echo
      echo "[info] This is a 'default' session. You can save it with a custom name for easier reuse."
      read -rp "Rename this session? [y/N] " rename_choice
      rename_choice=${rename_choice,,}

      if [[ "$rename_choice" == "y" || "$rename_choice" == "yes" ]]; then
        # Prompt for new session name
        while true; do
          read -rp "Enter new session name: " new_session_name

          # Validate session name
          if [[ -z "$new_session_name" ]]; then
            echo "[error] Session name cannot be empty"
            continue
          elif [[ "$new_session_name" == "default" ]]; then
            echo "[error] Cannot use 'default' as custom name"
            continue
          elif [[ "$new_session_name" =~ [^a-zA-Z0-9_-] ]]; then
            echo "[error] Session name can only contain letters, numbers, hyphens, and underscores"
            continue
          elif [[ -f "$SESSION_DIR/session_${new_session_name}.conf" ]]; then
            echo "[error] Session '$new_session_name' already exists"
            read -rp "Overwrite existing session? [y/N] " overwrite_choice
            overwrite_choice=${overwrite_choice,,}
            if [[ "$overwrite_choice" != "y" && "$overwrite_choice" != "yes" ]]; then
              continue
            fi
            break
          else
            break
          fi
        done

        # Save old session file path
        old_session_file="$SESSION_FILE"

        # Save session with new name
        save_session "$new_session_name"

        # Update SESSION_NAME variable
        SESSION_NAME="$new_session_name"

        # Remove old default session file if it exists
        if [[ -f "$old_session_file" && "$old_session_file" != "$SESSION_FILE" ]]; then
          rm -f "$old_session_file"
          echo "[info] Old 'default' session file removed"
        fi

        echo "[info] Session renamed to '$SESSION_NAME'"
        echo "[info] Next time, resume with: $0 --session $SESSION_NAME"
      else
        echo "[info] Session kept as 'default'"
      fi
    fi
  else
    echo "[info] Session not saved. Clone will be deleted on exit."
  fi

  echo "[info] Sandbox remains at: $SANDBOX"
  exit 0
fi

# ============================================================================
# GO PHASE: Sync resolved files to RDPATH (only after user confirmation)
# ============================================================================
# Philosophy: Ready → Set → Go
#   Ready: Collect sources, detect conflicts
#   Set:   Resolve conflicts, create .rej files
#   Go:    Execute merge (sync to RDPATH, commit, push)
# ============================================================================

if [[ -n "${CLONE_BASE_PATH:-}" && "$CLONE_PATH_MODE" != "tmp" ]]; then
  echo
  echo "=========================================="
  echo "GO PHASE: Syncing to RDPATH"
  echo "=========================================="
  echo "[info] Source:      $GIT_CLONE_DIR"
  echo "[info] Destination: $CLONE_BASE_PATH"
  echo

  # Sync all files from GIT_CLONE_DIR to CLONE_BASE_PATH
  # This preserves the resolved conflicts and applies them to RDPATH
  rsync -av --delete \
    --exclude='.git/' \
    --exclude='.sbmerge_*/' \
    --exclude='*.backup' \
    --exclude='*.rej' \
    "$GIT_CLONE_DIR/" "$CLONE_BASE_PATH/" 2>&1 | grep -v "^sending incremental file list$" || true

  echo
  echo "[info] ✓ Sync complete: Git clone → RDPATH"
  echo
fi

cd "$GIT_CLONE_DIR"
git status

# ============================================================================
# PHASE 7: MANUAL DELETION DETECTION (INTEGRATION POINT)
# ============================================================================
# Detect manual deletions and offer to add as prune patterns
detect_manual_deletions "$GIT_CLONE_DIR"

git add --all
if git diff --cached --quiet; then
  echo "[info] No changes detected after merge; skipping commit and push."
else
  read -rp "Enter commit message: " commit_message
  commit_message=${commit_message:-"Sandbox merge $(date '+%Y-%m-%d %H:%M')"}

  if git commit -m "$commit_message"; then
    echo "[info] Commit created successfully"

    ensure_auth_ready "git push"
    if git push; then
      echo "[info] Push successful!"
      echo

      # Record processed archives with timestamp
      if [[ "$SHOULD_EXTRACT_ARCHIVES" -eq 1 ]]; then
        timestamp=$(date '+%Y-%m-%dT%H:%M:%S')
        for archive in "${ARCHIVE_ARGS[@]}"; do
          archive_basename=$(basename "$archive")
          PROCESSED_ARCHIVES+=("${timestamp}|${archive_basename}")
        done
        echo "[info] Recorded ${#ARCHIVE_ARGS[@]} processed archive(s)"
      fi

      # ====================================================================
      # SESSION COMPLETION HANDLING
      # ====================================================================

      echo "[info] Merge complete! What would you like to do with session '$SESSION_NAME'?"
      echo "  1) Update session (keep clone for future merges)"
      echo "  2) Delete session (task complete, clean up)"
      read -rp "Choice [1-2, default 2]: " completion_choice
      completion_choice=${completion_choice:-2}

      case "$completion_choice" in
        1)
          # Save updated session with new state
          save_session
          echo "[info] Session updated successfully"
          echo "[info] Repository clone preserved at: $GIT_CLONE_DIR"

          # Offer to rename default session to a custom name
          if [[ "$SESSION_NAME" == "default" ]]; then
            echo
            echo "[info] This is a 'default' session. You can save it with a custom name for easier reuse."
            read -rp "Rename this session? [y/N] " rename_choice
            rename_choice=${rename_choice,,}

            if [[ "$rename_choice" == "y" || "$rename_choice" == "yes" ]]; then
              # Prompt for new session name
              while true; do
                read -rp "Enter new session name: " new_session_name

                # Validate session name
                if [[ -z "$new_session_name" ]]; then
                  echo "[error] Session name cannot be empty"
                  continue
                elif [[ "$new_session_name" == "default" ]]; then
                  echo "[error] Cannot use 'default' as custom name"
                  continue
                elif [[ "$new_session_name" =~ [^a-zA-Z0-9_-] ]]; then
                  echo "[error] Session name can only contain letters, numbers, hyphens, and underscores"
                  continue
                elif [[ -f "$SESSION_DIR/session_${new_session_name}.conf" ]]; then
                  echo "[error] Session '$new_session_name' already exists"
                  read -rp "Overwrite existing session? [y/N] " overwrite_choice
                  overwrite_choice=${overwrite_choice,,}
                  if [[ "$overwrite_choice" != "y" && "$overwrite_choice" != "yes" ]]; then
                    continue
                  fi
                  break
                else
                  break
                fi
              done

              # Save old session file path
              old_session_file="$SESSION_FILE"

              # Save session with new name
              save_session "$new_session_name"

              # Update SESSION_NAME variable
              SESSION_NAME="$new_session_name"

              # Remove old default session file if it exists
              if [[ -f "$old_session_file" && "$old_session_file" != "$SESSION_FILE" ]]; then
                rm -f "$old_session_file"
                echo "[info] Old 'default' session file removed"
              fi

              echo "[info] Session renamed to '$SESSION_NAME'"
              echo "[info] Next time, resume with: $0 --session $SESSION_NAME"
            else
              echo "[info] Session kept as 'default'"
            fi
          fi

          echo "[info] Run script again to merge more archives into this session"
          ;;
        2)
          # Delete session and optionally clone
          if [[ -f "$SESSION_FILE" ]]; then
            rm -f "$SESSION_FILE"
            echo "[info] Session file deleted"
          fi

          echo
          read -rp "Also delete repository clone? [y/N] " delete_clone_choice
          delete_clone_choice=${delete_clone_choice,,}

          if [[ "$delete_clone_choice" == "y" || "$delete_clone_choice" == "yes" ]]; then
            if [[ -n "$GIT_CLONE_DIR" && -d "$GIT_CLONE_DIR" ]]; then
              rm -rf "$GIT_CLONE_DIR"
              echo "[info] Repository clone deleted: $GIT_CLONE_DIR"
              KEEP_REPO=0  # Prevent cleanup() from asking again
            fi
          else
            echo "[info] Repository clone kept at: $GIT_CLONE_DIR"
            echo "[warn] This clone is no longer tracked by a session"
          fi
          ;;
        *)
          echo "[warn] Invalid choice, defaulting to delete session"
          rm -f "$SESSION_FILE" 2>/dev/null || true
          ;;
      esac
    else
      echo "[error] Git push failed!"
      echo
      read -rp "Save session to retry push later? [Y/n] " save_push_choice
      save_push_choice=${save_push_choice:-y}
      save_push_choice=${save_push_choice,,}

      if [[ "$save_push_choice" != "n" && "$save_push_choice" != "no" ]]; then
        save_session
        echo "[info] Session saved. You can:"
        echo "       1. Fix network/auth issues"
        echo "       2. cd $GIT_CLONE_DIR && git push"
        echo "       Or rerun script with same session to continue"

        # Offer to rename default session to a custom name
        if [[ "$SESSION_NAME" == "default" ]]; then
          echo
          echo "[info] This is a 'default' session. You can save it with a custom name for easier reuse."
          read -rp "Rename this session? [y/N] " rename_choice
          rename_choice=${rename_choice,,}

          if [[ "$rename_choice" == "y" || "$rename_choice" == "yes" ]]; then
            # Prompt for new session name
            while true; do
              read -rp "Enter new session name: " new_session_name

              # Validate session name
              if [[ -z "$new_session_name" ]]; then
                echo "[error] Session name cannot be empty"
                continue
              elif [[ "$new_session_name" == "default" ]]; then
                echo "[error] Cannot use 'default' as custom name"
                continue
              elif [[ "$new_session_name" =~ [^a-zA-Z0-9_-] ]]; then
                echo "[error] Session name can only contain letters, numbers, hyphens, and underscores"
                continue
              elif [[ -f "$SESSION_DIR/session_${new_session_name}.conf" ]]; then
                echo "[error] Session '$new_session_name' already exists"
                read -rp "Overwrite existing session? [y/N] " overwrite_choice
                overwrite_choice=${overwrite_choice,,}
                if [[ "$overwrite_choice" != "y" && "$overwrite_choice" != "yes" ]]; then
                  continue
                fi
                break
              else
                break
              fi
            done

            # Save old session file path
            old_session_file="$SESSION_FILE"

            # Save session with new name
            save_session "$new_session_name"

            # Update SESSION_NAME variable
            SESSION_NAME="$new_session_name"

            # Remove old default session file if it exists
            if [[ -f "$old_session_file" && "$old_session_file" != "$SESSION_FILE" ]]; then
              rm -f "$old_session_file"
              echo "[info] Old 'default' session file removed"
            fi

            echo "[info] Session renamed to '$SESSION_NAME'"
            echo "[info] Next time, resume with: $0 --session $SESSION_NAME"
          else
            echo "[info] Session kept as 'default'"
          fi
        fi
      fi
      exit 1
    fi
  else
    echo "[error] Git commit failed!"
    echo
    read -rp "Save session to fix and retry? [Y/n] " save_commit_choice
    save_commit_choice=${save_commit_choice:-y}
    save_commit_choice=${save_commit_choice,,}

    if [[ "$save_commit_choice" != "n" && "$save_commit_choice" != "no" ]]; then
      save_session
      echo "[info] Session saved. Fix issues in: $GIT_CLONE_DIR"
      echo "[info] Then rerun script or manually commit/push"
    fi
    exit 1
  fi
fi

echo "[info] Merge complete."
echo "[info] Sandbox path (kept for reference): $SANDBOX"
echo "[info] Repository path: $GIT_CLONE_DIR"
