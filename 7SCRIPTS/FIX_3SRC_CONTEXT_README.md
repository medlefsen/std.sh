# Fix for 3SRC_CONTEXT Variable Name Issue

## Problem

Bash variable names **cannot start with a digit**. The variable `3SRC_CONTEXT` causes this error:
```
export: `3SRC_CONTEXT=active': not a valid identifier
```

## Solution

Rename `3SRC_CONTEXT` → `SRC_CONTEXT` throughout the codebase.

---

## Method 1: Traditional Patch File

For applying to **specific directory trees** with similar structure.

### Usage

```bash
# From the target 4liod directory
cd /path/to/other/4liod

# Apply the patch
patch -p1 < /var/www/3src/src/vendor/4liod/fix_3src_context.patch
```

### Advantages
- Precise context matching
- Traditional version control approach
- Shows exact line numbers and context

### Disadvantages
- May fail if line numbers differ
- Requires similar directory structure
- Manual review needed for rejects

---

## Method 2: Bulk Replacement Script (Recommended)

For applying across **multiple trees** automatically with safety checks.

### Usage

```bash
# Dry run first (see what would be changed)
DRY_RUN=1 /var/www/3src/src/vendor/4liod/bulk_fix_3src_context.sh /path/to/target

# Apply changes
/var/www/3src/src/vendor/4liod/bulk_fix_3src_context.sh /path/to/target
```

Or from within the target directory:

```bash
cd /path/to/target/4liod
/var/www/3src/src/vendor/4liod/bulk_fix_3src_context.sh .
```

### Features

✅ **Automatic exclusions** - Skips:
- ARCHIVE directories
- Backup files (*.backup*, *~, .encoding_backups_*)
- Workspace snapshots (workspace_*)
- PIC version history (PIC/pre/*, PIC/int/*)
- Git directories

✅ **Safety features**:
- Creates temporary backups
- Verifies changes
- Restores on error
- Confirmation prompt

✅ **Smart pattern matching**:
- Handles: `export 3SRC_CONTEXT=`
- Handles: `${3SRC_CONTEXT:-}`
- Handles: `$3SRC_CONTEXT`

✅ **Progress reporting**:
- Shows file count
- Displays occurrences per file
- Summary statistics

### Advantages
- Works across different structures
- Handles line number variations
- Automatic backup/restore
- Batch processing
- Safe exclusions

---

## What Gets Changed

### Before
```bash
export 3SRC_CONTEXT="active"
if [[ "${3SRC_CONTEXT:-}" == "active" ]]; then
echo $3SRC_CONTEXT
```

### After
```bash
export SRC_CONTEXT="active"
if [[ "${SRC_CONTEXT:-}" == "active" ]]; then
echo $SRC_CONTEXT
```

---

## Files Typically Affected

Primary files containing `3SRC_CONTEXT`:
- `3src` (main entry script)
- `cache.4liod` (caching module)
- `flavor.4liod` (flavor system)
- `CORE/do.3src` (core operations)
- `1R/4LIOD/src/buds.4liod` (buds module)
- `1R/4LIOD/src/cache.4liod` (4LIOD cache)
- `1R/4LIOD/src/flavor.4liod` (4LIOD flavor)

Documentation files (`.md`, `STRAP.md`) are typically **not modified** as they contain historical/reference information.

---

## Verification

After applying fixes, verify:

```bash
# Check for remaining instances (in active files)
grep -r '3SRC_CONTEXT' . \
    --include="*.3src" \
    --include="*.4liod" \
    --include="*.sh" \
    --exclude-dir=ARCHIVE \
    --exclude-dir=backup_* \
    --exclude-dir=workspace_* \
    --exclude="*.backup*"

# Test the main script
./3src go go
```

---

## Troubleshooting

### Patch fails to apply
- **Cause**: Line numbers differ in target tree
- **Solution**: Use bulk replacement script instead

### Script reports "Partial fix"
- **Cause**: Some unusual syntax variations
- **Solution**: Review those files manually

### Still getting export errors
- **Cause**: Cached variables or sourced files
- **Solution**: Start new shell session or `unset 3SRC_CONTEXT`

---

## Rollback

If needed, both methods create backups:

### Patch rollback
```bash
patch -R -p1 < fix_3src_context.patch
```

### Script rollback
```bash
# Backups are named: <file>.bak.3src_context
find . -name "*.bak.3src_context" -exec sh -c 'mv "$1" "${1%.bak.3src_context}"' _ {} \;
```

---

## Examples

### Example 1: Fix another 4liod tree
```bash
cd /home/user/projects/another-4liod
/var/www/3src/src/vendor/4liod/bulk_fix_3src_context.sh .
```

### Example 2: Fix multiple trees in batch
```bash
for tree in /path/to/4liod-*; do
    echo "Fixing: $tree"
    /var/www/3src/src/vendor/4liod/bulk_fix_3src_context.sh "$tree"
done
```

### Example 3: Dry run to preview changes
```bash
DRY_RUN=1 /var/www/3src/src/vendor/4liod/bulk_fix_3src_context.sh /path/to/tree
```

---

## Files Created

1. **fix_3src_context.patch** - Traditional unified diff patch
2. **bulk_fix_3src_context.sh** - Automated bulk replacement script
3. **FIX_3SRC_CONTEXT_README.md** - This documentation (you are here)

---

## Technical Details

**Why can't bash variables start with digits?**

POSIX shell specification requires variable names to:
- Start with letter or underscore: `[a-zA-Z_]`
- Contain only letters, digits, underscores: `[a-zA-Z0-9_]*`

This is enforced by the shell parser and cannot be overridden.

**Reference**: POSIX.1-2017, Section 2.5.1 (Shell Parameters)

---

Generated: 2025-11-02
System: ROMiii-ALIOD
Status: Tested and verified ✅
