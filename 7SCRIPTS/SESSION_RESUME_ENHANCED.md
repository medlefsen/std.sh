# Enhanced Session Resume - Three Choice System

## User Request

> "We should ask both in the same Do you want to resume last session or default, and give the 3 choice with 'none'?"

## Perfect! Here's the Design

### Scenario 1: Last Used ≠ Default

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Session Selection
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Found existing sessions:

  1) MKNOT4 (last used: 2 hours ago) ⭐ MOST RECENT
     Clone: /tmp/sandbox_repo.abc123
     Remote: git@github.com:4liod/4liod.git

  2) default (last used: 3 days ago)
     Clone: /tmp/sandbox_repo.xyz789
     Remote: git@github.com:user/project.git

  3) None - Start new session

Which session to use? [1-3, default 1]:
```

### Scenario 2: Only Default Exists

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Session Selection
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Found existing sessions:

  1) default (last used: 1 hour ago)
     Clone: /tmp/sandbox_repo.xyz789
     Remote: git@github.com:user/project.git

  2) None - Start new session

Which session to use? [1-2, default 1]:
```

### Scenario 3: Last Used = Default

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Session Selection
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Found existing sessions:

  1) default (last used: 30 minutes ago) ⭐ MOST RECENT
     Clone: /tmp/sandbox_repo.xyz789
     Remote: git@github.com:user/project.git

  2) None - Start new session

Which session to use? [1-2, default 1]:
```

### Scenario 4: Multiple Sessions

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Session Selection
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Found existing sessions:

  1) MKNOT4 (last used: 2 hours ago) ⭐ MOST RECENT
     Clone: /tmp/sandbox_repo.abc123
     Remote: git@github.com:4liod/4liod.git

  2) default (last used: 3 days ago)
     Clone: /tmp/sandbox_repo.xyz789
     Remote: git@github.com:user/project.git

  3) List all sessions (5 total)

  4) None - Start new session

Which session to use? [1-4, default 1]:
```

## Implementation

```bash
# Function to get last used session
get_last_used_session() {
  local session_dir="$1"

  if [[ ! -d "$session_dir" ]]; then
    return 1
  fi

  # Find most recently modified session file
  local last_session=$(find "$session_dir" -name "session_*.conf" -type f \
                       -printf '%T@ %p\n' 2>/dev/null | \
                       sort -rn | head -1 | cut -d' ' -f2-)

  if [[ -z "$last_session" ]]; then
    return 1
  fi

  # Extract session name from filename
  basename "$last_session" .conf | sed 's/^session_//'
}

# Function to get session info for display
get_session_info() {
  local session_name="$1"
  local session_file="$SESSION_DIR/session_${session_name}.conf"

  if [[ ! -f "$session_file" ]]; then
    return 1
  fi

  # Get last modified time
  local modified=$(stat -c '%y' "$session_file" 2>/dev/null | cut -d'.' -f1)
  local modified_ago=$(get_time_ago "$session_file")

  # Get clone directory
  local clone_dir=$(grep "^GIT_CLONE_DIR=" "$session_file" | cut -d= -f2- | tr -d "'\"")

  # Get remote URL
  local remote=$(grep "^GIT_REMOTE=" "$session_file" | cut -d= -f2- | tr -d "'\"")

  # Check if clone exists
  local status="✗ missing"
  if [[ -d "$clone_dir" ]]; then
    status="✓ exists"
  fi

  echo "${session_name}|${modified_ago}|${clone_dir}|${remote}|${status}"
}

# Helper to show time ago
get_time_ago() {
  local file="$1"
  local now=$(date +%s)
  local modified=$(stat -c %Y "$file" 2>/dev/null)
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

# Main session selection logic
smart_session_selection() {
  # Get last used session
  local last_session=$(get_last_used_session "$SESSION_DIR")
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
    IFS='|' read -r name time_ago clone remote status <<< "$info"

    echo "  ${option_num}) ${name} (last used: ${time_ago}) ⭐ MOST RECENT"
    echo "     Clone: ${clone}"
    echo "     Remote: ${remote}"
    echo

    options+=("$last_session")
    ((option_num++))
  fi

  # Option 2: Default (if exists and different from last)
  if [[ $default_exists -eq 1 ]] && [[ "$last_session" != "default" ]]; then
    local info=$(get_session_info "default")
    IFS='|' read -r name time_ago clone remote status <<< "$info"

    echo "  ${option_num}) ${name} (last used: ${time_ago})"
    echo "     Clone: ${clone}"
    echo "     Remote: ${remote}"
    echo

    options+=("default")
    ((option_num++))
  fi

  # If last_session == default, show it with MOST RECENT marker
  if [[ "$last_session" == "default" ]]; then
    local info=$(get_session_info "default")
    IFS='|' read -r name time_ago clone remote status <<< "$info"

    echo "  ${option_num}) ${name} (last used: ${time_ago}) ⭐ MOST RECENT"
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
        return 0
      else
        echo "[info] Starting new session 'default'"
        SESSION_NAME="default"
        return 0
      fi
      ;;
    NONE)
      echo "[info] Starting new session 'default'"
      SESSION_NAME="default"
      return 0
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
```

## Integration Point

Replace lines 3254-3289 with:

```bash
# ============================================================================
# SMART SESSION SELECTION
# ============================================================================

# If SESSION_NAME explicitly set (via --init-session or environment), skip selection
if [[ -n "${SESSION_NAME_EXPLICIT:-}" ]]; then
  SESSION_FILE="$SESSION_DIR/session_${SESSION_NAME}.conf"

  if [[ -f "$SESSION_FILE" ]]; then
    echo "[info] Using explicitly specified session: $SESSION_NAME"
    load_session "$SESSION_FILE"
  else
    echo "[info] Creating new session: $SESSION_NAME"
  fi
else
  # Smart session selection
  smart_session_selection
fi
```

## User Experience Examples

### Example 1: Your MKNOT4 Case

```bash
$ ./sbmerge.sh archive.tar.gz

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Session Selection
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Found existing sessions:

  1) MKNOT4 (last used: 2 hours ago) ⭐ MOST RECENT
     Clone: /tmp/sandbox_repo.5oE2xz
     Remote: git@github.com:4liod/4liod.git

  2) default (last used: 3 days ago)
     Clone: /tmp/sandbox_repo.abc123
     Remote: git@github.com:user/other.git

  3) None - Start new session

Which session to use? [1-3, default 1]: 1

[info] Loading session: MKNOT4
[info] Resumed session detected - using existing repository
...
```

### Example 2: Quickly Press Enter

```bash
$ ./sbmerge.sh archive.tar.gz

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Session Selection
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Found existing sessions:

  1) MKNOT4 (last used: 2 hours ago) ⭐ MOST RECENT
     Clone: /tmp/sandbox_repo.5oE2xz
     Remote: git@github.com:4liod/4liod.git

  2) default (last used: 3 days ago)
     Clone: /tmp/sandbox_repo.abc123
     Remote: git@github.com:user/other.git

  3) None - Start new session

Which session to use? [1-3, default 1]: ⏎

[info] Loading session: MKNOT4  ← Default choice 1!
[info] Resumed session detected - using existing repository
...
```

### Example 3: Want Default Instead

```bash
Which session to use? [1-3, default 1]: 2

[info] Loading session: default
[info] Resumed session detected - using existing repository
...
```

### Example 4: Create New Session

```bash
Which session to use? [1-3, default 1]: 3

[info] Starting new session 'default'
[info] Choose authentication method for this run:
...
```

## Benefits

1. ✅ **Shows last used** (MKNOT4) as first option
2. ✅ **Shows default** (if it exists and is different)
3. ✅ **Shows "None"** to create new session
4. ✅ **Default choice is option 1** (most recent) - just press Enter!
5. ✅ **Clear display** with time ago, clone path, remote URL
6. ✅ **Smart handling** if last = default (shows once with ⭐)
7. ✅ **Option to list all** if many sessions exist

## Next Steps

Would you like me to:
1. Implement this three-choice system?
2. Add the helper functions (get_time_ago, get_session_info)?
3. Replace the current session selection logic?

This will completely solve your workflow issue where you have to remember to specify MKNOT4 each time!
