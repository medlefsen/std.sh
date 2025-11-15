# MESO Layer Architecture & --only-core Design

## Problem Statement

Currently, there's no distinction between architectural layers (CORE, MESO, MACRO, META) when scanning/searching directories. The system needs to:

1. Prevent scanning MESO directories (like `scripts/`) inside DOCS and SPOKES
2. Implement the micro <-> meso <-> macro <-> meta hierarchy
3. Add `--only-core` flag to control MESO layer visibility

## Hierarchy Definition

Based on user clarification:

```
META (apart from hierarchy)
  ↓
MACRO ("should have" files)
  ↓
MESO (middle layer: scripts/, etc.) ← **Between SPOKES/DOCS and CORE**
  ↓
MICRO/CORE (core files)
```

**Key principle**: `micro <-> meso <-> macro <-> meta`

## MESO Layer Rules

### What is MESO?
- **Definition**: Middle layer directories that exist between CORE (micro) and "should have" files (macro)
- **Examples**: `scripts/`, utility directories, tooling directories
- **Position**: Between DOCS/SPOKES and the core content

### Proscription Rule
**CRITICAL**: `scripts/` (and other MESO directories) should **NEVER** be scanned inside DOCS and SPOKES

**Why**:
- DOCS and SPOKES are content/documentation layers
- Scanning for MESO (scripts/) inside them violates layer separation
- Creates confusion between infrastructure (MESO) and content (DOCS/SPOKES)

## --only-core Flag Design

### Purpose
Avoid searching MESO directories like `scripts/` inside SPOKES and DOCS

### Syntax
```bash
./sbmerge.sh --only-core <args...>
```

### Behavior

**Without --only-core** (default):
- All layers visible: CORE + MESO + MACRO + META
- `scripts/` can be found anywhere in the tree
- No layer-aware filtering

**With --only-core**:
- Only CORE (micro) layer visible when searching DOCS/SPOKES
- MESO directories (scripts/, etc.) excluded from searches inside DOCS/SPOKES
- Enforces layer separation: DOCS/SPOKES → CORE only, skip MESO

### Implementation Strategy

#### 1. Define MESO Directory List
```bash
# Global array of MESO directories to exclude
declare -a MESO_DIRS=(
  "scripts"
  # Add other MESO directories as identified
)
```

#### 2. Add --only-core Flag Parsing
```bash
# In option parsing section (after line 3539)
--only-core)
  # Set phase: restrict to CORE layer only
  ONLY_CORE=1
  echo "[set] Only-core mode: MESO directories excluded from DOCS/SPOKES"
  shift
  ;;
```

#### 3. Implement Layer-Aware Search Functions

```bash
# Layer-aware find function
layer_aware_find() {
  local search_root="$1"
  shift  # Remaining args are find options

  if [[ "$ONLY_CORE" -eq 1 ]]; then
    # Build exclusion predicates for MESO directories
    local exclusions=()
    for meso_dir in "${MESO_DIRS[@]}"; do
      # Exclude MESO dirs inside DOCS and SPOKES
      exclusions+=(-path "$search_root/DOCS/*/$meso_dir" -prune -o)
      exclusions+=(-path "$search_root/SPOKES/*/$meso_dir" -prune -o)
    done

    # Execute find with MESO exclusions
    find "$search_root" "${exclusions[@]}" "$@"
  else
    # Default: no layer filtering
    find "$search_root" "$@"
  fi
}
```

#### 4. Apply to Relevant Operations

Search operations that need layer-awareness:
- Archive scanning
- File discovery
- Merge operations
- Content indexing

Example usage:
```bash
# Instead of:
# find "$SANDBOX" -type f

# Use:
layer_aware_find "$SANDBOX" -type f
```

## MESOCORE Quadrilateral

### Structure
```
         /
        / \
       /   \
    CORE---DOCS
      |  X  |
    SPOKES-?
```

**Vertices**:
1. `/` (root)
2. `CORE` (micro layer)
3. `DOCS` (meso layer - promoted)
4. `SPOKES` (meso layer - promoted)

### Quadrilateral States
With 4 vertices, there are **4! = 24 permutation states**

The user mentioned each vertex has a "5D state system in 3D-5D lagrangian", suggesting:
- Each vertex: 5-dimensional state space
- Total: 4 vertices × 5 dimensions = 20-dimensional configuration space
- Quadrilateral: 24 permutation states

This relates to the symlation (symlink) states and how files move through the quadrilateral.

## Implementation Checklist

### Phase 1: Foundation
- [ ] Define MESO_DIRS array
- [ ] Add --only-core flag parsing
- [ ] Add ONLY_CORE=0 initialization

### Phase 2: Layer-Aware Functions
- [ ] Implement layer_aware_find()
- [ ] Implement layer_aware_grep()
- [ ] Test exclusion predicates

### Phase 3: Integration
- [ ] Apply to archive scanning
- [ ] Apply to file discovery
- [ ] Apply to merge operations
- [ ] Test with DOCS/SPOKES structures

### Phase 4: Documentation
- [ ] Update usage() with --only-core
- [ ] Document MESO layer concept
- [ ] Add examples to help text

## Testing Strategy

### Test Case 1: MESO Detection
```bash
# Create test structure
mkdir -p test/DOCS/subdoc/scripts
mkdir -p test/SPOKES/subspoke/scripts
mkdir -p test/CORE/scripts

# Without --only-core: should find all 3
layer_aware_find test -name "scripts" -type d

# With --only-core: should find only test/CORE/scripts
ONLY_CORE=1 layer_aware_find test -name "scripts" -type d
```

### Test Case 2: Content Preservation
```bash
# Verify CORE scripts/ is still accessible
ONLY_CORE=1 layer_aware_find test/CORE -name "scripts" -type d
# Expected: test/CORE/scripts

# Verify DOCS/SPOKES scripts/ are excluded
ONLY_CORE=1 layer_aware_find test/DOCS -name "scripts" -type d
# Expected: (empty)
```

## Semantic Clarification: --scope vs --no-scope

### Current --scope Implementation
```bash
--scope <tag_or_path>
# Purpose: Configure WHAT to include/exclude (Set phase)
# Stores in: SCOPE_ARGS array
```

### Semantic Questions
1. Does --scope mean "include only this" or "this is in scope"?
2. Is --no-scope the negation (exclude) or absence (no scoping)?
3. How does --scope interact with --only-core?

### Proposed Semantics

**--scope** (inclusion):
- Defines what IS in scope
- Example: `--scope CORE` = only CORE is in scope
- Multiple: `--scope CORE --scope DOCS` = CORE and DOCS in scope

**--no-scope** (exclusion):
- Defines what IS NOT in scope
- Example: `--no-scope MESO` = MESO excluded from scope
- Multiple: `--no-scope scripts --no-scope temp` = exclude both

**--only-core** (preset):
- Shorthand for `--scope CORE --no-scope MESO`
- Convenience flag for common use case
- Enforces layer separation in DOCS/SPOKES

### Interaction Rules
```
--only-core overrides general scope settings for layer-specific operations
--scope and --no-scope are complementary (inclusion + exclusion)
Layer rules (micro/meso/macro/meta) override generic scope when specified
```

## Related Systems

### Symlation Awareness
- Red broken symlinks define what to add/remove
- Symlationning states interact with quadrilateral states
- Need to integrate layer-awareness with symlink state management

### Archive Updating
- When files commit to quadrilateral (tree/git/path/archive)
- Need to update archives for resident files
- Must respect layer boundaries when updating

### Manifest Integration
- Manifests can be live or read-only, remote or local
- Manifest scope must respect layer boundaries
- --only-core affects manifest scanning

## Status

📋 **DESIGN PHASE** - Implementation requires user validation

## Next Steps

1. Validate MESO directory list (scripts/, what else?)
2. Confirm --only-core behavior specification
3. Clarify --scope vs --no-scope semantics
4. Begin Phase 1 implementation (flag + initialization)
5. Implement layer_aware_find() with tests

## Questions for User

1. What other directories besides `scripts/` are in the MESO layer?
2. Should --only-core be a binary flag or accept arguments (e.g., `--only-core=strict`)?
3. How should --only-core interact with existing --scope and --hidden flags?
4. Are there operations besides find/grep that need layer-awareness?
5. Should MESO exclusion apply only to DOCS/SPOKES or also to other directories?
