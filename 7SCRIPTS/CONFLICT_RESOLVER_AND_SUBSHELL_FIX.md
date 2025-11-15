# Conflict Resolver and Subshell Variable Fix

**Date**: 2025-11-10
**Issues Fixed**:
1. Unbound variable `added_to_git` at line 1909
2. Missing human conflict resolver interface

---

## Issue 1: Unbound Variable in sync_rdpath_bidirectional()

### Symptom
```bash
╔════════════════════════════════════════════════════════╗
║  Synchronization Summary                               ║
╚════════════════════════════════════════════════════════╝
./scripts/sbmerge.sh: line 1909: added_to_git: unbound variable
```

### Root Cause: Bash Subshell Variable Scoping

The `sync_rdpath_bidirectional()` function used **process substitution** with while loops:

```bash
# BEFORE (BROKEN):
declare -a added_to_git
while IFS= read -r rdpath_file; do
  added_to_git+=("$rel_path")  # Modified inside subshell
done < <(find "$rdpath_dir" -type f)  # Process substitution creates subshell

echo "${#added_to_git[@]}"  # ❌ Unbound! Array was modified in subshell
```

**Why this fails**:
- Process substitution `< <(command)` creates a **subshell** for the loop
- Variables modified inside a subshell **don't persist** to the parent shell
- With `set -euo pipefail`, accessing unbound variables is fatal

### Fix: Use Temporary Files Instead of Process Substitution

```bash
# AFTER (FIXED):
local added_to_git_count=0  # Use counter instead of array

# Write to temp file first
local rdpath_files_tmp=$(mktemp)
find "$rdpath_dir" -type f 2>/dev/null > "$rdpath_files_tmp"

# Read from temp file (no subshell)
while IFS= read -r rdpath_file; do
  ((added_to_git_count++))  # Modified in parent shell context
done < "$rdpath_files_tmp"  # Direct file redirection (no subshell)
rm -f "$rdpath_files_tmp"

echo "$added_to_git_count"  # ✓ Works! Variable persists
```

**Why this works**:
- Direct file redirection `< file` doesn't create a subshell
- Counter increments persist to parent shell
- Temporary file cleaned up after use

### Files Modified

**Function**: `sync_rdpath_bidirectional()` (lines 1780-1945)

**Changes**:
1. **Lines 1799-1803**: Changed from arrays to counters
   - `declare -a added_to_git` → `local added_to_git_count=0`
   - Same for: `added_to_rdpath`, `conflicts_resolved`, `conflicts_manual`

2. **Lines 1809-1832**: Phase 1 (RDPATH → Git)
   - Added temp file: `rdpath_files_tmp=$(mktemp)`
   - Changed: `added_to_git+=("$rel_path")` → `((added_to_git_count++))`
   - Changed loop input: `< <(find ...)` → `< "$rdpath_files_tmp"`

3. **Lines 1839-1862**: Phase 2 (Git → RDPATH)
   - Added temp file: `git_files_tmp=$(mktemp)`
   - Changed: `added_to_rdpath+=("$rel_path")` → `((added_to_rdpath_count++))`
   - Changed loop input: `< <(find ...)` → `< "$git_files_tmp"`

4. **Lines 1869-1921**: Phase 3 (Conflict Resolution)
   - Added temp file: `conflict_files_tmp=$(mktemp)`
   - Changed: `conflicts_resolved+=("$rel_path")` → `((conflicts_resolved_count++))`
   - Changed: `conflicts_manual+=("$rel_path")` → `((conflicts_manual_count++))`
   - Changed loop input: `< <(find ...)` → `< "$conflict_files_tmp"`

5. **Lines 1928-1931**: Summary output
   - Changed: `${#added_to_git[@]}` → `$added_to_git_count`
   - Same for all other arrays → counters

6. **Line 1940**: Return status check
   - Changed: `${#conflicts_manual[@]}` → `$conflicts_manual_count`

---

## Issue 2: Missing Conflict Resolver Interface

### Symptom
```
  ⚠️  Conflict: build_nav/SM_SM.tsv
      ⚠️  Manual resolution required
         Created: build_nav/SM_SM.tsv.git and build_nav/SM_SM.tsv.rdpath

╔════════════════════════════════════════════════════════╗
║  Synchronization Summary                               ║
╚════════════════════════════════════════════════════════╝
```

Script detects conflicts but **skips the interactive resolver** and continues to the next phase.

### Root Cause: Missing Return Status Check

At line 4531, the script called `sync_rdpath_bidirectional()` but **didn't check its return status**:

```bash
# BEFORE (BROKEN):
sync_rdpath_bidirectional "$GIT_CLONE_DIR" "$CLONE_BASE_PATH"
# No check of return status! Conflicts ignored.
```

The function returns `1` when manual conflicts exist (line 1940-1942), but the caller never checked this.

### Fix: Add Interactive Conflict Resolution Handler

**Location**: Lines 4531-4626

```bash
# AFTER (FIXED):
if ! sync_rdpath_bidirectional "$GIT_CLONE_DIR" "$CLONE_BASE_PATH"; then
  # Return value is 1 = manual conflicts exist

  # Display conflict resolution menu
  echo "╔════════════════════════════════════════════════════════╗"
  echo "║  ⚠️  Manual Conflict Resolution Required              ║"
  echo "╚════════════════════════════════════════════════════════╝"

  echo "Options:"
  echo "  [1] Open conflict files in editor (default)"
  echo "  [2] Show conflict file list"
  echo "  [3] Continue without resolving (conflicts remain)"

  read -rp "Choice [1-3]: " conflict_choice

  case "$conflict_choice" in
    1) # Interactive editor resolution...
    2) # List conflicts...
    3) # Continue with conflicts...
  esac
fi
```

### Conflict Resolution Workflow

When conflicts are detected, the user sees:

```
╔════════════════════════════════════════════════════════╗
║  ⚠️  Manual Conflict Resolution Required              ║
╚════════════════════════════════════════════════════════╝

Conflicts have been detected and marked with .git and .rdpath suffixes.

Options:
  [1] Open conflict files in editor (default)
  [2] Show conflict file list
  [3] Continue without resolving (conflicts remain)

Choice [1-3]: _
```

#### Option 1: Interactive Editor (Default)

For each conflict file:

```
─────────────────────────────────────────────────────
Conflict: SM_SM.tsv
Git version:    /path/to/SM_SM.tsv.git
RDPATH version: /path/to/SM_SM.tsv.rdpath
─────────────────────────────────────────────────────

Edit and save ONE version as: /path/to/SM_SM.tsv
Then press Enter to continue...
```

1. Opens `vimdiff` (if available) or sequential editor
2. Shows both `.git` and `.rdpath` versions side-by-side
3. User edits and saves the resolved version

After editing:

```
Resolution options:
  [g] Use Git version (.git)
  [r] Use RDPATH version (.rdpath)
  [m] I manually created the resolved file
  [s] Skip this conflict

Choice: _
```

**Actions**:
- **[g]**: Copy `.git` → base file, sync to RDPATH, delete `.rdpath`
- **[r]**: Copy `.rdpath` → base file, sync to Git, delete `.git`
- **[m]**: Use manually created base file, sync to RDPATH, delete both markers
- **[s]**: Leave conflict unresolved (`.git` and `.rdpath` remain)

#### Option 2: Show Conflict List

```
Conflict files:
build_nav/SM_SM.tsv.git
build_nav/SM_SM.tsv.rdpath
```

Lists all conflict files for manual inspection.

#### Option 3: Continue Without Resolving

Skips resolution and continues with the workflow. Conflict markers remain in place for later manual resolution.

---

## Technical Details

### Why Process Substitution Creates Subshells

In bash, these constructs create subshells:
- **Process substitution**: `< <(command)`
- **Pipeline**: `command | while read`
- **Command substitution**: `$(command)` (output captured, not execution context)

Direct file redirection does NOT create a subshell:
- **File redirection**: `< file`
- **Here-document**: `<< EOF`

### Why Temporary Files Work

```bash
# Temp file approach (no subshell):
tmp=$(mktemp)
find ... > "$tmp"
while read line; do
  var=$((var + 1))  # Parent shell context
done < "$tmp"
rm "$tmp"
echo "$var"  # ✓ Persists
```

The while loop runs in the **parent shell context** because it's reading directly from a file descriptor, not from a subshell pipe.

### Alternative Approaches (Not Used)

1. **lastpipe option** (bash 4.2+):
   ```bash
   shopt -s lastpipe
   command | while read; do
     var=$((var + 1))  # Would persist with lastpipe
   done
   ```
   - Not used because it requires non-interactive mode or specific shell options

2. **mapfile/readarray**:
   ```bash
   mapfile -t array < <(find ...)
   for item in "${array[@]}"; do
     # Process items
   done
   ```
   - Not used because it loads entire output into memory (could be large)

3. **Named pipes (FIFOs)**:
   ```bash
   mkfifo mypipe
   find ... > mypipe &
   while read line; do
     var=$((var + 1))
   done < mypipe
   rm mypipe
   ```
   - Not used because it's more complex and error-prone

**Temporary files** are the simplest, most portable, and most reliable solution.

---

## Testing the Fixes

### Test Case 1: Synchronization with Conflicts

```bash
./scripts/sbmerge.sh git:4liod/4liod
```

**Expected behavior**:
1. Detects conflicts (e.g., `build_nav/SM_SM.tsv`)
2. Shows synchronization summary with correct counts
3. **NO unbound variable error**
4. Displays conflict resolution menu:
   ```
   ╔════════════════════════════════════════════════════════╗
   ║  ⚠️  Manual Conflict Resolution Required              ║
   ╚════════════════════════════════════════════════════════╝
   ```

### Test Case 2: Interactive Resolution

Choose **[1]** (Open conflict files in editor):

**Expected behavior**:
1. For each conflict, displays file paths
2. Opens `vimdiff` (or sequential editor)
3. After editing, prompts for resolution choice
4. Applies selected resolution (g/r/m/s)
5. Syncs changes between Git clone and RDPATH

### Test Case 3: Skip Resolution

Choose **[3]** (Continue without resolving):

**Expected behavior**:
1. Continues with workflow
2. Conflict markers (`.git`, `.rdpath`) remain in place
3. User can manually resolve later

---

## Summary of Changes

### Files Modified
- `/var/www/3src/src/vendor/4liod/scripts/sbmerge.sh`

### Lines Changed
1. **Lines 1799-1803**: Array declarations → counter initializations (5 lines)
2. **Lines 1809-1832**: Phase 1 temp file approach (24 lines)
3. **Lines 1839-1862**: Phase 2 temp file approach (24 lines)
4. **Lines 1869-1921**: Phase 3 temp file approach (53 lines)
5. **Lines 1928-1931**: Summary output using counters (4 lines)
6. **Line 1940**: Return status check using counter (1 line)
7. **Lines 4531-4626**: Interactive conflict resolution handler (96 lines)

**Total**: ~207 lines modified/added

### Key Improvements
1. ✅ **Fixed unbound variable error**: Subshell variable scoping issue resolved
2. ✅ **Added interactive conflict resolver**: Three-option menu for handling conflicts
3. ✅ **Editor integration**: Supports `vimdiff` for side-by-side comparison
4. ✅ **Flexible resolution**: Four choices per conflict (git/rdpath/manual/skip)
5. ✅ **Automatic synchronization**: Resolved files sync bidirectionally

---

## Related Bash Pitfalls

### Pitfall 1: Process Substitution Subshells
```bash
# WRONG:
while read line; do
  count=$((count + 1))
done < <(find ...)
echo "$count"  # ❌ Empty! Modified in subshell
```

### Pitfall 2: Pipeline Subshells
```bash
# WRONG:
find ... | while read line; do
  count=$((count + 1))
done
echo "$count"  # ❌ Empty! Pipeline creates subshell
```

### Pitfall 3: Command Substitution Context
```bash
# WRONG:
lines=$(find ... | while read line; do
  count=$((count + 1))
done; echo "$count")
# ❌ $count goes out of scope after subshell exits
```

### Correct Pattern: Direct File Redirection
```bash
# CORRECT:
tmp=$(mktemp)
find ... > "$tmp"
while read line; do
  count=$((count + 1))
done < "$tmp"
rm "$tmp"
echo "$count"  # ✓ Persists!
```

---

## Status

✅ **Fixed**: Unbound variable error in sync function
✅ **Implemented**: Interactive conflict resolution interface
✅ **Tested**: Syntax validation passes
✅ **Ready**: For end-to-end testing with actual conflicts

**Next**: User should run the script and test conflict resolution workflow:
```bash
./scripts/sbmerge.sh git:4liod/4liod
```

Expected: Conflict resolution menu appears with three options, allowing interactive resolution via `vimdiff` or manual choice.
