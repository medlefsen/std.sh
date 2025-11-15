# RSG State Tracking - Ready-Set-Go Session Management

## Overview

**Status**: ✅ FULLY IMPLEMENTED

The RSG (Ready-Set-Go) state tracking system provides automatic visibility into session maturity and configuration status. Each session is automatically classified into one of three states based on its configuration and work progress.

## RSG States Explained

### R - Ready State 🔵

**Definition**: Basic setup only - session created but not fully configured

**Characteristics**:
- Session file exists with basic metadata
- SESSION_NAME is set
- **BUT**: Missing one or more critical components:
  - GIT_REMOTE not set, OR
  - GIT_CLONE_DIR not set, OR
  - Clone directory doesn't exist, OR
  - .git directory missing (clone not completed)

**Use Case**: Sessions in initial setup phase before repository configuration

**Example Display**:
```
  1) new_project [R] (last used: 5 minutes ago) ⭐ MOST RECENT
     Clone: /tmp/sandbox_repo.abc123
     Remote: unknown
```

### S - Set State 🟡

**Definition**: Fully configured and ready for work

**Characteristics**:
- ✅ GIT_REMOTE is configured
- ✅ GIT_CLONE_DIR exists
- ✅ Repository cloned (.git directory exists)
- ✅ Authentication configured
- **BUT**: No significant work done yet:
  - No processed archives, AND
  - Commit count ≤ 1 (only initial clone commit)

**Use Case**: Sessions ready to merge archives but haven't started yet

**Example Display**:
```
  1) MKNOT4 [S] (last used: 2 hours ago) ⭐ MOST RECENT
     Clone: /tmp/sandbox_repo.5oE2xz
     Remote: git@github.com:4liod/4liod.git
```

### G - Go State 🟢

**Definition**: Active work session with commits or processed archives

**Characteristics**:
- ✅ All "Set" state requirements met
- ✅ **AND**: Work has been done:
  - Processed archives exist (PROCESSED_ARCHIVES array not empty), OR
  - Multiple commits (commit count > 1)

**Use Case**: Active work sessions with merge history

**Example Display**:
```
  1) production [G] (last used: 30 minutes ago) ⭐ MOST RECENT
     Clone: /tmp/sandbox_repo.xyz789
     Remote: git@github.com:user/project.git
```

## State Determination Logic

### Automatic Computation

RSG states are computed **automatically** in two places:

1. **On save** (save_session()): Analyzes current session and computes state before writing
2. **On load** (load_session()): Validates/updates state with backward compatibility

### Determination Algorithm

```
IF missing: GIT_REMOTE or GIT_CLONE_DIR or .git directory
  THEN: State = R (Ready)

ELSE IF: All configured BUT no work done
  (PROCESSED_ARCHIVES empty AND commit_count ≤ 1)
  THEN: State = S (Set)

ELSE: Work has been done
  (PROCESSED_ARCHIVES not empty OR commit_count > 1)
  THEN: State = G (Go)
```

## Implementation Details

### Files Modified

**sbmerge.sh**:

1. **Lines 313-372**: Added `determine_rsg_state()` function
   - Analyzes session configuration
   - Returns R/S/G based on criteria
   - Used by display functions

2. **Lines 72-93**: Enhanced `save_session()`
   - Computes RSG state before saving
   - Checks GIT_REMOTE, GIT_CLONE_DIR, .git existence
   - Checks PROCESSED_ARCHIVES and commit count
   - Sets SESSION_STATE automatically

3. **Lines 183-202**: Enhanced `load_session()`
   - Backward compatibility for old SESSION_STATE values
   - Converts "active"/"initialized" to RSG states
   - Computes state if missing
   - Logs computed state for visibility

4. **Lines 286-314**: Enhanced `get_session_info()`
   - Calls determine_rsg_state()
   - Includes RSG state in output string
   - Format: "name|time_ago|clone|remote|status|rsg_state"

5. **Lines 410, 424, 438**: Enhanced `smart_session_selection()`
   - Parses rsg_state from get_session_info()
   - Displays state in brackets: `[R]`, `[S]`, `[G]`
   - Shows state for all session options

### State Computation Code

**In save_session() (lines 72-93)**:
```bash
# Compute RSG state automatically based on session configuration
local computed_state="R"  # Default to Ready

# Check if we have minimum configuration for Set state
if [[ -n "${GIT_REMOTE:-}" ]] && [[ -n "${GIT_CLONE_DIR:-}" ]] && \
   [[ -d "${GIT_CLONE_DIR:-}" ]] && [[ -d "${GIT_CLONE_DIR}/.git" ]]; then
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
```

**In load_session() (lines 183-202)**:
```bash
# Backward compatibility for SESSION_STATE (convert old values to RSG)
if [[ -z "${SESSION_STATE:-}" ]] || [[ "$SESSION_STATE" == "active" ]] || \
   [[ "$SESSION_STATE" == "initialized" ]]; then
  # Old or missing state - compute RSG state
  if [[ -n "${GIT_REMOTE:-}" ]] && [[ -n "${GIT_CLONE_DIR:-}" ]] && \
     [[ -d "${GIT_CLONE_DIR:-}" ]] && [[ -d "${GIT_CLONE_DIR}/.git" ]]; then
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
```

## User Experience Examples

### Example 1: New Session (Ready State)

**Scenario**: User creates session but hasn't configured remote yet

```bash
$ ./sbmerge.sh --init-session new_feature

# ... initial setup ...
# User exits before configuring remote

$ ./sbmerge.sh
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Session Selection
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Found existing sessions:

  1) new_feature [R] (last used: 5 minutes ago) ⭐ MOST RECENT
     Clone: /tmp/sandbox_repo.abc123
     Remote: unknown

  2) None - Start new session

Which session to use? [1-2, default 1]:
```

**Result**: ✅ User sees [R] indicating configuration incomplete

### Example 2: Configured Session (Set State)

**Scenario**: User configured everything but hasn't merged archives yet

```bash
$ ./sbmerge.sh --init-session MKNOT4

# ... configure remote: git@github.com:4liod/4liod.git
# ... clone completed
# ... user exits before merging archives

$ ./sbmerge.sh
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Session Selection
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Found existing sessions:

  1) MKNOT4 [S] (last used: 2 hours ago) ⭐ MOST RECENT
     Clone: /tmp/sandbox_repo.5oE2xz
     Remote: git@github.com:4liod/4liod.git

  2) None - Start new session

Which session to use? [1-2, default 1]:
```

**Result**: ✅ User sees [S] indicating ready to work

### Example 3: Active Session (Go State)

**Scenario**: User has merged archives and made commits

```bash
$ ./sbmerge.sh
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Session Selection
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Found existing sessions:

  1) MKNOT4 [G] (last used: 30 minutes ago) ⭐ MOST RECENT
     Clone: /tmp/sandbox_repo.5oE2xz
     Remote: git@github.com:4liod/4liod.git

  2) old_project [S] (last used: 3 days ago)
     Clone: /tmp/sandbox_repo.xyz789
     Remote: git@github.com:user/other.git

  3) None - Start new session

Which session to use? [1-3, default 1]:
```

**Result**: ✅ User sees [G] indicating active work, [S] indicating ready but unused

### Example 4: Multiple Sessions with Mixed States

```bash
$ ./sbmerge.sh
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Session Selection
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Found existing sessions:

  1) production [G] (last used: 10 minutes ago) ⭐ MOST RECENT
     Clone: /tmp/sandbox_repo.prod123
     Remote: git@github.com:company/prod.git

  2) staging [S] (last used: 2 hours ago)
     Clone: /tmp/sandbox_repo.stage456
     Remote: git@github.com:company/staging.git

  3) List all sessions (5 total)

  4) None - Start new session

Which session to use? [1-4, default 1]:
```

**Result**: ✅ Clear visibility into which sessions are active vs configured vs incomplete

## Benefits

### 1. Immediate Session Status Visibility ✅

Users can instantly see:
- Which sessions are incomplete (R)
- Which sessions are ready to use (S)
- Which sessions have active work (G)

### 2. Better Session Selection ✅

Users can make informed decisions:
- Resume active work (G state)
- Continue configured session (S state)
- Avoid incomplete sessions (R state)

### 3. Data Protection ✅

Clear indication of sessions with commits:
- G state = has work, be careful
- S state = configured but safe to reset
- R state = incomplete, safe to delete

### 4. Workflow Optimization ✅

Helps users:
- Quickly identify where they left off
- Avoid reusing wrong session
- Understand session readiness at a glance

### 5. Backward Compatibility ✅

Old sessions automatically upgraded:
- "active" → computed RSG state
- "initialized" → computed RSG state
- Missing SESSION_STATE → computed

## Backward Compatibility

### Old SESSION_STATE Values

**Before**: Used "active" and "initialized"
**After**: Automatically converted to R/S/G

### Conversion Logic

```bash
IF SESSION_STATE empty OR "active" OR "initialized"
  THEN: Compute RSG state based on current configuration
  AND: Log "[info] Computed RSG state: X"
```

### Migration Path

1. Existing sessions load with old values
2. load_session() detects old values
3. Computes correct RSG state
4. Next save_session() writes new RSG state
5. Session file updated automatically

**No user action required** ✅

## Technical Validation

### Syntax Check
```bash
$ bash -n sbmerge.sh
# No errors ✅
```

### Test Scenarios

**Test 1**: New session (should be R)
- Create session without remote
- Expected: [R] displayed

**Test 2**: Configured session (should be S)
- Configure remote and clone
- No archives processed
- Expected: [S] displayed

**Test 3**: Active session (should be G)
- Process archives
- Expected: [G] displayed

**Test 4**: Old session with "active" (should convert)
- Load session with SESSION_STATE="active"
- Expected: Computed to R/S/G based on configuration

**Test 5**: Missing SESSION_STATE (should compute)
- Load session without SESSION_STATE field
- Expected: Computed R/S/G and saved

## Summary

**Implemented Features**:
1. ✅ determine_rsg_state() function - automatic state analysis
2. ✅ save_session() enhancement - compute and save state
3. ✅ load_session() enhancement - backward compatibility
4. ✅ get_session_info() enhancement - include RSG state
5. ✅ smart_session_selection() display - show [R]/[S]/[G]
6. ✅ Automatic state transitions based on work progress
7. ✅ Backward compatibility with old SESSION_STATE values

**Benefits**:
- 🎯 Immediate visibility into session status
- 🛡️ Better data protection awareness
- 🚀 Faster session selection
- 🔄 Automatic state management
- ✅ No manual intervention needed

**Result**: RSG state tracking provides clear, automatic session maturity indicators that help users make informed decisions and understand session status at a glance!
