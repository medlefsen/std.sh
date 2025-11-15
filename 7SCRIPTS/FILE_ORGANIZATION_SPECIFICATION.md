# File Organization Specification
## Consolidated Rules for (ROOT/BRANCH/LEAF) × NxMOT Architecture

**Date**: 2025-10-30
**Purpose**: Consolidate file organization rules across hierarchy, naming, and path resolution
**Status**: SPECIFICATION (Authoritative)

---

## Overview

The ROMiii-ALIOD system uses a **3-dimensional file organization**:

1. **Hierarchical Classification**: ROOT/BRANCH/LEAF
2. **Extension Semantics**: NxMOT (N = letter count in extension)
3. **Path Resolution**: Canonical locations relative to preconfigured roots

---

## Dimension 1: Hierarchical Classification (CONTEXT.md System)

### ROOT Context (Strategic Level)
- **Definition**: 6-8 top-level architectural overviews
- **Locations**: Direct children of ~/4liod/
- **Examples**:
  - `0CORE/` - Theoretical foundations
  - `1R/` - Root architecture
  - `CORE/` - Core operations
  - `arc/` - Infrastructure
  - `PHASE_STATE/` - Phase management
  - `PIC/` - Version control

### BRANCH Context (Subsystem Level)
- **Definition**: ~40-60 subsystem documentation nodes
- **Locations**: Second-level directories
- **Examples**:
  - `1R/LIBS/` - Library system
  - `1R/3SRC/` - Source tree operations
  - `1R/4LIOD/` - Haskell modules
  - `arc/spark/` - Spark utilities

### LEAF Context (Implementation Level)
- **Definition**: ~400-450 specific implementations
- **Locations**: Third-level and deeper
- **Examples**:
  - `1R/3SRC/3SRC/operations/` - Operation scripts
  - `1R/3SRC/3SRC/build/` - Build scripts
  - `arc/spark/src/cleqc/` - Specific utilities

**ISSUE DETECTED**: `1R/3SRC/3SRC/` creates double path (BRANCH/BRANCH pattern)

---

## Dimension 2: NxMOT Extension Semantics

### The NxMOT Rule
**N = letter count in extension (excluding dot)**

Extension encodes architectural layer:

| Extension | N | Type | Purpose |
|-----------|---|------|---------|
| `.3src` | 3 | Bash generator | Imperative, context-aware |
| `.4liod` | 4 | Haskell logic | Pure functional, mathematical |
| `.sh` | 2 | Shell script | Standard shell operations |
| `.inc` | 3 | Include file | Configuration/library |
| `.md` | 2 | Documentation | Markdown |
| `.txt` | 3 | Plain text | Data/logs |

### Case Sensitivity
**Capital vs Lowercase MOT**:

- **Lowercase** (`.3src`): Standard, executable scripts
- **Uppercase** (`.3SRC`): Directory names or archival notation
- **Mixed case**: Not used in NxMOT system

**Rule**: Directory names use CAPITAL (3SRC/, 4LIOD/), file extensions use lowercase (.3src, .4liod)

---

## Dimension 3: Path Resolution & Canonical Locations

### Preconfigured Roots

The system recognizes these canonical root paths:

```bash
$HOME                    # /home/cam
~/4liod                  # Project root (RDPATH)
$RDPATH/1R               # Root architecture directory
$STDSH_PATH              # /home/cam/4liod/1R/LIBS (standard library)
$PHASE_STATE             # /home/cam/4liod/PHASE_STATE
```

### Path Resolution Priority

When locating a tool, check in order:

1. **CORE** (highest priority)
   - `~/4liod/CORE/`
   - Production-ready, tested implementations

2. **arc/spark** (utilities)
   - `~/4liod/arc/spark/`
   - Infrastructure utilities

3. **1R/3SRC** (source tree)
   - `~/4liod/1R/3SRC/` (NOT 1R/3SRC/3SRC/)
   - Source tree operations

4. **Home directory** (legacy/external)
   - `~/` (e.g., `~/do.3src`, `~/gen.3src`)
   - External tools not yet integrated

5. **Live Foundation** (symlinks)
   - `~/4liod/` (root-level symlinks)
   - Created by `symlation.3src --foundation-create`

### Canonical Tool Locations

Based on strand registry requirements and current structure:

| Tool | Canonical Path | Priority |
|------|---------------|----------|
| `do.3src` | `/home/cam/do.3src` | External (legacy) |
| `gen.3src` | `/home/cam/gen.3src` | External (legacy) |
| `wmatrix.3src` | `/home/cam/wmatrix.3src` | External (legacy) |
| `divert.sh` | `/home/cam/divert.sh` | External (legacy) |
| `spin.3src` | `/home/cam/spin.3src` | External (legacy) |
| `forloop.3src` | `/home/cam/4liod/CORE/forloop.3src` | CORE (canonical) |
| `bootstrap.3src` | `/home/cam/4liod/CORE/bootstrap.3src` | CORE (canonical) |

**Note**: External tools (do, gen, wmatrix, divert, spin) exist at home directory level as they were developed before the 4liod project structure was established.

---

## Known Issues & Resolutions

### Issue 1: 3SRC/3SRC Double Path

**Problem**: Directory structure contains `1R/3SRC/3SRC/` (BRANCH/BRANCH pattern)

**Impact**:
- Violates ROOT/BRANCH/LEAF hierarchy
- Creates ambiguous paths
- Confuses path resolution logic

**Root Cause**: Historical artifact from directory reorganization

**Resolution Strategy**:
```bash
# Correct structure should be:
~/4liod/1R/3SRC/operations/    # NOT 1R/3SRC/3SRC/operations/
~/4liod/1R/3SRC/build/         # NOT 1R/3SRC/3SRC/build/
~/4liod/1R/3SRC/conductor/     # NOT 1R/3SRC/3SRC/conductor/
```

**Fix Script**: `FIX/fix_double_paths.sh` (exists, ready to run)

**Status**: Deferred until after integration work (avoid disruption)

### Issue 2: External vs CORE Tool Distinction

**Problem**: Some major tools (do, gen, wmatrix) live at `~/` instead of `~/4liod/CORE/`

**Explanation**: These are **external tools** developed before 4liod structure

**Strategy**:
- Keep external tools at home directory (backward compatibility)
- Use strand registry to map regardless of location
- Future: May migrate to CORE/ after stabilization

---

## Specification for Strand Registry

### Path Resolution Algorithm

The `strand_registry.3src` should use this resolution algorithm:

```bash
resolve_tool_path() {
    local tool_name="$1"

    # Priority 1: CORE
    if [[ -f "~/4liod/CORE/$tool_name" ]]; then
        echo "~/4liod/CORE/$tool_name"
        return 0
    fi

    # Priority 2: arc/spark
    if [[ -f "~/4liod/arc/spark/$tool_name" ]]; then
        echo "~/4liod/arc/spark/$tool_name"
        return 0
    fi

    # Priority 3: 1R/3SRC (check corrected paths first)
    for subdir in operations build conductor utils support debug; do
        if [[ -f "~/4liod/1R/3SRC/$subdir/$tool_name" ]]; then
            echo "~/4liod/1R/3SRC/$subdir/$tool_name"
            return 0
        fi
    done

    # Priority 4: Home directory (external/legacy)
    if [[ -f "~/$tool_name" ]]; then
        echo "~/$tool_name"
        return 0
    fi

    # Priority 5: Live foundation symlinks
    if [[ -L "~/4liod/$tool_name" ]]; then
        echo "~/4liod/$tool_name"
        return 0
    fi

    return 1  # Not found
}
```

### Updated Strand Registry Paths

Based on this specification:

```bash
# Strand 1: DO.3SRC (External)
[1_location]="/home/cam/do.3src"

# Strand 2: GEN.3SRC (External)
[2_location]="/home/cam/gen.3src"

# Strand 3: WMATRIX.3SRC (External)
[3_location]="/home/cam/wmatrix.3src"

# Strand 4: DIVERT.SH (External)
[4_location]="/home/cam/divert.sh"

# Strand 5: SPIN.3SRC (External)
[5_location]="/home/cam/spin.3src"

# Strand 6: FORLOOP.3SRC (CORE)
[6_location]="/home/cam/4liod/CORE/forloop.3src"

# Strand 7: BOOTSTRAP.3SRC (CORE)
[7_location]="/home/cam/4liod/CORE/bootstrap.3src"
```

---

## Consolidated Rules Summary

### Rule 1: Hierarchy Mapping
- **ROOT**: First-level dirs under ~/4liod/
- **BRANCH**: Second-level dirs (no BRANCH/BRANCH doubling)
- **LEAF**: Third-level and deeper

### Rule 2: Extension Semantics
- **Directory names**: CAPITAL (3SRC/, 4LIOD/, CORE/)
- **File extensions**: lowercase (.3src, .4liod, .sh)
- **N = letter count** in extension (excluding dot)

### Rule 3: Path Resolution
1. Check CORE/ first
2. Then arc/spark/
3. Then 1R/3SRC/ (corrected, not 3SRC/3SRC/)
4. Then ~/ (external/legacy)
5. Then ~/4liod/ (live foundation symlinks)

### Rule 4: Relative Path Notation
- `~/4liod/` is **RDPATH** (project root)
- All paths should be **absolute** when stored in registries
- Relative paths only for display/documentation

### Rule 5: Backward Compatibility
- External tools at ~/ remain there (do, gen, wmatrix, divert, spin)
- No forced migration (risk of breaking existing scripts)
- Strand registry abstracts location from function

---

## Action Items

### Immediate (Do NOT Block Current Work)
- [x] Document specification (this file)
- [ ] Update strand_registry.3src with correct paths
- [ ] Validate all tool locations before strand activation

### Deferred (After Integration Complete)
- [ ] Run FIX/fix_double_paths.sh to resolve 3SRC/3SRC issue
- [ ] Verify all CONTEXT.md files reference correct paths
- [ ] Consider migrating external tools to CORE/ (major change)

### Long-term (Phase ii Planning)
- [ ] Implement automated path validation in owns.3src
- [ ] Create path resolution library in 1R/LIBS/
- [ ] Standardize all tools to CORE/ location

---

## Testing Checklist

After applying this specification:

- [ ] All 7 strand tools resolve correctly
- [ ] No references to 3SRC/3SRC/ in new code
- [ ] Path resolution follows priority order
- [ ] External tools remain functional at ~/ location
- [ ] CORE tools accessible from ~/4liod/CORE/
- [ ] Live foundation symlinks work correctly

---

## References

- **CLAUDE.md**: `/home/cam/4liod/CLAUDE.md` (Navigation hub)
- **1R/3SRC/CLAUDE.md**: `/home/cam/4liod/1R/3SRC/CLAUDE.md` (Theoretical framework)
- **fix_double_paths.sh**: `/home/cam/4liod/FIX/fix_double_paths.sh` (Fix script)
- **symlation.3src**: `/home/cam/4liod/CORE/symlation.3src` (Foundation management)

---

## Version History

**v1.0** (2025-10-30): Initial consolidation
- Documented ROOT/BRANCH/LEAF hierarchy
- Specified NxMOT extension semantics
- Defined path resolution rules
- Identified 3SRC/3SRC issue
- Established canonical tool locations

---

**Status**: SPECIFICATION COMPLETE ✅
**Integration Impact**: HIGH (affects strand_registry.3src)
**Breaking Changes**: NONE (backward compatible)
**Next Action**: Update strand_registry.3src with correct paths

---

*"Organization emerges from principles, not from accidents of history.
Specification documents principles. Implementation follows specification."*

— File Organization Specification, 2025-10-30
