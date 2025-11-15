# Answer to Your Question About /tmp Safety Check

## Your Question

> "when we read 'This directory was not created by sbmerge.sh' and prompt for a backup on /tmp, is it reusing the same /tmp used earlier or it's a new ?"

## Short Answer

**It was checking the WRONG directory entirely.** The script was checking `/tmp` (the system temporary directory) instead of the actual clone directory `/tmp/sandbox_repo.XXXXXX`. This was a bug that has now been fixed.

## What Was Actually Happening

### The Bug

1. **Script creates**: `/tmp/sandbox_repo.ss2OT3` (unique subdirectory)
2. **Safety check examines**: `/tmp` (the parent directory)
3. **Result**: False warning about `/tmp` being an "unmanaged external directory"

This is like asking if your garage is safe when you should be checking if your parking spot is safe.

### Why It Was Confusing

The warning message said:
```
⚠️  WARNING: External directory (not sandbox-managed)
Target: /tmp
This directory was not created by sbmerge.sh.
Create backup before merge? [Y/n]
```

You were rightfully confused because:
- You didn't ask to work in `/tmp` directly
- The script creates a **subdirectory** in `/tmp`
- But it was checking `/tmp` itself (system directory)

## The Fix Applied

### Changed Line 4429 (Previously 4424)

**Before (WRONG)**:
```bash
# Safety check for live directory before cloning
safety_check_before_merge "$CLONE_BASE_PATH" "$SESSION_NAME"
# This checks: /tmp
```

**After (CORRECT)**:
```bash
# Safety check for live directory before cloning
# Check the actual clone directory, not its parent (CLONE_BASE_PATH)
safety_check_before_merge "$GIT_CLONE_DIR" "$SESSION_NAME"
# This checks: /tmp/sandbox_repo.XXXXXX
```

### Added Line 4405 (Marking as Managed)

```bash
# Mark the newly-created directory as managed by sbmerge.sh
# This prevents false "unmanaged directory" warnings in safety checks
create_managed_directory "$GIT_CLONE_DIR" "$SESSION_NAME"
```

This creates a marker file: `/tmp/sandbox_repo.XXXXXX/.sbmerge_managed`

## Behavior After Fix

### What Happens Now:

1. **Create Directory**:
   ```bash
   GIT_CLONE_DIR=$(mktemp -d /tmp/sandbox_repo.XXXXXX)
   # Creates: /tmp/sandbox_repo.ss2OT3
   ```

2. **Mark as Managed**:
   ```bash
   create_managed_directory "$GIT_CLONE_DIR" "$SESSION_NAME"
   # Creates: /tmp/sandbox_repo.ss2OT3/.sbmerge_managed
   ```

3. **Safety Check**:
   ```bash
   safety_check_before_merge "$GIT_CLONE_DIR" "$SESSION_NAME"
   # Checks: /tmp/sandbox_repo.ss2OT3 (CORRECT!)
   # Finds: .sbmerge_managed marker
   # Result: SAFE_MANAGED ✅
   ```

4. **Output**:
   ```
   [DEBUG] GIT_CLONE_DIR created: /tmp/sandbox_repo.ss2OT3
   [info] Created managed directory: /tmp/sandbox_repo.ss2OT3

   ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
     Safety Check: /tmp/sandbox_repo.ss2OT3
   ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

   ✅ Target is managed by sbmerge (safe)
   [info] Cloning into /tmp/sandbox_repo.ss2OT3 ...
   ```

**No more false warnings! No more confusing prompts!**

## To Answer Your Specific Question

> "is it reusing the same /tmp used earlier or it's a new ?"

**Neither!** It was a logic error:

- **What you thought**: Maybe it's checking the actual clone directory
- **What it was doing**: Checking the parent `/tmp` directory (wrong!)
- **What it should do**: Check the actual clone directory (fixed!)

The `/tmp` in the warning was:
- ✅ The same system `/tmp` directory on your machine
- ❌ Not the clone directory `/tmp/sandbox_repo.XXXXXX`
- ❌ Not a "new" /tmp

It was checking the wrong thing entirely.

## Technical Details

### Variables Involved

```bash
CLONE_BASE_PATH="/tmp"              # Configuration: where to create clones
GIT_CLONE_DIR="/tmp/sandbox_repo.XXXXXX"  # Runtime: actual clone location
```

### The Logic Error

The code confused:
- **Configuration variable** (CLONE_BASE_PATH) - where to put things
- **Runtime variable** (GIT_CLONE_DIR) - what was actually created

Safety checks must operate on **runtime directories**, not configuration paths.

### Why This Wasn't Caught Earlier

The bug was subtle because:
1. `/tmp` always exists (system directory)
2. It's plausible that user might want to work directly in `/tmp`
3. The warning was just a warning, not a hard error
4. But it was confusing and logically incorrect

## Test Results

### Safety Check Fix Tests: 9/9 Passed ✅

```
=== Test 1: System /tmp Detection ===
  ✅ /tmp correctly detected as DANGER_CURRENT (we're in /tmp)

=== Test 2: New Directory Detection ===
  ✅ Nonexistent directory correctly detected as SAFE_NEW

=== Test 3: Managed Directory Creation ===
  ✅ Managed marker file created
  ✅ Managed directory correctly detected as SAFE_MANAGED

=== Test 4: Unmanaged Existing Directory ===
  ✅ Unmanaged existing directory correctly detected as WARNING_EXTERNAL

=== Test 5: Fix Scenario Simulation ===
  ✅ Fix scenario: Directory correctly marked and detected as SAFE_MANAGED

=== Test 6: Marker File Metadata ===
  ✅ Marker file contains session name
  ✅ Marker file contains username
  ✅ Marker file contains creation timestamp
```

### Multi-Way Merge Tests: 33/33 Passed ✅

All existing functionality still works correctly.

## Impact

### Before Fix
- ❌ False warning about system `/tmp` directory
- ❌ Asking to backup `/tmp` (confusing!)
- ❌ Checking wrong directory
- ❌ User confusion: "What /tmp is this?"

### After Fix
- ✅ Checks actual clone directory
- ✅ Recognizes self-managed directories
- ✅ No false warnings
- ✅ Clear, correct messaging
- ✅ Smooth workflow

## Files Modified

1. **sbmerge.sh** (2 lines changed):
   - Line 4405: Added `create_managed_directory()` call
   - Line 4429: Changed target from `CLONE_BASE_PATH` to `GIT_CLONE_DIR`

## Summary

Your question revealed a logic error where the safety check was examining the parent directory (`/tmp`) instead of the actual target directory (`/tmp/sandbox_repo.XXXXXX`). This has been fixed by:

1. Marking the clone directory as managed immediately after creation
2. Checking the correct directory (GIT_CLONE_DIR instead of CLONE_BASE_PATH)

The `/tmp` you saw in the warning was the real system `/tmp`, but it shouldn't have been checked at all - the script should check its own created subdirectory instead.

## Related Documentation

- **SAFETY_CHECK_FIX_SUMMARY.md** - Detailed technical explanation
- **test_safety_check_fix.sh** - Test suite (9/9 tests passing)
- **live_directory_safety.sh** - Safety check implementation
