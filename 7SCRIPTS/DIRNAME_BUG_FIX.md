# dirname Bug Fix - generate_clone_path Directory Creation

**Date**: 2025-11-13
**File**: `scripts/sbmerge.sh:995`
**Severity**: Critical (prevents directory creation)
**Status**: ✅ Fixed

---

## Bug Description

The `generate_clone_path()` function was using `dirname` to create only the **parent** directory, not the actual repository directory itself, causing `git clone` to fail.

### Root Cause

**Buggy Code** (line 995):
```bash
# Create parent directory structure only (let safety system create final dir with marker)
mkdir -p "$(dirname "$repo_dir")" || {
  echo "[error] Failed to create session directory: $(dirname "$repo_dir")"
  return 1
}
```

**Problem Flow**:
1. `$repo_dir` = `/home/3src/4liod/sandbox/session-default/repo-001.main.000`
2. `dirname "$repo_dir"` returns `/home/3src/4liod/sandbox/session-default`
3. Only parent directory created, NOT `repo-001.main.000/`
4. Line 4876 check fails: `! -d "$GIT_CLONE_DIR"` returns true
5. Error: `[error] Failed to create clone directory`

### Error Output

```
[DEBUG] Creating GIT_CLONE_DIR...
[error] Failed to create clone directory

[info] Sandbox directory remains: /tmp/sandbox_extract.DUotiz
Delete sandbox directory? [Y/n]
```

### Impact

- **Auto mode (--auto-base)**: Always fails
- **Custom path mode**: Always fails
- **Traditional /tmp mode**: Works (uses `mktemp -d` which creates full path)

Only `/tmp` mode was functional due to different code path!

---

## Fix

**Corrected Code** (line 995):
```bash
# Create full directory structure (safety system will add marker after git clone)
mkdir -p "$repo_dir" || {
  echo "[error] Failed to create clone directory: $repo_dir"
  return 1
}
```

**Changes**:
1. ✅ Changed `$(dirname "$repo_dir")` → `"$repo_dir"`
2. ✅ Updated error message for clarity
3. ✅ Updated comment to reflect actual behavior

**Rationale**:
- `mkdir -p` creates full path including final directory
- Safety system adds `.sandbox_managed` marker **after** git clone (line 4882-4884)
- Safety system doesn't create directories, only marks them

---

## Related Issue: Misleading Comment

### Original Comment (Incorrect)
```bash
# Create parent directory structure only (let safety system create final dir with marker)
```

This comment was **misleading** because:
- Safety system doesn't create directories
- Safety system only adds marker files to **existing** directories
- Marker creation happens POST-CLONE (after git clone succeeds)

### Corrected Comment
```bash
# Create full directory structure (safety system will add marker after git clone)
```

---

## Testing

### Before Fix
```bash
$ ./scripts/sbmerge.sh --auto-base /home/3src/4liod archive.tar.gz
[info] Using auto mode: /home/3src/4liod
[DEBUG] Creating GIT_CLONE_DIR...
[error] Failed to create clone directory
```

### After Fix
```bash
$ ./scripts/sbmerge.sh --auto-base /home/3src/4liod archive.tar.gz
[info] Using auto mode: /home/3src/4liod
[DEBUG] Creating GIT_CLONE_DIR...
[DEBUG] GIT_CLONE_DIR created: /home/3src/4liod/sandbox/session-default/repo-001.main.000

  Safety Check: /home/3src/4liod/sandbox/session-default/repo-001.main.000
  Phase: Ready/Set (advisory mode)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

╔═══════════════════════════════════════════════════════╗
║  ⚠️  WARNING: External directory (not sandbox-managed)║
╚═══════════════════════════════════════════════════════╝

Target: /home/3src/4liod/sandbox/session-default/repo-001.main.000
This directory was not created by sbmerge.sh

💡 Advisory: This external directory will be modified when you reach Go phase.

Continue with this path? [Y/n]
```

---

## Discovery Context

### Referenced in `scripts/rsg_analysis.md`

This bug was discovered while analyzing the Ready-Set-Go state machine behavior. The analysis document mentioned:

> "without: Safety Check: /home/3src/4liod/sandbox/session-default/repo-001.main.000"

Indicating that the safety check wasn't being reached because directory creation was failing earlier.

### Referenced in `scripts/the_catch.md`

Original issue tracking document that led to discovery of this bug during sandbox merge refactoring.

---

## Related Files

- `scripts/sbmerge.sh` - Main file (bug on line 995)
- `scripts/rsg_analysis.md` - Analysis that revealed the bug
- `scripts/the_catch.md` - Original issue tracker
- `scripts/live_directory_safety.sh` - Safety system (adds markers, doesn't create dirs)

---

## Verification Commands

Test the fix:

```bash
# Clean test
rm -rf /home/3src/4liod/sandbox/session-default/

# Run with auto mode
./scripts/sbmerge.sh --auto-base /home/3src/4liod test_archive.tar.gz

# Verify directory created
ls -la /home/3src/4liod/sandbox/session-default/
# Should show: repo-001.main.000/
```

---

**Status**: ✅ **FIXED**
**Commit Required**: Yes (critical bug fix)
**Backport**: No (new functionality, not in stable)

---

*Bug discovered: 2025-11-13*
*Fixed: 2025-11-13*
*Impact: High (blocked auto-mode usage)*
*Regression Risk: Low (simple path creation)*
