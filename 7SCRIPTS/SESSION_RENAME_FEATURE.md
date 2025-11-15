# Session Rename Feature

**Date**: 2025-11-10
**Feature**: Interactive session renaming for "default" sessions
**Location**: Three save points in `sbmerge.sh`

---

## Overview

Users can now rename "default" sessions to custom names after saving, making it easier to organize and reuse multiple workflow sessions.

**Problem Solved**: Previously, when users worked with a "default" session, they couldn't rename it to a more meaningful name without manually editing session files. This made it difficult to:
- Organize multiple projects
- Remember what each session was for
- Reuse sessions with descriptive names

**Solution**: Added interactive rename prompts at all three session save points that:
- Detect when session is named "default"
- Offer to rename with custom name
- Validate session names
- Handle conflicts with existing sessions
- Clean up old "default" session file

---

## Feature Locations

The rename functionality is available at three save points:

### 1. After Aborting Push (Lines 4845-4900)

**Context**: User chooses not to proceed with git push but wants to save session for later

**User Flow**:
```
Proceed with git add/commit/push? [y/N] n
[info] Push aborted.

Save session for next run (keeps clone and patterns)? [Y/n] y
[info] Next run will reuse:
       - Repository clone: /tmp/sbmerge.xyz/clone
       - Prune patterns: 2 saved

[info] This is a 'default' session. You can save it with a custom name for easier reuse.
Rename this session? [y/N] y
Enter new session name: my-project
[info] Session renamed to 'my-project'
[info] Next time, resume with: ./scripts/sbmerge.sh --session my-project
```

### 2. After Successful Push - Update Session (Lines 4902-4960)

**Context**: Merge completed successfully, user chooses to update session for future merges

**User Flow**:
```
[info] Merge complete! What would you like to do with session 'default'?
  1) Update session (keep clone for future merges)
  2) Delete session (task complete, clean up)
Choice [1-2, default 2]: 1

[info] Session updated successfully
[info] Repository clone preserved at: /tmp/sbmerge.xyz/clone

[info] This is a 'default' session. You can save it with a custom name for easier reuse.
Rename this session? [y/N] y
Enter new session name: ongoing-work
[info] Session renamed to 'ongoing-work'
[info] Next time, resume with: ./scripts/sbmerge.sh --session ongoing-work

[info] Run script again to merge more archives into this session
```

### 3. After Failed Push - Retry Save (Lines 5059-5115)

**Context**: Push failed due to network/auth issues, user saves session to retry later

**User Flow**:
```
[error] Git push failed!

Save session to retry push later? [Y/n] y
[info] Session saved. You can:
       1. Fix network/auth issues
       2. cd /tmp/sbmerge.xyz/clone && git push
       Or rerun script with same session to continue

[info] This is a 'default' session. You can save it with a custom name for easier reuse.
Rename this session? [y/N] y
Enter new session name: pending-push
[info] Session renamed to 'pending-push'
[info] Next time, resume with: ./scripts/sbmerge.sh --session pending-push
```

---

## Session Name Validation

The rename feature includes comprehensive validation to ensure session names are valid:

### 1. Empty Name Check
```bash
Enter new session name:
[error] Session name cannot be empty
```

### 2. "default" Reserved Name Check
```bash
Enter new session name: default
[error] Cannot use 'default' as custom name
```

**Reason**: "default" is reserved for auto-created sessions. Renaming to "default" defeats the purpose.

### 3. Character Validation
```bash
Enter new session name: my project!
[error] Session name can only contain letters, numbers, hyphens, and underscores
```

**Valid characters**: `a-z A-Z 0-9 _ -`

**Invalid characters**: Spaces, special characters, symbols

**Valid examples**:
- `my-project`
- `work_session`
- `project2024`
- `temp-merge-123`

**Invalid examples**:
- `my project` (space)
- `project!` (exclamation)
- `session@work` (at symbol)

### 4. Existing Session Conflict
```bash
Enter new session name: my-project
[error] Session 'my-project' already exists
Overwrite existing session? [y/N] y
```

**Behavior**:
- If user declines overwrite: Loop back to name prompt
- If user accepts overwrite: Old session file is replaced

---

## Technical Implementation

### Rename Logic

```bash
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
```

### Key Operations

1. **Check if session is "default"**: Only offer rename for default sessions
2. **Prompt for rename**: Optional (user can decline)
3. **Validation loop**: Keep prompting until valid name provided
4. **Save old path**: Preserve original SESSION_FILE path
5. **Save with new name**: Call `save_session "$new_session_name"`
6. **Update SESSION_NAME**: Update global variable to new name
7. **Cleanup**: Remove old "default" session file if different from new file

---

## Session File Management

### Before Rename

```
/home/3src/4liod/.sbmerge_sessions/
└── session_default.conf    # Original session file
```

**Global variables**:
- `SESSION_NAME="default"`
- `SESSION_FILE="/home/3src/4liod/.sbmerge_sessions/session_default.conf"`

### After Rename to "my-project"

```
/home/3src/4liod/.sbmerge_sessions/
└── session_my-project.conf    # Renamed session file
```

**Global variables**:
- `SESSION_NAME="my-project"`
- `SESSION_FILE="/home/3src/4liod/.sbmerge_sessions/session_my-project.conf"`

**Old file**: `session_default.conf` is deleted automatically

---

## Use Cases

### Use Case 1: Multiple Projects

**Scenario**: Developer working on multiple projects, each needing its own merge session

**Workflow**:
```bash
# Project A
./scripts/sbmerge.sh git:org/projectA
# ... work, then save and rename to "projectA"

# Project B
./scripts/sbmerge.sh git:org/projectB
# ... work, then save and rename to "projectB"

# Resume Project A
./scripts/sbmerge.sh --session projectA

# Resume Project B
./scripts/sbmerge.sh --session projectB
```

### Use Case 2: Workflow Stages

**Scenario**: Different stages of work (development, testing, production)

**Workflow**:
```bash
# Development work
./scripts/sbmerge.sh git:org/repo
# ... save as "dev-merge"

# Testing integration
./scripts/sbmerge.sh git:org/repo
# ... save as "test-merge"

# Production hotfix
./scripts/sbmerge.sh git:org/repo
# ... save as "prod-hotfix"
```

### Use Case 3: Temporary vs Permanent Sessions

**Scenario**: Quick one-off merge vs long-running project

**Workflow**:
```bash
# Quick one-off - leave as "default"
./scripts/sbmerge.sh archive.zip
Rename this session? [y/N] n

# Long-running project - rename for reuse
./scripts/sbmerge.sh git:org/big-project
Rename this session? [y/N] y
Enter new session name: big-project-2024
```

---

## Session Management Commands

### List All Sessions

```bash
./scripts/sbmerge.sh --list-sessions
```

**Output**:
```
==========================================
SAVED SESSIONS
==========================================
[1] my-project
    Created: 2025-11-10 14:23:45
    Remote:  git@github.com:org/my-project.git
    Clone:   /tmp/sbmerge.abc/clone ✓

[2] ongoing-work
    Created: 2025-11-10 15:30:12
    Remote:  https://github.com/org/repo.git
    Clone:   /tmp/sbmerge.xyz/clone ✓

[3] default
    Created: 2025-11-10 16:45:33
    Remote:  git@github.com:org/temp.git
    Clone:   /tmp/sbmerge.tmp/clone ✓
```

### Resume Named Session

```bash
./scripts/sbmerge.sh --session my-project
```

**Output**:
```
==========================================
[info] RESUMING SESSION: my-project
[info] Repository clone: /tmp/sbmerge.abc/clone
[info] Remote: git@github.com:org/my-project.git
[info] Loaded 2 saved prune pattern(s):
       - *.log
       - node_modules/*
==========================================
```

### Delete Named Session

```bash
# Manual deletion
rm /home/3src/4liod/.sbmerge_sessions/session_my-project.conf
```

Or use the interactive deletion at the end of a successful merge:
```
[info] Merge complete! What would you like to do with session 'my-project'?
  1) Update session (keep clone for future merges)
  2) Delete session (task complete, clean up)
Choice [1-2, default 2]: 2
[info] Session file deleted
```

---

## Benefits

### 1. Organization
- Multiple sessions with descriptive names
- Easy to remember what each session is for
- Clear purpose for each saved session

### 2. Reusability
- Named sessions easier to find and resume
- Command completion friendlier with meaningful names
- Better documentation in scripts/automation

### 3. Clarity
- Session lists show clear purpose at a glance
- No confusion about "default" session contents
- Better team collaboration (shared session names)

### 4. Flexibility
- Can still use "default" for quick one-offs
- Option to rename is always available but never forced
- Seamless conversion from temporary to permanent workflow

---

## User Experience Design

### Principles Applied

#### 1. **Progressive Disclosure**
- Rename option only shown for "default" sessions
- Validation errors appear only when relevant
- Overwrite prompt only for existing sessions

#### 2. **Sensible Defaults**
- Rename prompt defaults to "N" (don't rename)
- Overwrite prompt defaults to "N" (don't overwrite)
- Keeps "default" behavior unless user explicitly wants custom name

#### 3. **Clear Feedback**
- Confirmation messages after successful rename
- Helpful usage message: "resume with: $0 --session <name>"
- Error messages explain what's wrong and how to fix it

#### 4. **Safety**
- Validates all input before proceeding
- Offers overwrite confirmation for existing sessions
- Cleans up old session file only after successful save

#### 5. **Consistency**
- Same rename prompt at all three save points
- Same validation rules everywhere
- Same feedback messages

---

## Error Handling

### Empty Session Name

**Input**: User presses Enter without typing anything

**Response**:
```
[error] Session name cannot be empty
```

**Action**: Loop back to name prompt

### Reserved Name

**Input**: `default`

**Response**:
```
[error] Cannot use 'default' as custom name
```

**Reason**: "default" is reserved for auto-created sessions

**Action**: Loop back to name prompt

### Invalid Characters

**Input**: `my project!@#`

**Response**:
```
[error] Session name can only contain letters, numbers, hyphens, and underscores
```

**Action**: Loop back to name prompt

### Session Already Exists

**Input**: `existing-session`

**Response**:
```
[error] Session 'existing-session' already exists
Overwrite existing session? [y/N] _
```

**If yes**: Proceed with save (overwrites old session)
**If no**: Loop back to name prompt

---

## Testing

### Syntax Validation

```bash
bash -n /var/www/3src/src/vendor/4liod/scripts/sbmerge.sh
```

**Result**: ✅ Passed (no syntax errors)

### Test Case 1: Rename Default Session

**Steps**:
1. Create default session: `./scripts/sbmerge.sh git:org/repo`
2. Abort push, choose to save
3. Accept rename prompt
4. Enter valid name: `my-project`

**Expected**:
- Session renamed to `my-project`
- Old `session_default.conf` deleted
- New `session_my-project.conf` created
- Message shows resume command

### Test Case 2: Decline Rename

**Steps**:
1. Create default session
2. Save session
3. Decline rename prompt (press 'n')

**Expected**:
- Session remains as `default`
- `session_default.conf` preserved
- Message confirms "Session kept as 'default'"

### Test Case 3: Invalid Name Recovery

**Steps**:
1. Create default session
2. Accept rename prompt
3. Enter invalid names:
   - Empty string
   - `default`
   - `my project!`
4. Finally enter valid name: `valid-name`

**Expected**:
- Error message for each invalid input
- Loop back to prompt after each error
- Successful rename after valid input

### Test Case 4: Overwrite Existing Session

**Steps**:
1. Create session and rename to `test-session`
2. Create another default session
3. Accept rename prompt
4. Enter existing name: `test-session`
5. Accept overwrite

**Expected**:
- Overwrite confirmation prompt appears
- Old `test-session` content replaced
- New session saved with same name

### Test Case 5: Resume Renamed Session

**Steps**:
1. Create and rename session to `my-project`
2. Exit script
3. Resume with: `./scripts/sbmerge.sh --session my-project`

**Expected**:
- Session loads successfully
- Clone directory preserved
- Prune patterns restored
- Remote URL correct

---

## Documentation Updates

This feature should be documented in:

1. **Script Usage Help** (`--help` flag)
   - Add information about `--session` flag
   - Explain session naming conventions

2. **README.md** (if exists)
   - Add section on session management
   - Provide examples of rename workflow

3. **User Guide**
   - Tutorial on organizing multiple sessions
   - Best practices for session naming

---

## Future Enhancements

### Possible Improvements

1. **Bulk Rename**: Rename multiple sessions at once
   ```bash
   ./scripts/sbmerge.sh --rename-session old-name new-name
   ```

2. **Session Templates**: Create session templates with pre-configured patterns
   ```bash
   ./scripts/sbmerge.sh --template nodejs
   # Auto-loads .gitignore patterns for Node.js projects
   ```

3. **Session Tags**: Add metadata tags to sessions
   ```bash
   # Save with tags
   save_session "my-project" --tags "production,hotfix,urgent"
   ```

4. **Session Search**: Search sessions by name/remote/date
   ```bash
   ./scripts/sbmerge.sh --find-sessions "project"
   ```

5. **Session Export/Import**: Share sessions between users
   ```bash
   ./scripts/sbmerge.sh --export-session my-project > session.json
   ./scripts/sbmerge.sh --import-session < session.json
   ```

---

## Status

✅ **Implemented**: Session rename at all three save points
✅ **Validated**: Syntax check passes
✅ **Ready**: For user testing

**Next**: User should test the complete rename workflow:
```bash
./scripts/sbmerge.sh git:org/repo
# ... complete workflow, save, and rename session
./scripts/sbmerge.sh --session <custom-name>
# Verify session resumes correctly
```

Expected: Renamed sessions work seamlessly across all save/load scenarios.
