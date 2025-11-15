# Identity-Aware Workflow Stacking System

## Overview

A hierarchical system for managing multiple concurrent workflows across sessions and identities, with recursive safety and metadata communication.

## Architecture

### 3-Tier Hierarchy

```
Identity (3src)
├── Session (MKNOT4) [S]
│   ├── Workflow 1: archive-merge (PAUSED at step 3/5)
│   │   ├── State: PAUSED
│   │   ├── Current step: "Waiting for user input on merge strategy"
│   │   ├── Stack position: 1 (bottom)
│   │   └── Can resume: Yes
│   ├── Workflow 2: code-review (ACTIVE)
│   │   ├── State: ACTIVE
│   │   ├── Current step: "Reviewing PR #123"
│   │   ├── Stack position: 2 (top)
│   │   └── Can resume: N/A (already active)
│   └── Session metadata:
│       ├── Total workflows: 2
│       ├── Active workflows: 1
│       ├── Paused workflows: 1
│       └── Last modified: 2025-01-12 15:30:22
├── Session (staging) [R]
│   ├── Workflow 1: configuration (INCOMPLETE at step 2/4)
│   │   ├── State: INCOMPLETE
│   │   ├── Current step: "Configuring remote URL"
│   │   ├── Stack position: 1
│   │   └── Needs attention: Yes
│   └── Session metadata:
│       ├── Total workflows: 1
│       ├── Incomplete workflows: 1
│       └── Last modified: 2025-01-10 09:15:00
└── Identity metadata:
    ├── Total sessions: 2
    ├── Active sessions: 1
    ├── Incomplete sessions: 1
    ├── Archive registry: .smarchives/3src/registry.jsonl
    └── Identity manifest: manifest.3src.json
```

### Key Principles

1. **Namespace Isolation**: Identity provides namespace → no collisions
2. **Hierarchical Ownership**: Identity → Session → Workflow
3. **State Preservation**: Workflows can be paused without data loss
4. **Recursive Tracking**: Identity knows all session states, sessions know all workflow states
5. **Metadata Communication**: Archive/manifest data flows through hierarchy

---

## Data Structures

### Identity File (.smarchives/IDENTITY_TAG/identity.conf)

```bash
IDENTITY_TAG='3src'
IDENTITY_USER='cam'
IDENTITY_SERVER='4liod'
IDENTITY_SPECTRUM='dev'
IDENTITY_CREATED='2025-01-01 10:00:00'
IDENTITY_LAST_ACTIVE='2025-01-12 15:30:22'

# Sessions belonging to this identity
IDENTITY_SESSIONS=(
  'MKNOT4'
  'staging'
  'production'
)

# Archive registry path
IDENTITY_ARCHIVE_REGISTRY='.smarchives/3src/registry.jsonl'
IDENTITY_MANIFEST_PATH='manifest.3src.json'

# Mesodata (middle-layer metadata)
IDENTITY_MESODATA_PATH='.smarchives/3src/mesodata.json'
```

### Session File Enhancement (session_MKNOT4.conf)

```bash
SESSION_NAME='MKNOT4'
SESSION_STATE='S'  # RSG state

# NEW: Identity linkage
SESSION_IDENTITY_TAG='3src'
SESSION_IDENTITY_USER='cam'
SESSION_IDENTITY_SERVER='4liod'
SESSION_IDENTITY_SPECTRUM='dev'

# Existing fields
GIT_REMOTE='git@github.com:4liod/4liod.git'
GIT_CLONE_DIR='/tmp/sandbox_repo.5oE2xz'
AUTH_KEY_PATH='/home/cam/.ssh/deploy_key'
# ... other existing fields ...

# NEW: Workflow stack
WORKFLOW_COUNT=2
WORKFLOW_ACTIVE_INDEX=2
WORKFLOW_STACK=(
  'workflow_1_archive-merge'
  'workflow_2_code-review'
)

# Workflow states
WORKFLOW_1_STATE='PAUSED'
WORKFLOW_1_STEP='3'
WORKFLOW_1_TOTAL_STEPS='5'
WORKFLOW_1_DESCRIPTION='Merging archives from backup'
WORKFLOW_1_CURRENT_ACTION='Waiting for merge strategy selection'
WORKFLOW_1_PAUSED_AT='2025-01-12 14:15:00'

WORKFLOW_2_STATE='ACTIVE'
WORKFLOW_2_STEP='1'
WORKFLOW_2_TOTAL_STEPS='3'
WORKFLOW_2_DESCRIPTION='Code review for PR #123'
WORKFLOW_2_CURRENT_ACTION='Reviewing changes'
WORKFLOW_2_STARTED_AT='2025-01-12 15:00:00'
```

### Workflow State File (workflow_1_archive-merge.state)

```bash
WORKFLOW_ID='workflow_1_archive-merge'
WORKFLOW_SESSION='MKNOT4'
WORKFLOW_IDENTITY='3src'
WORKFLOW_STATE='PAUSED'
WORKFLOW_TYPE='archive-merge'

# Progress tracking
WORKFLOW_STEP_CURRENT=3
WORKFLOW_STEP_TOTAL=5
WORKFLOW_STEP_DESCRIPTION='Select merge strategy'

# Context preservation
WORKFLOW_CONTEXT_ARCHIVE_PATH='/path/to/archive.tar.gz'
WORKFLOW_CONTEXT_MERGE_MODE='3-way'
WORKFLOW_CONTEXT_CONFLICTS=()
WORKFLOW_CONTEXT_PENDING_FILES=(
  'file1.txt'
  'file2.sh'
)

# State variables (preserved across pause/resume)
WORKFLOW_VAR_USER_CHOICE=''
WORKFLOW_VAR_MERGE_PREFERENCE='auto'
WORKFLOW_VAR_TEMP_DIR='/tmp/merge_workspace_12345'

# Timestamps
WORKFLOW_CREATED_AT='2025-01-12 13:00:00'
WORKFLOW_PAUSED_AT='2025-01-12 14:15:00'
WORKFLOW_LAST_MODIFIED='2025-01-12 14:15:00'
```

---

## Workflow Operations

### 1. Create Workflow

```bash
create_workflow() {
  local workflow_type="$1"
  local description="$2"
  local total_steps="$3"

  # Generate workflow ID
  local workflow_id="workflow_${WORKFLOW_COUNT}_${workflow_type}"
  local workflow_file="$SESSION_DIR/workflows/${workflow_id}.state"

  # Create workflow state
  mkdir -p "$SESSION_DIR/workflows"
  cat > "$workflow_file" <<EOF
WORKFLOW_ID='$workflow_id'
WORKFLOW_SESSION='$SESSION_NAME'
WORKFLOW_IDENTITY='${SESSION_IDENTITY_TAG:-unknown}'
WORKFLOW_STATE='ACTIVE'
WORKFLOW_TYPE='$workflow_type'
WORKFLOW_STEP_CURRENT=1
WORKFLOW_STEP_TOTAL=$total_steps
WORKFLOW_STEP_DESCRIPTION='Starting $workflow_type'
WORKFLOW_CREATED_AT='$(date '+%Y-%m-%d %H:%M:%S')'
EOF

  # Update session with new workflow
  WORKFLOW_COUNT=$((WORKFLOW_COUNT + 1))
  WORKFLOW_ACTIVE_INDEX=$WORKFLOW_COUNT
  WORKFLOW_STACK+=("$workflow_id")

  echo "[workflow] Created: $workflow_id"
  save_session
}
```

### 2. Pause Workflow

```bash
pause_workflow() {
  local workflow_id="$1"
  local workflow_file="$SESSION_DIR/workflows/${workflow_id}.state"

  if [[ ! -f "$workflow_file" ]]; then
    echo "[error] Workflow not found: $workflow_id"
    return 1
  fi

  # Load workflow state
  source "$workflow_file"

  # Update state to PAUSED
  sed -i "s/WORKFLOW_STATE='ACTIVE'/WORKFLOW_STATE='PAUSED'/" "$workflow_file"
  echo "WORKFLOW_PAUSED_AT='$(date '+%Y-%m-%d %H:%M:%S')'" >> "$workflow_file"

  echo "[workflow] Paused: $workflow_id at step $WORKFLOW_STEP_CURRENT/$WORKFLOW_STEP_TOTAL"
  save_session
}
```

### 3. Resume Workflow

```bash
resume_workflow() {
  local workflow_id="$1"
  local workflow_file="$SESSION_DIR/workflows/${workflow_id}.state"

  if [[ ! -f "$workflow_file" ]]; then
    echo "[error] Workflow not found: $workflow_id"
    return 1
  fi

  # Load workflow state
  source "$workflow_file"

  if [[ "$WORKFLOW_STATE" != "PAUSED" ]]; then
    echo "[error] Workflow is not paused: $workflow_id (state: $WORKFLOW_STATE)"
    return 1
  fi

  # Pause currently active workflow if any
  if [[ -n "${WORKFLOW_ACTIVE_INDEX:-}" && "$WORKFLOW_ACTIVE_INDEX" -gt 0 ]]; then
    local active_workflow="${WORKFLOW_STACK[$((WORKFLOW_ACTIVE_INDEX - 1))]}"
    if [[ "$active_workflow" != "$workflow_id" ]]; then
      pause_workflow "$active_workflow"
    fi
  fi

  # Resume this workflow
  sed -i "s/WORKFLOW_STATE='PAUSED'/WORKFLOW_STATE='ACTIVE'/" "$workflow_file"
  echo "WORKFLOW_RESUMED_AT='$(date '+%Y-%m-%d %H:%M:%S')'" >> "$workflow_file"

  # Update session active index
  for i in "${!WORKFLOW_STACK[@]}"; do
    if [[ "${WORKFLOW_STACK[$i]}" == "$workflow_id" ]]; then
      WORKFLOW_ACTIVE_INDEX=$((i + 1))
      break
    fi
  done

  echo "[workflow] Resumed: $workflow_id from step $WORKFLOW_STEP_CURRENT/$WORKFLOW_STEP_TOTAL"
  save_session

  # Restore workflow context
  restore_workflow_context "$workflow_file"
}
```

### 4. List Workflows

```bash
list_workflows() {
  local session_name="${1:-$SESSION_NAME}"
  local session_file="$SESSION_DIR/session_${session_name}.conf"

  if [[ ! -f "$session_file" ]]; then
    echo "[error] Session not found: $session_name"
    return 1
  fi

  # Load session
  source "$session_file"

  if [[ ${#WORKFLOW_STACK[@]} -eq 0 ]]; then
    echo "[info] No workflows in session '$session_name'"
    return 0
  fi

  echo
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "  Workflows in Session: $session_name"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo

  for i in "${!WORKFLOW_STACK[@]}"; do
    local workflow_id="${WORKFLOW_STACK[$i]}"
    local workflow_file="$SESSION_DIR/workflows/${workflow_id}.state"

    if [[ ! -f "$workflow_file" ]]; then
      echo "  $((i + 1))) $workflow_id (file missing)"
      continue
    fi

    # Load workflow state
    local WORKFLOW_STATE WORKFLOW_STEP_CURRENT WORKFLOW_STEP_TOTAL WORKFLOW_DESCRIPTION WORKFLOW_CURRENT_ACTION
    source "$workflow_file"

    local status_marker=""
    if [[ $((i + 1)) -eq ${WORKFLOW_ACTIVE_INDEX:-0} ]]; then
      status_marker="⭐ ACTIVE"
    elif [[ "$WORKFLOW_STATE" == "PAUSED" ]]; then
      status_marker="⏸  PAUSED"
    elif [[ "$WORKFLOW_STATE" == "INCOMPLETE" ]]; then
      status_marker="⚠  INCOMPLETE"
    fi

    echo "  $((i + 1))) $workflow_id $status_marker"
    echo "     State: $WORKFLOW_STATE"
    echo "     Progress: Step $WORKFLOW_STEP_CURRENT/$WORKFLOW_STEP_TOTAL"
    echo "     Description: ${WORKFLOW_DESCRIPTION:-N/A}"
    echo "     Current: ${WORKFLOW_CURRENT_ACTION:-N/A}"
    echo
  done
}
```

---

## Manual Save with Incomplete Session Reminder

### Enhanced save_session()

```bash
save_session() {
  local session_name="${1:-$SESSION_NAME}"

  # ... existing save logic ...

  # NEW: After manual save, check for incomplete sessions
  if [[ "${MANUAL_SAVE:-0}" -eq 1 ]]; then
    show_incomplete_sessions_reminder
  fi
}
```

### Incomplete Session Reminder

```bash
show_incomplete_sessions_reminder() {
  # Find all incomplete sessions for current identity
  local identity_tag="${SESSION_IDENTITY_TAG:-unknown}"
  local incomplete_sessions=()

  # Search sessions with same identity
  while IFS= read -r session_file; do
    local session_name=$(basename "$session_file" .conf | sed 's/^session_//')

    # Skip current session
    if [[ "$session_name" == "$SESSION_NAME" ]]; then
      continue
    fi

    # Load session
    local SESSION_IDENTITY_TAG SESSION_STATE WORKFLOW_COUNT
    source "$session_file" 2>/dev/null

    # Check if belongs to current identity and has incomplete workflows
    if [[ "${SESSION_IDENTITY_TAG:-}" == "$identity_tag" ]]; then
      # Check for incomplete workflows
      local has_incomplete=0
      for workflow_id in "${WORKFLOW_STACK[@]:-}"; do
        local workflow_file="$SESSION_DIR/workflows/${workflow_id}.state"
        if [[ -f "$workflow_file" ]]; then
          local WORKFLOW_STATE
          source "$workflow_file"
          if [[ "$WORKFLOW_STATE" == "INCOMPLETE" || "$WORKFLOW_STATE" == "PAUSED" ]]; then
            has_incomplete=1
            break
          fi
        fi
      done

      if [[ $has_incomplete -eq 1 || "$SESSION_STATE" == "R" ]]; then
        incomplete_sessions+=("$session_name")
      fi
    fi
  done < <(find "$SESSION_DIR" -name "session_*.conf" 2>/dev/null)

  # Show reminder if incomplete sessions found
  if [[ ${#incomplete_sessions[@]} -gt 0 ]]; then
    echo
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  ⚠  Incomplete Sessions Reminder"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo
    echo "You have ${#incomplete_sessions[@]} incomplete session(s) in identity '$identity_tag':"
    echo

    for i in "${!incomplete_sessions[@]}"; do
      local sess="${incomplete_sessions[$i]}"
      local sess_file="$SESSION_DIR/session_${sess}.conf"

      # Load session info
      local SESSION_STATE
      source "$sess_file" 2>/dev/null

      echo "  $((i + 1))) $sess [$SESSION_STATE]"
    done

    echo
    echo "  $((${#incomplete_sessions[@]} + 1))) Continue current workflow (ignore reminder)"
    echo

    read -rp "Switch to incomplete session? [1-$((${#incomplete_sessions[@]} + 1}), default $((${#incomplete_sessions[@]} + 1))]: " choice
    choice=${choice:-$((${#incomplete_sessions[@]} + 1))}

    if [[ $choice -ge 1 && $choice -le ${#incomplete_sessions[@]} ]]; then
      local target_session="${incomplete_sessions[$((choice - 1))]}"
      echo "[info] Switching to session: $target_session"
      echo "[info] Current workflow will be paused and stacked"

      # Pause current workflow
      if [[ -n "${WORKFLOW_ACTIVE_INDEX:-}" && "$WORKFLOW_ACTIVE_INDEX" -gt 0 ]]; then
        local active_workflow="${WORKFLOW_STACK[$((WORKFLOW_ACTIVE_INDEX - 1))]}"
        pause_workflow "$active_workflow"
      fi

      # Switch to target session
      SESSION_NAME="$target_session"
      SESSION_FILE="$SESSION_DIR/session_${SESSION_NAME}.conf"
      load_session "$SESSION_FILE"

      # Show workflows in target session
      list_workflows "$target_session"

      return 0
    else
      echo "[info] Continuing current workflow"
      return 0
    fi
  fi
}
```

---

## Identity-Session Communication

### Get All Sessions for Identity

```bash
get_identity_sessions() {
  local identity_tag="$1"
  local identity_file=".smarchives/${identity_tag}/identity.conf"

  if [[ ! -f "$identity_file" ]]; then
    echo "[error] Identity not found: $identity_tag"
    return 1
  fi

  # Load identity
  local IDENTITY_SESSIONS
  source "$identity_file"

  echo "${IDENTITY_SESSIONS[@]}"
}
```

### Update Identity Metadata

```bash
update_identity_metadata() {
  local identity_tag="${SESSION_IDENTITY_TAG:-unknown}"
  local identity_file=".smarchives/${identity_tag}/identity.conf"

  if [[ ! -f "$identity_file" ]]; then
    # Create identity if doesn't exist
    mkdir -p ".smarchives/${identity_tag}"
    cat > "$identity_file" <<EOF
IDENTITY_TAG='$identity_tag'
IDENTITY_USER='${SESSION_IDENTITY_USER:-unknown}'
IDENTITY_SERVER='${SESSION_IDENTITY_SERVER:-unknown}'
IDENTITY_SPECTRUM='${SESSION_IDENTITY_SPECTRUM:-}'
IDENTITY_CREATED='$(date '+%Y-%m-%d %H:%M:%S')'
IDENTITY_SESSIONS=()
EOF
  fi

  # Add current session to identity if not already there
  local IDENTITY_SESSIONS
  source "$identity_file"

  local session_exists=0
  for sess in "${IDENTITY_SESSIONS[@]:-}"; do
    if [[ "$sess" == "$SESSION_NAME" ]]; then
      session_exists=1
      break
    fi
  done

  if [[ $session_exists -eq 0 ]]; then
    IDENTITY_SESSIONS+=("$SESSION_NAME")
    # Write back
    sed -i "/^IDENTITY_SESSIONS=/d" "$identity_file"
    local sessions_serialized=""
    printf -v sessions_serialized '%q ' "${IDENTITY_SESSIONS[@]}"
    echo "IDENTITY_SESSIONS=($sessions_serialized)" >> "$identity_file"
  fi

  # Update last active timestamp
  sed -i "s/^IDENTITY_LAST_ACTIVE=.*/IDENTITY_LAST_ACTIVE='$(date '+%Y-%m-%d %H:%M:%S')'/" "$identity_file"
}
```

---

## Collision Avoidance

### Namespace Strategy

```
Identity: 3src
├── Sessions: Unique names within identity
│   ├── MKNOT4 (no collision with other identities' MKNOT4)
│   └── staging
└── Workflows: Unique IDs within session
    ├── workflow_1_archive-merge
    └── workflow_2_code-review

Identity: user@4liod
├── Sessions:
│   ├── MKNOT4 (different from 3src's MKNOT4)
│   └── production
└── ...
```

**Key Points**:
1. Identities are globally unique (IDENTITY_TAG)
2. Sessions are unique within identity scope
3. Workflows are unique within session scope
4. Full path: IDENTITY_TAG/SESSION_NAME/WORKFLOW_ID

### Collision Prevention

```bash
check_session_collision() {
  local session_name="$1"
  local identity_tag="${2:-$SESSION_IDENTITY_TAG}"

  # Check if session exists in current identity
  local session_file="$SESSION_DIR/session_${session_name}.conf"

  if [[ -f "$session_file" ]]; then
    local EXISTING_IDENTITY_TAG
    source "$session_file" 2>/dev/null

    if [[ "${EXISTING_IDENTITY_TAG:-}" != "$identity_tag" ]]; then
      echo "[error] Session '$session_name' exists but belongs to different identity: ${EXISTING_IDENTITY_TAG}"
      return 1
    fi
  fi

  return 0
}
```

---

## Metadata Communication

### Archive Metadata → Session

```bash
import_archive_metadata() {
  local archive_path="$1"
  local identity_tag="${SESSION_IDENTITY_TAG:-unknown}"
  local registry_file=".smarchives/${identity_tag}/registry.jsonl"

  if [[ ! -f "$registry_file" ]]; then
    echo "[warn] No archive registry found for identity: $identity_tag"
    return 0
  fi

  # Extract archive entry from registry
  local archive_basename=$(basename "$archive_path")
  local metadata=$(python3 <<EOF
import json, sys, os
archive_name = "$archive_basename"
registry_path = "$registry_file"

with open(registry_path) as f:
    for line in f:
        entry = json.loads(line)
        if entry.get("archive_name") == archive_name:
            print(json.dumps(entry))
            sys.exit(0)
EOF
)

  if [[ -n "$metadata" ]]; then
    # Store metadata in session
    echo "$metadata" > "$SESSION_DIR/archive_metadata_${archive_basename}.json"
    echo "[info] Imported metadata for: $archive_basename"
  fi
}
```

### Session Mesodata

"Mesodata" = middle-layer metadata between micro (file-level) and macro (system-level)

```bash
generate_session_mesodata() {
  local mesodata_file="$SESSION_DIR/mesodata_${SESSION_NAME}.json"

  python3 <<EOF
import json
from datetime import datetime

mesodata = {
  "session_name": "$SESSION_NAME",
  "identity_tag": "${SESSION_IDENTITY_TAG:-unknown}",
  "state": "$SESSION_STATE",
  "workflow_count": ${WORKFLOW_COUNT:-0},
  "git_remote": "$GIT_REMOTE",
  "clone_dir": "$GIT_CLONE_DIR",
  "timestamp": datetime.now().isoformat(),
  "workflows": []
}

# Add workflow metadata
import os
workflows_dir = "$SESSION_DIR/workflows"
if os.path.exists(workflows_dir):
    for workflow_file in os.listdir(workflows_dir):
        if workflow_file.endswith(".state"):
            # Would load and add workflow metadata here
            pass

with open("$mesodata_file", "w") as f:
    json.dump(mesodata, f, indent=2)

print("[info] Generated mesodata: $mesodata_file")
EOF
}
```

---

## Implementation Checklist

### Phase 1: Basic Workflow Stack ✅ (Designed)
- [x] Workflow state file structure
- [x] create_workflow() function
- [x] pause_workflow() function
- [x] resume_workflow() function
- [x] list_workflows() function

### Phase 2: Identity Integration 📋 (Next)
- [ ] Add IDENTITY_TAG fields to session files
- [ ] Create identity.conf structure
- [ ] Implement get_identity_sessions()
- [ ] Implement update_identity_metadata()
- [ ] Add collision prevention checks

### Phase 3: Manual Save Reminder 📋
- [ ] Enhance save_session() with MANUAL_SAVE flag
- [ ] Implement show_incomplete_sessions_reminder()
- [ ] Add session switching with workflow preservation
- [ ] Test recursive workflow stacking

### Phase 4: Metadata Communication 📋
- [ ] Implement import_archive_metadata()
- [ ] Create mesodata generation
- [ ] Link smcompress.sh registry to sessions
- [ ] Add manifest placeholder support

---

## Summary

This design provides:
- ✅ **Hierarchical organization**: Identity → Session → Workflow
- ✅ **Collision avoidance**: Namespace isolation at identity level
- ✅ **Workflow stacking**: Multiple workflows per session
- ✅ **State preservation**: Pause/resume without data loss
- ✅ **Incomplete reminders**: After manual save, show incomplete sessions
- ✅ **Metadata flow**: Archive/manifest data communicated through hierarchy
- ✅ **Recursive safety**: Identity tracks sessions, sessions track workflows

Next step: Implement Phase 1 (basic workflow stack functions) in sbmerge.sh.
