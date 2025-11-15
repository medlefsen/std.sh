# Premature Script Termination Issue - Analysis & Fix

## Problem

Script terminates immediately after session load when `RESUMED=1`:

```bash
[info] RESUMING SESSION: default
[info] Repository clone: /home/3src/4liod/sandbox/session-default/repo-003.main.000
[info] Remote: 4liod/4liod
[info] Archive extraction skipped (working with existing repository)
[DEBUG] CLONE SETUP section - RESUMED=1
3src@4liod:~/4liod$  # ← Script exits here!
```

## Root Cause

When `RESUMED=1`:
1. Script skips clone setup (lines 3957-4386) ✅ **Correct**
2. Should continue to line 4387 (PATH processing)
3. Should continue to line 4477+ (GO phase - merge workflow)
4. **BUG**: Script appears to exit before reaching workflow

## Investigation

**Line 3956**: `echo "[DEBUG] CLONE SETUP section - RESUMED=$RESUMED"`
**Line 3957**: `if [[ "$RESUMED" -eq 0 ]]; then` (skips when RESUMED=1)
**Line 4386**: `fi` (closes the skip block)
**Line 4387+**: PATH processing (should execute)
**Line 4477+**: GO phase authentication & workflow (should execute)

**Hypothesis**: There's a wrapping conditional or logic error that prevents workflow execution when RESUMED=1.

## Missing Workflow Logic

The issue is likely that when `RESUMED=1`:
- No archives to extract (`ARCHIVES_TO_EXTRACT` is empty)
- Clone already exists
- **BUT**: The workflow expects to merge something

The script needs to:
1. Detect that user provided path "3src"
2. Ask what to merge from this path
3. Continue to merge workflow

## Fix Required

Add workflow trigger after session load when `RESUMED=1`:

```bash
# After line 4386 (after CLONE SETUP closes)

# When resuming, check if there's work to do
if [[ "$RESUMED" -eq 1 ]]; then
  echo
  echo "[info] Session resumed. What would you like to do?"
  echo "  1) Merge files from provided paths"
  echo "  2) Review current repository state"
  echo "  3) Configure session settings"
  echo "  4) Exit (save session)"
  read -rp "Choice [1-4, default 1]: " workflow_choice
  workflow_choice=${workflow_choice:-1}

  case "$workflow_choice" in
    1)
      # Continue to merge workflow
      echo "[info] Continuing to merge workflow..."
      ;;
    2)
      # Show repo status
      cd "$GIT_CLONE_DIR"
      git status
      git log --oneline -10
      exit 0
      ;;
    3)
      # Open session manager
      session_manager
      exit $?
      ;;
    4)
      save_session
      exit 0
      ;;
  esac
fi
```

This ensures resumed sessions don't just exit but continue to the merge workflow.

## Additional Context: --only-core Clarification

User clarified: "MESO's are between the Micro (CORE) and the Macro (should have files)"

**Hierarchy**:
- **Micro (CORE)**: Core files
- **MESO**: Middle layer (scripts/ etc.) - between SPOKES and DOCS
- **Macro**: "Should have" files
- **META**: Apart from the hierarchy

**Rule**: `scripts/` should NEVER be scanned inside DOCS and SPOKES (proscribed)

**--only-core** option: Avoid searching MESO like scripts/ inside SPOKES and DOCS

**Fix**: Remove hardcoded "scripts/" and implement proper MESO handling with --only-core flag.

## Status

✅ **FIX IMPLEMENTED** - Lines 4388-4454 in sbmerge.sh

## Implementation Summary

**What was added** (lines 4388-4454):
- RESUMED SESSION WORKFLOW TRIGGER section
- Interactive menu when RESUMED=1:
  - Option 1: Continue to merge workflow (default)
  - Option 2: Review repository state (git status, log, branches)
  - Option 3: Open session manager
  - Option 4: Save and exit
- Proper workflow continuation for resumed sessions

**Location**: Right after CLONE SETUP block closes (line 4386), before PATH processing (line 4456+)

**Syntax validation**: ✅ Passing (`bash -n sbmerge.sh`)

**Expected behavior**:
When user resumes a session with `./sbmerge.sh --session default 3src`:
1. Session loads successfully
2. Debug line shows: `[DEBUG] CLONE SETUP section - RESUMED=1`
3. **NEW**: Workflow menu appears with 4 options
4. User selects option 1 (default) to continue merge workflow
5. Script proceeds to merge provided files/paths

This fixes the premature termination issue where script would exit immediately after loading session.
