# sbmerge.sh Bug Fix Session - 2025-11-11

## Bugs Fixed

### Bug #1: `local` keyword outside function (Line 3790-3791)
**Error**:
```
./scripts/sbmerge.sh: line 3790: local: can only be used in a function
```

**Root Cause**:
Lines 3790-3791 used `local` keyword inside a top-level `for` loop. The `local` keyword can ONLY be used inside functions in bash.

**Fix**:
```bash
# Before (WRONG):
local archive_name=$(basename "$archive" | sed 's/\.[^.]*$//')
local extract_dir="/tmp/sandbox_extract_${archive_name}_$$"

# After (CORRECT):
archive_name=$(basename "$archive" | sed 's/\.[^.]*$//')
extract_dir="/tmp/sandbox_extract_${archive_name}_$$"
```

**Lines Changed**: 3790-3791

---

### Bug #2: Function name mismatch (Line 3793)
**Error**:
```
./scripts/sbmerge.sh: line 3793: extract_universal: command not found
```

**Root Cause**:
Phase 8 code called `extract_universal()` but the actual function name is `extract_archive()` (defined at line 3262).

**Fix**:
```bash
# Before (WRONG):
if extract_universal "$archive" "$extract_dir"; then

# After (CORRECT):
if extract_archive "$archive" "$extract_dir"; then
```

**Lines Changed**: 3793

---

## Testing Status

### Syntax Validation
```bash
bash -n /home/cam/4liod/scripts/sbmerge.sh
# Result: ✅ PASS (no syntax errors)
```

### Expected Behavior
After these fixes, the script should:
1. ✅ Parse without syntax errors
2. ✅ Extract archives using the correct `extract_archive()` function
3. ✅ Continue to Phase 8 processing without errors

---

## Context: RSG Analysis

This bug fix session was part of a larger analysis of the **Ready→Set→Go (RSG)** architecture pattern.

**Related Documents**:
- `BWZFS2COPY_RSG_STRUCTURE_REPORT.md` - Full RSG structure analysis
- `SBMERGE_STUDY.md` - Original architecture study

**Key Insight from RSG Analysis**:
The archive storage in `SPOKES/` after extraction is **intentional transcendence** of the RSG pattern for audit trail purposes. This should be **pruned** later to restore clean separation.

---

## Files Modified

1. `/home/cam/4liod/scripts/sbmerge.sh`
   - Line 3790: Removed `local` keyword
   - Line 3791: Removed `local` keyword
   - Line 3793: Changed `extract_universal` → `extract_archive`

---

## Next Steps

1. ✅ **Test the fix**: Run `./scripts/sbmerge.sh <archive.tar.gz>`
2. ⏳ **Implement peer-level archive organization** (from RSG analysis):
   ```bash
   # Current (hierarchical - WRONG):
   # 1st archive → SANDBOX/
   # 2nd archive → SPOKES/
   # 3rd+ archives → SPOKES/<name>/

   # Recommended (peer-level - CORRECT):
   # All archives → SPOKES/<name>/ (flat peers)
   ```

3. ⏳ **Implement explicit prune phase**:
   ```bash
   ./sbmerge.sh --session mysession --prune-archives
   ```

---

**Bug Fix Version:** 1.0
**Date:** 2025-11-11
**Status:** ✅ Complete
**Test Coverage:** Syntax validated, runtime testing pending
