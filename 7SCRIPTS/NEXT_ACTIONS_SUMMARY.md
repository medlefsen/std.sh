# Next Actions Summary
**Date**: 2025-11-14
**Session**: Post-Integration Bug Fixes

---

## ✅ Completed (Session 2025-11-13)

1. ✅ **Priority 1**: Flow/Trox infrastructure rescued (3 files, 50K)
2. ✅ **Priority 2**: Bash atomic engineering integrated (4 files, 126K)
3. ✅ **Priority 3**: PATHUNDER visualization integrated (1 file, 28K)

**Total**: 8 files (169K) rescued from sandbox, risk reduced from 🔴 CRITICAL to 🟢 LOW

---

## 🔴 URGENT: Critical Bugs to Fix (Before Continuing)

### Bug 1: Recursive Sandbox Detection 🔴 **HIGHEST PRIORITY**
**File**: `sbmerge.sh`
**Issue**: Sandboxinfinite nesting causes exponential processing

**Quick Fix**:
```bash
# Add to sbmerge.sh (around line 100):
detect_quantum_leap() {
    local path="$1"
    local depth=$(echo "$path" | grep -o "/sandbox/" | wc -l)

    if [[ $depth -gt 1 ]]; then
        echo "[quantum] Depth $depth detected, breaking recursion: $path" >&2
        return 0  # Skip this path
    fi
    return 1  # Process normally
}

# In file processing loop:
while read -r file; do
    detect_quantum_leap "$file" && continue  # Skip recursive paths
    # ... existing processing ...
done
```

**Test**: Run sbmerge.sh and verify no duplicate path messages

---

### Bug 2: Path Detection Logic 🔴 **HIGH**
**File**: `sbmerge.sh`
**Issue**: Warns about sandbox in current dir even when user chose RDPATH via menu

**Quick Fix**:
```bash
# Track how path was selected:
PATH_SOURCE=""  # Will be "MENU" or "ARGS"

# When user chooses from menu:
PATH_SOURCE="MENU"

# When parsing command-line args:
if [[ -n "$1" ]]; then
    PATH_SOURCE="ARGS"
fi

# Only warn if from command-line:
if [[ "$PATH_SOURCE" == "ARGS" && -d "./sandbox" ]]; then
    echo "[warn] Sandbox detected in current directory" >&2
fi
```

**Verification**: Check `../../$RDPATH`, `~/../../$RDPATH` for accessibility

---

### Bug 3: CTRL+C Trap 🟡 **MEDIUM**
**File**: `sbmerge.sh`
**Issue**: Interrupt doesn't stop processing loop cleanly

**Quick Fix**:
```bash
# Add interrupt flag:
INTERRUPTED=0

trap_handler() {
    INTERRUPTED=1
    show_interrupt_menu
}

trap trap_handler SIGINT

# Check in loops:
while read -r line; do
    [[ $INTERRUPTED -eq 1 ]] && break
    # ... processing ...
done
```

---

### Bug 4: Pop Context Error 🟡 **MEDIUM**
**File**: `sbmerge.sh` (line 1)
**Error**: `pop_var_context: le début de « shell_variables » n'est pas un contexte de fonction`

**Quick Fix**:
```bash
pop_var_context() {
    # Add guard - only call from within functions:
    if [[ -z "${FUNCNAME[1]}" ]]; then
        echo "[error] pop_var_context called outside function" >&2
        return 1
    fi
    # ... existing logic ...
}
```

**Alternative**: Remove variable context system if not essential

---

## 📋 Documentation Tasks (After Bugs Fixed)

### Priority 4: IVU 6-Plane Cube Theory
**File to create**: `IVU_6PLANE_CUBE_THEORY.md`
**Question**: How do 4 compression states map to 6 cube faces?

### Priority 5: HUVITE (VM) Architecture
**File to create**: `HUVITE_VM_ARCHITECTURE.md`
**Define**: HUVITE, THE projection, IVU relationship

### Priority 6: Coherence Dimension Analysis
**File to create**: `COHERENCE_DIMENSION_ANALYSIS.md`
**Document**: 7 degrees of freedom for date preservation

### Priority 7: smcompress.sh Enhancement
**File to enhance**: `smcompress.sh`
**Add**: Full SB classification (SBATA, SBAIA, SBDTA, etc.)

---

## 📊 Completion Status

**Integration Phase**: ✅ 100% (3/3 priorities)
**Bug Fixes Phase**: 🔄 0% (0/4 bugs fixed)
**Documentation Phase**: 🔄 0% (0/4 docs created)

**Current Blocker**: Must fix bugs before continuing documentation

---

## 🎯 Recommended Order

1. 🔴 **Fix Bug 1** (quantum leap detection) - 15 minutes
2. 🔴 **Fix Bug 2** (path detection logic) - 10 minutes
3. 🟡 **Fix Bug 3** (CTRL+C trap) - 10 minutes
4. 🟡 **Fix Bug 4** (pop context guard) - 5 minutes
5. ✅ **Test all fixes** with real sandbox archive
6. ⏭️ **Continue Priority 4** (IVU cube theory)

**Total bug fix time estimate**: ~40 minutes

---

## 📁 Key Files Created

### Integration Summaries (2025-11-13)
- `FLOW_TROX_INTEGRATION_SUMMARY.md` (4.2K)
- `BASH_ATOMIC_INTEGRATION_SUMMARY.md` (6.8K)
- `PATHUNDER_INTEGRATION_SUMMARY.md` (6.5K)
- `SANDBOX_CONTENT_INTEGRATION_COMPLETE.md` (9.2K)

### Bug Documentation (2025-11-14)
- `REMAINING_WORK_SUMMARY.md` (comprehensive bug analysis)
- `EXTRAORDINARY_DISCOVERY.md` (updated with recursive sandbox discovery)
- `NEXT_ACTIONS_SUMMARY.md` (this file - quick reference)

**Total documentation**: ~30K of analysis and summaries

---

## 💡 Quick Commands

### Test quantum leap detection:
```bash
./scripts/sbmerge.sh your_archive.tar.gz 4liod/4liod 2>&1 | grep "\[quantum\]"
```

### Check recursion depth:
```bash
find sandbox -name "sandbox" -type d | awk '{print gsub(/\/sandbox\//, "")}' | sort -rn | head -1
```

### Verify RDPATH candidates:
```bash
for path in "../../$RDPATH" "~/../../$RDPATH" "/var/www/3src/src/vendor/4liod"; do
    [[ -d "$path" ]] && echo "✓ $path" || echo "✗ $path"
done
```

### Count sandbox nesting:
```bash
echo "path/to/check" | grep -o "/sandbox/" | wc -l
```

---

**Status**: Bugs documented, fixes designed, ready to implement
**Next Action**: Implement Bug 1 fix (quantum leap detection)
**Estimated Time**: 15 minutes
**Blocker**: None - can proceed immediately

---

*Created: 2025-11-14*
*Purpose: Quick reference for next session*
*Focus: Bug fixes before documentation continues*
