# Quantum Leap Detection - Edge Case Analysis
**Date**: 2025-11-14
**Purpose**: Identify failure scenarios BEFORE implementation
**Status**: Pre-deployment analysis

---

## Proposed Detection Function

```bash
detect_quantum_leap() {
    local path="$1"
    local depth=$(echo "$path" | grep -o "/sandbox/" | wc -l)

    if [[ $depth -gt 1 ]]; then
        echo "[quantum] Depth $depth detected: $path" >&2
        return 0  # Is quantum leap
    fi
    return 1  # Normal path
}
```

**Detection Pattern**: `grep -o "/sandbox/"`
- Requires literal `/sandbox/` with BOTH leading and trailing slashes
- Case-sensitive match
- Counts occurrences

---

## ✅ WILL Detect (Success Cases)

### Case 1: Standard Recursion
```bash
Path: /home/3src/4liod/sandbox/session-default/repo-001/sandbox/session-default/repo-001/file.txt
Match: /sandbox/ appears 2 times
Result: ✅ DETECTED (depth=2)
```

### Case 2: Deep Recursion
```bash
Path: sandbox/repo-001/sandbox/repo-001/sandbox/repo-001/CORE/file.3src
Match: /sandbox/ appears 3 times
Result: ✅ DETECTED (depth=3)
```

### Case 3: Mixed Path Depth
```bash
Path: /var/www/sandbox/session/sandbox/data/file
Match: /sandbox/ appears 2 times
Result: ✅ DETECTED (depth=2)
```

---

## ❌ WILL NOT Detect (Failure Cases)

### Failure 1: Missing Trailing Slash
**Scenario**: Path ends with `/sandbox` (no trailing slash)

```bash
Path: /home/3src/4liod/sandbox
Pattern: /sandbox/
Match: 0 occurrences (requires trailing slash)
Result: ❌ NOT DETECTED
```

**Likelihood**: 🔴 **HIGH** - common in file listings
**Impact**: Critical recursion might be missed

**Fix**:
```bash
# More flexible pattern:
local depth=$(echo "$path" | grep -oE "(/sandbox/|/sandbox$)" | wc -l)
```

---

### Failure 2: Symlinks with Different Names
**Scenario**: Sandbox directory is symlinked with different name

```bash
# Symlink setup:
ln -s sandbox sb
ln -s sandbox archive_link

Path: /home/3src/4liod/sb/session-default/repo-001/sandbox/session-default/file
Pattern: /sandbox/
Match: 1 occurrence (only the real sandbox, not the symlink 'sb')
Result: ❌ NOT DETECTED (depth=1, but actual depth=2)
```

**Likelihood**: 🟡 **MEDIUM** - common for convenience symlinks
**Impact**: Silent recursion through symlink aliases

**Fix**:
```bash
# Resolve symlinks first:
local real_path=$(realpath "$path" 2>/dev/null || echo "$path")
local depth=$(echo "$real_path" | grep -o "/sandbox/" | wc -l)
```

---

### Failure 3: Case Variations
**Scenario**: Directory named with different case

```bash
Path: /Sandbox/session-default/repo-001/SANDBOX/file
Pattern: /sandbox/ (lowercase)
Match: 0 occurrences (case-sensitive)
Result: ❌ NOT DETECTED
```

**Likelihood**: 🟢 **LOW** - ROMiii uses consistent lowercase
**Impact**: Minimal on Linux (case-sensitive), higher on macOS/Windows

**Fix**:
```bash
# Case-insensitive match:
local depth=$(echo "$path" | grep -io "/sandbox/" | wc -l)
#                                    ^^ -i flag for case-insensitive
```

---

### Failure 4: Relative Paths
**Scenario**: Path is relative, not absolute

```bash
Path: sandbox/session-default/repo-001/sandbox/file
Pattern: /sandbox/ (requires leading slash)
Match: 1 occurrence (only second sandbox has leading slash)
Result: ❌ NOT DETECTED (depth=1, but actual depth=2)
```

**Likelihood**: 🟡 **MEDIUM** - depends on how paths are passed
**Impact**: Relative path recursion missed

**Fix**:
```bash
# Convert to absolute path first:
local abs_path=$(cd "$(dirname "$path")" && pwd)/$(basename "$path")
local depth=$(echo "$abs_path" | grep -o "/sandbox/" | wc -l)
```

---

### Failure 5: Multiple Consecutive Slashes
**Scenario**: Path has `//` double slashes

```bash
Path: /home/sandbox//session-default//repo-001/sandbox/file
Pattern: /sandbox/
Match: 2 occurrences (both match despite //)
Result: ✅ DETECTED (depth=2)

BUT CONSIDER:
Path: /home//sandbox/session//sandbox/file
Pattern: /sandbox/
Match: 2 occurrences
Result: ✅ DETECTED (depth=2) - correct!
```

**Likelihood**: 🟢 **LOW** - rare in practice
**Impact**: Actually handles correctly (matches despite //)

**Fix**: None needed

---

### Failure 6: Sandbox in Filename (Not Directory)
**Scenario**: File named with "sandbox" in it

```bash
Path: /home/data/my_sandbox_file.txt
Pattern: /sandbox/
Match: 0 occurrences (no trailing slash)
Result: ✅ CORRECT (not a recursion, just a filename)
```

**Likelihood**: 🟢 **LOW**
**Impact**: None - function correctly ignores this

**Fix**: None needed

---

### Failure 7: Sandbox Variants
**Scenario**: Directory named similar but different

```bash
Path: /sandboxes/repo-001/sandbox/file
Pattern: /sandbox/
Match: 1 occurrence (only second one matches exactly)
Result: ❌ NOT DETECTED (depth=1)

Path: /sandbox_backup/repo-001/sandbox/file
Pattern: /sandbox/
Match: 1 occurrence
Result: ❌ NOT DETECTED (depth=1)
```

**Likelihood**: 🟡 **MEDIUM** - common naming pattern
**Impact**: Recursion through variant names missed

**Fix**:
```bash
# Broader pattern (risky - may over-detect):
local depth=$(echo "$path" | grep -oE "/sandbox[^/]*/.*/" | grep -c "sandbox")

# Better: Explicit variant list:
local depth=$(echo "$path" | grep -oE "/(sandbox|sandboxes|sandbox_backup|sb)/" | wc -l)
```

---

### Failure 8: Session Name Contains "sandbox"
**Scenario**: Session name includes word "sandbox"

```bash
Path: /home/session-sandbox-test/sandbox/repo-001/file
Pattern: /sandbox/
Match: 1 occurrence (session name doesn't match due to hyphens)
Result: ✅ CORRECT (not recursion)

BUT:
Path: /home/sandbox/session-mysandbox/sandbox/repo-001/file
Pattern: /sandbox/
Match: 2 occurrences
Result: ⚠️ FALSE POSITIVE (session name contains "sandbox" but isn't recursion)
```

**Likelihood**: 🟢 **LOW** - session names unlikely to be "/sandbox/"
**Impact**: Possible false positive

**Fix**:
```bash
# Only count after first /sandbox/:
detect_recursion_after_first_sandbox() {
    local path="$1"
    # Extract everything after first /sandbox/
    local after_first=$(echo "$path" | sed 's|^.*/sandbox/||')
    # Count /sandbox/ in remainder
    local depth=$(echo "$after_first" | grep -o "/sandbox/" | wc -l)
    [[ $depth -gt 0 ]] && return 0 || return 1
}
```

---

### Failure 9: Whitespace in Path
**Scenario**: Directory name has spaces

```bash
Path: /sandbox test/session/sandbox/file
Pattern: /sandbox/
Match: 1 occurrence (first doesn't match due to space)
Result: ❌ NOT DETECTED (depth=1)
```

**Likelihood**: 🟢 **LOW** - ROMiii uses clean names
**Impact**: Minimal

**Fix**: None needed (would complicate pattern)

---

### Failure 10: Path Traversal Obfuscation
**Scenario**: Path uses `..` to navigate

```bash
Path: /sandbox/session/../sandbox/repo/file
Real: /sandbox/sandbox/repo/file (after normalization)
Pattern: /sandbox/
Match: 2 occurrences (before normalization)
Result: ✅ DETECTED (depth=2)

BUT if normalized first:
Real: /sandbox/sandbox/repo/file
Match: 2 occurrences
Result: ✅ DETECTED (depth=2) - same result
```

**Likelihood**: 🟢 **LOW**
**Impact**: None - detects correctly either way

**Fix**: None needed

---

## 🔍 Real-World Test Cases

Let me check actual paths from your output:

### Your Actual Output
```
✓ sandbox/session-default/repo-001.main.000/sandbox/session-default/repo-001.main.000/SPOKES/13_GEOMETRY/con/CLAUDE.md (identical)
```

**Analysis**:
```bash
Path: sandbox/session-default/repo-001.main.000/sandbox/session-default/repo-001.main.000/SPOKES/13_GEOMETRY/con/CLAUDE.md
Pattern: /sandbox/
Matches:
  - Position 0: "sandbox/" (no leading slash!) ❌
  - Position 44: "/sandbox/" (has leading slash!) ✅

Count: 1 (only second match)
Result: ❌ NOT DETECTED (depth=1, should be 2)
```

**🔴 CRITICAL FAILURE FOUND**: First `sandbox` has no leading slash (relative path)!

---

## 💡 Recommended Fix (Robust Version)

```bash
detect_quantum_leap() {
    local path="$1"

    # Handle empty path
    [[ -z "$path" ]] && return 1

    # Resolve symlinks and make absolute (if possible)
    local real_path
    if [[ -e "$path" ]]; then
        real_path=$(realpath "$path" 2>/dev/null || readlink -f "$path" 2>/dev/null || echo "$path")
    else
        # Path doesn't exist yet (archive not extracted) - work with what we have
        real_path="$path"
    fi

    # Add leading slash if missing (for relative paths)
    [[ "${real_path:0:1}" != "/" ]] && real_path="/$real_path"

    # Count /sandbox/ occurrences (with both slashes)
    # Also catch trailing sandbox without final slash
    local pattern_count=$(echo "$real_path" | grep -oE "(/sandbox/|/sandbox$)" | wc -l)

    # Debug output (remove after testing)
    [[ "${DEBUG_QUANTUM:-0}" == "1" ]] && {
        echo "[debug] Original: $path" >&2
        echo "[debug] Real: $real_path" >&2
        echo "[debug] Count: $pattern_count" >&2
    }

    # Depth > 1 means recursion
    if [[ $pattern_count -gt 1 ]]; then
        echo "[quantum] Recursive sandbox detected (depth=$pattern_count): $path" >&2
        return 0  # Is quantum leap
    fi

    return 1  # Normal path
}
```

### Improvements in Robust Version:
1. ✅ **Handles relative paths**: Adds leading `/` if missing
2. ✅ **Resolves symlinks**: Uses `realpath` to reveal true structure
3. ✅ **Catches trailing sandbox**: Pattern `(/sandbox/|/sandbox$)` matches both
4. ✅ **Empty path guard**: Returns early for empty input
5. ✅ **Debug mode**: Enable with `DEBUG_QUANTUM=1` for troubleshooting
6. ✅ **Graceful degradation**: If realpath fails, uses original path

---

## 🧪 Test Suite

```bash
# Test with your actual output format:
test_cases=(
    "sandbox/session-default/repo-001/sandbox/session-default/file"  # Relative, should detect
    "/sandbox/session-default/repo-001/sandbox/session-default/file"  # Absolute, should detect
    "/sandbox/session-default/repo-001/file"  # Normal, should NOT detect
    "/home/sandbox"  # Trailing, no slash, should NOT detect
    "/sb/session/sandbox/file"  # Symlink variant, might miss
    "sandbox"  # Just sandbox, should NOT detect
)

for test in "${test_cases[@]}"; do
    echo "Testing: $test"
    if detect_quantum_leap "$test"; then
        echo "  → QUANTUM LEAP DETECTED"
    else
        echo "  → Normal path"
    fi
    echo
done
```

---

## 📊 Failure Likelihood Summary

| Failure Case | Likelihood | Impact | Fix Priority |
|--------------|------------|--------|--------------|
| **Missing trailing slash** | 🔴 HIGH | Critical | 🔴 **MUST FIX** |
| **Relative paths (no leading /)** | 🔴 **HIGH** | Critical | 🔴 **MUST FIX** |
| Symlink different names | 🟡 MEDIUM | High | 🟡 Should fix |
| Sandbox variants (_backup, es, etc) | 🟡 MEDIUM | Medium | 🟡 Should fix |
| Case variations | 🟢 LOW | Low | 🟢 Optional |
| Session name contains "sandbox" | 🟢 LOW | Low | 🟢 Optional |
| Whitespace in paths | 🟢 LOW | Low | 🟢 Skip |
| Path traversal (..) | 🟢 LOW | None | 🟢 Skip |

---

## ✅ Recommended Implementation

**Use the Robust Version** which fixes:
- ✅ Relative paths (adds leading `/`)
- ✅ Trailing sandbox without final `/`
- ✅ Symlink resolution
- ✅ Debug mode for testing

**Still vulnerable to** (acceptable trade-offs):
- Case variations (unlikely in Linux)
- Sandbox variant names (would need explicit list)
- Session names with "/sandbox/" (rare edge case)

---

## 🎯 Next Steps

1. **Test the robust version** with your actual archive:
   ```bash
   DEBUG_QUANTUM=1 ./scripts/sbmerge.sh your_archive.tar.gz 4liod
   ```

2. **Verify detection** in debug output:
   ```
   [debug] Original: sandbox/session-default/repo-001/sandbox/...
   [debug] Real: /sandbox/session-default/repo-001/sandbox/...
   [debug] Count: 2
   [quantum] Recursive sandbox detected (depth=2): ...
   ```

3. **Confirm behavior**:
   - Should skip recursive paths
   - Should process normal paths
   - Should not show hundreds of duplicate messages

4. **Disable debug** after testing:
   ```bash
   unset DEBUG_QUANTUM
   ./scripts/sbmerge.sh your_archive.tar.gz 4liod
   ```

---

**Analysis Complete**: Found 2 CRITICAL failure cases in original version (relative paths + trailing slash)

**Recommendation**: Use robust version before deployment

**Test Required**: Yes - run with DEBUG_QUANTUM=1 first

---

*Analysis Date: 2025-11-14*
*Status: Pre-deployment validation complete*
*Recommendation: Deploy robust version with testing*
