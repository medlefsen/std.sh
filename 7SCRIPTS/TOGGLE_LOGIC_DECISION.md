# Toggle Logic Implementation Decision

**File**: `/home/cam/4liod/smcompress_scope_tags.sh`
**Function**: `toggle_hidden_state()` (lines 161-184)
**Status**: ⚠️ **NEEDS YOUR DECISION**

---

## The Problem

When a user runs `--scope toggle:scripts/`, the function needs to decide what to do when `scripts/` has **no explicit marking** (neither hidden nor not-hidden).

Current code has a TODO at line 173:

```bash
# No explicit marking - decide behavior
# TODO: Implement implicit state handling
```

---

## The Three Options

### Option A: Check Skeleton (Current Implementation)

**Logic**:
```bash
if is_in_skeleton "$path"; then
  # Already tracked → hide it
  mark_hidden "$path"
else
  # Not tracked → show it
  mark_not_hidden "$path"
fi
```

**Pros**:
- Intuitive: "Toggle what exists in my archive"
- Mirrors actual state: If it's in skeleton, it's being archived
- Conservative: Only hides things actually being tracked

**Cons**:
- Performance: Reads skeleton file on every toggle
- Dependency: Requires skeleton to exist (fails before --first-run)
- Timing: Behavior changes after first archive created

**User Experience**:
```bash
# Before any archive:
./smcompress.sh --identity test --scope toggle:scripts/
[error] Skeleton doesn't exist yet!

# After --first-run (scripts/ in skeleton):
./smcompress.sh --identity test --scope toggle:scripts/
[scope] Toggling scripts/: (in skeleton) → hidden

# After --first-run (newdir/ NOT in skeleton):
./smcompress.sh --identity test --scope toggle:newdir/
[scope] Toggling newdir/: (not in skeleton) → not-hidden
```

---

### Option B: Always Assume "Not in Skeleton"

**Logic**:
```bash
# No explicit marking → assume user wants to show it
echo "[scope] Toggling $path: (implicit hidden) → not-hidden"
mark_not_hidden "$path"
```

**Pros**:
- Simple: No skeleton dependency
- Fast: No file I/O
- Safe: Bias toward inclusion (won't accidentally hide)
- Predictable: Same behavior always

**Cons**:
- May feel unintuitive: "Why does toggle always show?"
- Doesn't mirror reality: Path might already be in skeleton
- Less "smart": Ignores actual archive state

**User Experience**:
```bash
# Any time:
./smcompress.sh --identity test --scope toggle:scripts/
[scope] Toggling scripts/: (implicit hidden) → not-hidden

# Toggle again:
./smcompress.sh --identity test --scope toggle:scripts/
[scope] Toggling scripts/: not-hidden → hidden

# Toggle again:
./smcompress.sh --identity test --scope toggle:scripts/
[scope] Toggling scripts/: hidden → not-hidden
```

---

### Option C: Check Filesystem Existence

**Logic**:
```bash
if [[ -e "$path" ]]; then
  # Exists on disk → show it
  mark_not_hidden "$path"
else
  echo "[error] Path doesn't exist: $path"
  return 1
fi
```

**Pros**:
- Physical reality-based: "Does it exist?"
- Simple check: Fast filesystem stat
- Prevents typos: Errors on non-existent paths

**Cons**:
- Forces immediate existence: Can't pre-configure paths
- Different from skeleton: May include unwanted dirs
- Less flexible: Can't toggle non-existent future paths

**User Experience**:
```bash
# Path exists:
./smcompress.sh --identity test --scope toggle:scripts/
[scope] Toggling scripts/: (exists on disk) → not-hidden

# Path doesn't exist:
./smcompress.sh --identity test --scope toggle:future-feature/
[error] Path doesn't exist: future-feature/
```

---

## Hybrid Option D: Smart Fallback Chain

**Logic**:
```bash
# Try skeleton first (if exists)
if [[ -f "$skeleton" ]] && is_in_skeleton "$path"; then
  mark_hidden "$path"
  return 0
fi

# Fallback: check filesystem
if [[ -e "$path" ]]; then
  mark_not_hidden "$path"
  return 0
fi

# Last resort: assume hidden, let user show explicitly
echo "[warn] Path not in skeleton or filesystem: $path"
echo "[warn] Use 'not-hidden:$path' to add explicitly"
return 1
```

**Pros**:
- Best of both worlds
- Gracefully degrades
- Helpful error messages

**Cons**:
- More complex
- Multiple behaviors = potential confusion
- Still has skeleton dependency (though optional)

---

## Recommendation Matrix

| Scenario | Option A | Option B | Option C | Option D |
|----------|----------|----------|----------|----------|
| **First-time setup** (no skeleton yet) | ❌ Fails | ✅ Works | ✅ Works | ✅ Works |
| **Existing archives** (skeleton exists) | ✅ Smart | ⚠️ Blind | ⚠️ Blind | ✅ Smart |
| **Pre-configuration** (future paths) | ❌ Fails | ✅ Works | ❌ Fails | ⚠️ Warns |
| **User mental model** | ✅ Intuitive | ⚠️ Simple | ✅ Physical | ✅ Adaptive |
| **Performance** | ⚠️ Slower | ✅ Fast | ✅ Fast | ⚠️ Slower |
| **Safety** (avoid accidents) | ✅ Safe | ✅ Safe | ⚠️ Risk | ✅ Safe |

---

## Your Task

**Choose one option** and implement it in `smcompress_scope_tags.sh` at line 173-184.

### Current Code (lines 161-184):

```bash
toggle_hidden_state() {
  local path="$1"

  # Check explicit markings first
  if is_marked_hidden "$path"; then
    echo "[scope] Toggling $path: hidden → not-hidden" >&2
    mark_not_hidden "$path"
    return 0
  fi

  if is_marked_not_hidden "$path"; then
    echo "[scope] Toggling $path: not-hidden → hidden" >&2
    mark_hidden "$path"
    return 0
  fi

  # No explicit marking - decide behavior
  # TODO: Implement implicit state handling
  #
  # Replace the logic below with your chosen strategy:

  # Strategy A: Check skeleton (current implementation)
  if is_in_skeleton "$path"; then
    echo "[scope] Toggling $path: (implicit not-hidden, in skeleton) → hidden" >&2
    mark_hidden "$path"
  else
    echo "[scope] Toggling $path: (implicit hidden, not in skeleton) → not-hidden" >&2
    mark_not_hidden "$path"
  fi
}
```

### What to Do:

1. **Review the options** above
2. **Consider your use case**: How will you use toggle most often?
3. **Replace lines 173-184** with your chosen implementation
4. **Test your choice**:
   ```bash
   # Source the functions
   source smcompress_scope_tags.sh

   # Test toggle behavior
   IDENTITY_TAG="test"
   toggle_hidden_state "scripts/"
   ```

---

## My Recommendation

**For your use case (4liod archiving system)**, I recommend **Option D (Smart Fallback Chain)** because:

1. You have **existing archives** with skeletons → Option A's intelligence is valuable
2. You want to **pre-configure** new identities → Option B's simplicity helps
3. You care about **UX clarity** → Option D provides helpful feedback
4. Performance isn't critical for configuration commands

**Implementation** (replace lines 173-184):

```bash
# No explicit marking - smart fallback chain
local skeleton="${CACHE_TARGET_PATH:-SM_SKELETON_${IDENTITY_TAG}.tsv}"

# Try skeleton first (if exists)
if [[ -f "$skeleton" ]] && is_in_skeleton "$path"; then
  echo "[scope] Toggling $path: (in skeleton) → hidden" >&2
  mark_hidden "$path"
  return 0
fi

# Fallback: check filesystem
if [[ -e "$path" ]]; then
  echo "[scope] Toggling $path: (exists on disk) → not-hidden" >&2
  mark_not_hidden "$path"
  return 0
fi

# Last resort: warn and add as not-hidden (allow pre-configuration)
echo "[warn] Path not in skeleton or filesystem: $path" >&2
echo "[warn] Adding as not-hidden (use 'hidden:$path' to exclude)" >&2
mark_not_hidden "$path"
```

---

## Questions to Consider

1. **Will you toggle paths that don't exist yet?** (future directories)
   - Yes → Avoid Option C
   - No → Option C is fine

2. **Do you have existing skeletons?** (already ran --first-run)
   - Yes → Option A or D (use skeleton intelligence)
   - No → Option B or D (don't depend on skeleton)

3. **How important is predictability vs smartness?**
   - Predictable → Option B (always same behavior)
   - Smart → Option A or D (context-aware)

4. **Should toggle warn on ambiguous cases?**
   - Yes → Option D (explicit warnings)
   - No → Option A or B (silent assumption)

---

**Ready to implement?** Edit `/home/cam/4liod/smcompress_scope_tags.sh` lines 173-184 with your choice!
