# Session Management Improvements Plan

## User Requirements

Based on the conversation, we need to implement:

### 1. **Session Variable Persistence** ✅ COMPLETED
- [x] Save AUTH_KEY_PATH (SSH key file path from authentication choice #2)
- [x] Save PATHS_TO_ADD array (directories added to PATH for "should have" files)
- [x] Already saved: GIT_REMOTE, AUTH_MODE, AUTH_REMOTE

### 2. **Resume Behavior Enhancement** 🚧 IN PROGRESS
When resuming a session, skip the menu and go directly to the main workflow:
- Current: Shows menu → user navigates → workflow
- Desired: Loads session → directly to workflow

**Implementation**: Add flag to detect resume and bypass menu selection

### 3. **Session Settings Submenu** 📋 PENDING
Create dedicated submenu in main session menu to view/edit saved settings:
- View all saved parameters
- Edit individual settings without full workflow
- Update session configuration

### 4. **Enhanced Session Listing** 📋 PENDING
When listing sessions, show all key parameters to help choose the right one:
- Session name
- Git remote URL
- Auth mode
- SSH key path (if used)
- PATH additions
- Clone directory path
- Clone path mode (tmp/rdpath/custom)
- Last modified date
- Status (clone exists/missing)

**Format**: Table with columns for easy scanning

### 5. **Non-Empty Directory Handling** 🐛 CRITICAL BUG
**Problem**:
```
✅ Target is sandbox-managed directory (safe)
[info] Cloning into /tmp/sandbox_repo.5oE2xz ...
fatal: destination path '/tmp/sandbox_repo.5oE2xz' already exists and is not an empty directory.
```

**Root Cause**:
- Directory was created in previous run
- It's marked as SAFE_MANAGED (safety check passes)
- But git clone requires empty directory
- No cleanup of stale directories

**Solution**:
1. Before git clone, check if GIT_CLONE_DIR is empty
2. If not empty and SAFE_MANAGED:
   - Ask user if they want to clean it
   - Or detect it's a resumed session and reuse existing clone (skip git clone)
3. If resuming, should NOT clone again - just use existing repo

### 6. **SESSION_NAME Bug** 🐛 CRITICAL BUG
**Problem**: User reports being in session 'MKNOT4' but script shows 'default' at end

**Symptom**:
```
[info] (Referenced by session 'default')
```
When it should say:
```
[info] (Referenced by session 'MKNOT4')
```

**Possible causes**:
- SESSION_NAME not properly loaded from session file
- SESSION_NAME being reset after load
- SESSION_NAME not being passed through workflow

**Investigation needed**: Trace SESSION_NAME through entire workflow

## Implementation Priority

### Phase 1 (Critical Bugs)
1. ✅ Session variable persistence (AUTH_KEY_PATH, PATHS_TO_ADD)
2. 🚧 Fix SESSION_NAME preservation bug
3. 🚧 Fix non-empty directory fatal error before git clone

### Phase 2 (User Experience)
4. Resume behavior (skip menu)
5. Enhanced session listing

### Phase 3 (Advanced Features)
6. Session settings submenu

## Technical Details

### Session File Structure (After Changes)
```bash
# Sandbox Merge Session: <name>
# Created: <timestamp>
# Last Modified: <timestamp>
# State: [initialized|cloning|merging|completed]
# Identity: <user>@<server> → <spectrum>

SESSION_NAME='<name>'
SESSION_STATE='<state>'
SESSION_IDENTITY_USER='<user>'
SESSION_IDENTITY_SERVER='<server>'
SESSION_IDENTITY_SPECTRUM='<spectrum>'

# Clone configuration
CLONE_PATH_MODE='<tmp|rdpath|custom>'
CLONE_BASE_PATH='<path>'
GIT_CLONE_DIR='<path>'
GIT_REMOTE='<url>'
AUTH_MODE='<ssh-default|ssh-key|https-pat|deploy-key|auto>'
AUTH_REMOTE='<transformed-url>'
AUTH_KEY_PATH='<path-to-ssh-key>'  # NEW

# PATH additions for "should have" files
PATHS_TO_ADD=(<paths>)  # NEW

# Repository registry
REPO_ID='<id>'

PROCESSED_ARCHIVES=(<archives>)
PENDING_ARCHIVES=(<archives>)
PRUNE_PATTERNS=(<patterns>)
```

### Resume Workflow Logic

**Current Flow**:
1. Script starts
2. Checks if session exists
3. Shows session selection menu
4. User selects or resumes
5. Workflow begins

**Desired Flow (Resume)**:
1. Script starts with session name
2. Loads session file
3. Sets RESUMED=1
4. **Skips menu** (NEW)
5. Checks if GIT_CLONE_DIR exists and has content
6. If has content:
   - Reuses existing clone (skip git clone)
   - Proceeds to merge workflow
7. If empty or missing:
   - Performs git clone
   - Proceeds to merge workflow

**Desired Flow (New Session)**:
1. Script starts without session or with new name
2. Shows authentication setup
3. Performs git clone
4. Saves session
5. Proceeds to merge workflow

### Non-Empty Directory Handling

**Before Git Clone Section** (around line 4430):
```bash
# Check if directory already has content (resumed session)
if [[ -d "$GIT_CLONE_DIR" ]] && [[ -n "$(ls -A "$GIT_CLONE_DIR" 2>/dev/null)" ]]; then
  # Directory is not empty

  if [[ "$RESUMED" -eq 1 ]]; then
    # This is a resumed session - directory should have previous clone
    echo "[info] Resumed session detected - using existing repository"
    echo "[info] Repository: $GIT_CLONE_DIR"

    # Skip git clone - repository already exists from previous run
    # Proceed directly to merge workflow
  else
    # New session but directory is not empty (stale from failed previous run?)
    echo "[warn] Target directory exists and is not empty: $GIT_CLONE_DIR"
    echo "[warn] This may be from a failed previous run"

    if [[ -f "$GIT_CLONE_DIR/.sbmerge_managed" ]]; then
      echo "[warn] Directory is marked as sandbox-managed"
      read -rp "Clean directory and re-clone? [Y/n] " clean_choice
      clean_choice=${clean_choice:-y}

      if [[ "$clean_choice" =~ ^[Yy] ]]; then
        echo "[info] Cleaning directory..."
        rm -rf "${GIT_CLONE_DIR:?}"/*
        rm -rf "${GIT_CLONE_DIR:?}"/.[!.]*
        create_managed_directory "$GIT_CLONE_DIR" "$SESSION_NAME"
      else
        echo "[error] Cannot proceed with non-empty directory"
        exit 1
      fi
    else
      echo "[error] Directory not managed by sbmerge - cannot clean safely"
      exit 1
    fi
  fi
fi

# Only perform git clone if directory is empty
if [[ ! -d "$GIT_CLONE_DIR/.git" ]]; then
  echo "[info] Cloning into $GIT_CLONE_DIR ..."
  # ... existing git clone code ...
else
  echo "[info] Using existing git repository"
fi
```

## Testing Plan

1. **Test session persistence**:
   - Create session with SSH key path
   - Add PATH entries
   - Save and resume
   - Verify all values preserved

2. **Test resume behavior**:
   - Create and save session
   - Resume without archives
   - Should skip menu, go directly to workflow
   - Repository should be reused (no re-clone)

3. **Test SESSION_NAME preservation**:
   - Create session 'TEST123'
   - Perform operations
   - Verify all messages show 'TEST123', not 'default'

4. **Test non-empty directory**:
   - Create session, clone repo
   - Interrupt before completion
   - Resume session
   - Should detect existing clone and reuse it

5. **Test enhanced listing**:
   - Create multiple sessions with different configs
   - List sessions
   - Verify all parameters displayed correctly

## Files to Modify

1. ✅ `sbmerge.sh` - save_session() - Add AUTH_KEY_PATH, PATHS_TO_ADD
2. ✅ `sbmerge.sh` - load_session() - Load new variables with defaults
3. 🚧 `sbmerge.sh` - Pre-clone section - Handle non-empty directories
4. 📋 `sbmerge.sh` - Resume logic - Skip menu when RESUMED=1
5. 📋 `sbmerge.sh` - list_sessions() - Enhanced display
6. 📋 New: `session_settings_menu.sh` - Dedicated settings viewer/editor

## Related Issues

- Safety check now correctly marks directories as managed
- Safety check now checks correct directory (GIT_CLONE_DIR not CLONE_BASE_PATH)
- Multi-way merge system fully implemented and tested

## Success Criteria

- [x] AUTH_KEY_PATH and PATHS_TO_ADD saved and loaded correctly
- [ ] Resume goes directly to workflow without menu
- [ ] Non-empty directory doesn't cause fatal error
- [ ] SESSION_NAME preserved throughout entire workflow
- [ ] Session listing shows all relevant parameters
- [ ] Settings submenu allows viewing/editing session config
- [ ] All existing functionality continues to work
