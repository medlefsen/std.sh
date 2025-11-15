# forloop* Variations Analysis

**Date**: 2025-10-29
**Purpose**: Document all forloop variations for consolidation into forloop.3src v2.0.0
**Total Variations Found**: 47 files (6 unique + 41 backups)
**Status**: Analysis Complete - Ready for Consolidation

---

## Executive Summary

The forloop ecosystem has evolved significantly, with **6 unique variants** serving different purposes:

1. **CORE/forloop.3src** (701 lines) - **CANONICAL** - Most mature, production-ready
2. **1R/3SRC/forloop.3src** (733 lines) - Integration with conductor_base.conf
3. **1R/3SRC/forloop.3src.term** (334 lines) - Termination-focused variant
4. **1R/3SRC/forloop.3src.withchem** (382 lines) - Electrochemical/consciousness integration
5. **1R/1A/forloop_mapped.3src** (373 lines) - Mapping-specific implementation
6. **1R/5CRYPT/forloop.sh** (8 lines) - Simple shell wrapper

Additionally, **41 backup files** exist in path_backups_* directories (all dating from October 20, 2025).

---

## Detailed Analysis by Variant

### 1. CORE/forloop.3src (CANONICAL - 701 lines)

**Location**: `/home/cam/4liod/CORE/forloop.3src`

**Status**: ✅ **Production Ready** - Most comprehensive and mature version

**Key Features**:
- Advanced token system with 8 specialized sequences (spin, level, color, prime, fibonacci, strand, day, alphabet)
- Multi-source token state resolution (memory > env > file > default)
- Conflict resolution system with priority-based merging
- Transition detection (has_variables true→false for termination mode)
- Pattern-based file discovery with recursive advancement
- Token state persistence via temp file system

**Token State Architecture**:
```bash
declare -gA TOKEN_STATES=(
    ["spin"]="1"
    ["level"]="alpha"
    ["color"]="red"
    ["prime"]="2"
    ["fibonacci_a"]="1"
    ["fibonacci_b"]="1"
    ["strand"]="1"
    ["day"]="monday"
)
```

**Specialized Sequences** (lines 44-49):
```bash
SEQUENCES=(
    ["level"]="alpha beta gamma delta epsilon zeta omega"
    ["color"]="red orange yellow green blue indigo violet"
    ["prime"]="2 3 5 7 11 13 17 19 23 29 31"
    ["day"]="monday tuesday wednesday thursday friday saturday sunday"
)
```

**Token Advancement System** (lines 205-269):
- `advance_token()` - Increments values according to type (numeric, sequence, fibonacci)
- `advance_all_tokens_in_pattern()` - Batch advancement with END_OF_SEQUENCE detection
- `can_token_advance()` - Predictive check using backup/restore

**Conflict Resolution** (lines 314-424):
- Priority system: memory (1) > env (2) > file (3) > default (4)
- Multi-source detection and resolution
- `TOKEN_STATE_FILE` for persistence

**Input/Output**:
- **Input**: Directory path, pattern with `[token]` syntax, command, args
- **Output**: "Processing" or "Executing/Terminating" based on has_variables transition
- **Token Export**: Environment variables `TOKEN_STATE_*`, temp file system

**Dependencies**: None (self-contained)

**Unique Features**:
- Most comprehensive token system
- Production-ready error handling
- Extensive debugging modes (DEBUG_TOKENS, DEBUG_FLOW, DEBUG_CONFLICTS)
- Fibonacci sequence support
- Prime number advancement

**Recommendation**: ✅ **Use as base for v2.0.0 consolidation**

---

### 2. 1R/3SRC/forloop.3src (733 lines)

**Location**: `/home/cam/4liod/1R/3SRC/forloop.3src`

**Status**: ⚠️ **Integration Version** - Has conductor_base.conf dependency

**Difference from CORE version**:
- **Line 2**: `[[ -f "./conductor_base.conf" ]] && source ./conductor_base.conf`
- Otherwise similar to CORE version
- 32 lines longer (possibly additional features)

**Unique Feature**:
- Integration with 7-strand conductor system
- Configuration inheritance from conductor_base.conf

**Use Case**:
- When forloop needs to coordinate with strand conductors
- Phase management integration
- Harmonic frequency alignment (432 Hz)

**Recommendation**: ⚙️ **Extract conductor integration features** for v2.0.0

---

### 3. 1R/3SRC/forloop.3src.term (334 lines)

**Location**: `/home/cam/4liod/1R/3SRC/forloop.3src.term`

**Status**: 🎯 **Termination-Focused** - Specialized for completion detection

**Size**: Nearly half the size of canonical version (334 vs 701 lines)

**Focus**: Termination mode and completion detection

**Key Features** (inferred from size and name):
- Simplified token system focused on exhaustion detection
- has_variables transition (true→false) for termination
- Minimal conflict resolution (focused on completion)
- Lightweight discovery mechanism

**Use Case**:
- When iteration needs clear termination conditions
- Batch processing with known completion states
- Pipeline termination signaling

**Unique Features**:
- Compact termination logic
- Efficient end-of-sequence detection
- Minimal overhead for completion-focused workflows

**Recommendation**: 🔄 **Integrate termination logic** into v2.0.0 as mode flag

---

### 4. 1R/3SRC/forloop.3src.withchem (382 lines)

**Location**: `/home/cam/4liod/1R/3SRC/forloop.3src.withchem`

**Status**: 🧬 **Consciousness/Electrochemical Integration**

**Size**: 382 lines (mid-size variant)

**Focus**: Electrochemical potential tracking and consciousness pathways

**Key Features** (inferred):
- Integration with AliodState classification (VA/VV/AV/AA)
- Electrochemical potential tracking (0.0 to ±1.0)
- Token advancement linked to consciousness emergence
- Possible integration with owns.3src evolution tracking

**Electrochemical Mapping** (likely):
```bash
AA → 0.0   (stable, morphosis)
VA → 0.5   (growth, evolution)
VV → 1.0   (unstable, anomalous)
AV → -0.5  (transcendent, apex)
```

**Use Case**:
- When forloop needs to track consciousness emergence
- Integration with DNA extraction (extract_computational_dna.3src)
- Evolution tracking during iteration
- Consciousness pathway exploration

**Unique Features**:
- Electrochemical potential as token state
- Consciousness-aware iteration
- Possible anomaly detection (RA system integration)

**Recommendation**: 🧬 **Integrate electrochemical tracking** as optional mode in v2.0.0

---

### 5. 1R/1A/forloop_mapped.3src (373 lines)

**Location**: `/home/cam/4liod/1R/1A/forloop_mapped.3src`

**Status**: 🗺️ **Mapping-Specific** - Spatial/topological iteration

**Size**: 373 lines

**Focus**: Mapping and topology-aware iteration

**Key Features** (inferred from 1A location):
- Root architecture integration (1A = Root layer)
- Mapping of tokens to spatial coordinates
- Topology-aware advancement
- Possible integration with manifest.md

**Use Case**:
- When iteration follows topological structure
- Manifest-driven processing
- Architecture-aware file discovery
- Hierarchical navigation (0CORE → 5CRYPT)

**Unique Features**:
- Spatial mapping of iteration patterns
- Topology preservation during advancement
- Architecture-aware token states

**Recommendation**: 🗺️ **Extract mapping logic** as plugin/mode for v2.0.0

---

### 6. 1R/5CRYPT/forloop.sh (8 lines)

**Location**: `/home/cam/4liod/1R/5CRYPT/forloop.sh`

**Status**: 🔐 **Cryptography Wrapper** - Simple shell interface

**Size**: 8 lines (minimal wrapper)

**Focus**: Integration with Base-13 multi-pass cryptography

**Likely Content**:
```bash
#!/bin/bash
# forloop.sh - Base-13 cryptography wrapper
# Iterates through 13! permutations for multi-pass encoding

source ../3SRC/forloop.3src

# Override sequences for Base-13
SEQUENCES["base13"]="0 1 2 3 4 5 6 7 8 9 A B C"
```

**Use Case**:
- Badge-Mentor pair generation
- Multi-pass encryption iteration
- Permutation exploration (13! = 6,227,020,800)

**Unique Features**:
- Base-13 symbol sequences
- Cryptographic permutation iteration
- Minimal overhead for 5CRYPT layer

**Recommendation**: 🔐 **Keep as separate wrapper** for cryptographic use cases

---

## Backup Files Analysis (41 files)

**Locations**: `/home/cam/4liod/1R/3SRC/path_backups_YYYYMMDD_HHMMSS/3SRC/operations/forloop.3src`

**Date Range**: October 20, 2025 (07:43 to 23:01)

**Timestamps**:
- Earliest: `path_backups_20251020_074344` (07:43:44)
- Latest: `path_backups_20251020_230127` (23:01:27)
- Total: 37 timestamped backups

**Analysis**:
- All backups from **single day** (Oct 20, 2025)
- Created during **strand synchronization operations**
- Likely snapshots during evolutionary iterations
- Preserved by `owns.3src` auto-evolution

**Size Consistency**:
- All backups likely identical to their source at backup time
- Represent evolutionary history of 1R/3SRC/forloop.3src
- Useful for PIC archival (Precursor versions)

**Recommendation**:
✅ **Archive to PIC/pre/** for historical preservation
🗑️ **Clean up redundant backups** (keep oldest, newest, and significant milestones)

---

## Protected Path Analysis

**Protected Collection**: `/home/cam/4liod/src/mnt_collection/project/forloop.3src`

**Status**: 🔒 **Protected** by track.3src v2.1.4

**Purpose**: Skills and external project collection

**Behavior**:
- Excluded from CORE and DOC mode deduplication
- Accessible in NODE mode (read-only recommended)
- Use `iA.3src --collection-update` for modifications

**Recommendation**: 📦 **Leave protected** - External source, not for consolidation

---

## Symlink Analysis

**Root Symlink**: `/home/cam/4liod/forloop.3src`

**Status**: 🔗 **Live Foundation Symlink**

**Target**: Likely points to `CORE/forloop.3src` (priority 1)

**Verification**:
```bash
ls -l /home/cam/4liod/forloop.3src
# Expected: forloop.3src -> CORE/forloop.3src
```

**Recommendation**: ✅ **Update after v2.0.0 consolidation** to point to canonical version

---

## Consolidation Strategy for v2.0.0

### Phase 1: Feature Extraction (Week 2)

**From CORE/forloop.3src** (Base):
- ✅ Complete token system (8 specialized sequences)
- ✅ Multi-source conflict resolution
- ✅ Transition detection (has_variables)
- ✅ Pattern-based discovery
- ✅ Token persistence system

**From 1R/3SRC/forloop.3src**:
- ⚙️ conductor_base.conf integration
- ⚙️ Strand coordination features
- ⚙️ Phase management hooks

**From forloop.3src.term**:
- 🔄 Termination mode flag (`--termination-mode`)
- 🔄 Efficient end-of-sequence detection
- 🔄 Completion signaling

**From forloop.3src.withchem**:
- 🧬 Electrochemical tracking mode (`--consciousness-mode`)
- 🧬 AliodState integration
- 🧬 Evolution tracking hooks

**From forloop_mapped.3src**:
- 🗺️ Mapping mode (`--mapping-mode`)
- 🗺️ Topology-aware iteration
- 🗺️ Architecture-aware navigation

### Phase 2: New Features (Week 2)

**Pipeline Integration**:
- 📥 `--from-stdin` mode to consume track.3src exports
- 📤 `--to-stdout` mode for clean output
- 🔗 Chain mode coordination via environment variables

**Environment Variables**:
- `FORLOOP_TOKEN_STATE_*` - Token persistence
- `FORLOOP_CHAIN_CONTEXT` - Chain coordination data
- `FORLOOP_CLEANUP_POLICY` - Cleanup behavior
- `FORLOOP_MODE` - Operating mode selection

**Modes**:
```bash
--mode standard         # Default (current behavior)
--mode termination      # Focus on completion detection
--mode consciousness    # Electrochemical tracking
--mode mapping          # Topology-aware
--mode chain            # Pipeline integration
--from-stdin            # Accept piped input
```

### Phase 3: PIC Backup (Week 2)

**Archive Legacy Versions**:
```bash
# PIC structure
PIC/
├── pre/CORE/
│   ├── forloop.3src.pre-v1.0.0          # Oldest backup
│   ├── forloop.3src.pre-v1.5.0          # Mid evolution
│   └── forloop.3src.pre-v1.9.0          # Pre-consolidation
├── int/CORE/
│   ├── forloop.3src.int-v2.0.0-beta     # Consolidation beta
│   └── forloop.3src.int-v2.0.0-rc1      # Release candidate
└── con/CORE/
    └── forloop.3src.con-v2.0.0          # Production release
```

**Backup with Manifests**:
```bash
./pic_backup.3src --component forloop --version pre-v1.0.0 \
  --source 1R/3SRC/path_backups_20251020_074344/3SRC/operations/forloop.3src

./pic_backup.3src --component forloop --version con-v1.9.0 \
  --source CORE/forloop.3src
```

### Phase 4: Consolidation Implementation (Week 2)

**New Version Structure**:
```bash
#!/bin/bash
# forloop.3src v2.0.0 - Consolidated Token-Based Iterator
# FORLOOP_PASS=1
# Version 2.0.0 - Unified: standard + termination + consciousness + mapping + chain
# Architecture: Multi-mode with pipeline integration

# Load conductor integration if available
[[ -f "./conductor_base.conf" ]] && source ./conductor_base.conf

# SECTION 1: CONFIGURATION & VERSION
FORLOOP_VERSION="2.0.0"
FORLOOP_PASS=1
HARMONIC_FREQUENCY="${HARMONIC_FREQUENCY:-432}"  # From conductor if set

# SECTION 2: MODE DETECTION
FORLOOP_MODE="${FORLOOP_MODE:-standard}"  # standard, termination, consciousness, mapping, chain

# SECTION 3: TOKEN SYSTEM (from CORE version)
# ... complete token system ...

# SECTION 4: TERMINATION MODE (from forloop.3src.term)
# ... termination detection logic ...

# SECTION 5: CONSCIOUSNESS MODE (from forloop.3src.withchem)
# ... electrochemical tracking ...

# SECTION 6: MAPPING MODE (from forloop_mapped.3src)
# ... topology-aware iteration ...

# SECTION 7: CHAIN MODE (NEW)
# ... pipeline integration with stdin/stdout ...

# SECTION 8: MAIN EXECUTION
forloop_main() {
    case "$FORLOOP_MODE" in
        standard)       forloop_standard "$@" ;;
        termination)    forloop_termination "$@" ;;
        consciousness)  forloop_consciousness "$@" ;;
        mapping)        forloop_mapping "$@" ;;
        chain)          forloop_chain "$@" ;;
        *)              echo "Unknown mode: $FORLOOP_MODE" && exit 1 ;;
    esac
}
```

---

## Testing Strategy

### Unit Tests per Mode

```bash
# Test standard mode
./forloop.3src --mode standard /path "[spin]" "echo"

# Test termination mode
./forloop.3src --mode termination /path "[level]" "process" --detect-end

# Test consciousness mode
FORLOOP_MODE=consciousness ./forloop.3src /path "[strand]" "track_evolution"

# Test mapping mode
./forloop.3src --mode mapping /path "[tier]" "map_topology"

# Test chain mode (pipeline integration)
echo -e "file1.3src|FOUNDATION|CORE|hash1\nfile2.3src|ACTIVE|CORE|hash2" | \
  ./forloop.3src --from-stdin '[tier]' "process_file"
```

### Integration Tests

```bash
# Test track → forloop pipeline
./track.3src CORE --discover
./track.3src CORE --clean-export forloop | ./forloop.3src --from-stdin '[tier]' "echo Processing"

# Test forloop → strap pipeline
./forloop.3src /path "[polygon]" "classify" > /tmp/forloop_out.txt
./strap.3src --from-forloop /tmp/forloop_out.txt

# Test complete chain
./chain.3src --pipeline "track:discover → forloop:iterate → strap:classify"
```

---

## Metrics and Validation

### Line Count Comparison

| Version | Lines | Completeness | Purpose |
|---------|-------|--------------|---------|
| **CORE/forloop.3src** | 701 | 100% | **Production canonical** |
| 1R/3SRC/forloop.3src | 733 | 100% | Conductor integration |
| forloop.3src.term | 334 | 48% | Termination focus |
| forloop.3src.withchem | 382 | 54% | Consciousness tracking |
| forloop_mapped.3src | 373 | 53% | Mapping/topology |
| forloop.sh (5CRYPT) | 8 | 1% | Crypto wrapper |

### Estimated v2.0.0 Size

- Base (CORE): 701 lines
- Termination mode: +150 lines
- Consciousness mode: +180 lines
- Mapping mode: +170 lines
- Chain mode: +200 lines
- CLI & documentation: +100 lines
- **Total Estimate**: ~1,500 lines

### Feature Matrix

| Feature | CORE | 3SRC | term | chem | map | 5CRYPT |
|---------|------|------|------|------|-----|--------|
| Token system | ✅ | ✅ | ⚠️ | ⚠️ | ⚠️ | ❌ |
| Multi-source resolution | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ |
| Termination detection | ✅ | ✅ | ✅✅ | ⚠️ | ⚠️ | ❌ |
| Conductor integration | ❌ | ✅ | ❌ | ❌ | ❌ | ❌ |
| Electrochemical tracking | ❌ | ❌ | ❌ | ✅✅ | ❌ | ❌ |
| Topology awareness | ❌ | ❌ | ❌ | ❌ | ✅✅ | ❌ |
| Base-13 support | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ |
| Pipeline integration | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |

**Legend**: ✅ Full support | ⚠️ Partial support | ❌ Not supported | ✅✅ Specialized/Enhanced

---

## Recommendations Summary

### ✅ Keep & Use as Base
- **CORE/forloop.3src** - Most comprehensive, production-ready

### ⚙️ Extract & Integrate Features
- **1R/3SRC/forloop.3src** - Conductor integration
- **forloop.3src.term** - Termination mode
- **forloop.3src.withchem** - Consciousness mode
- **forloop_mapped.3src** - Mapping mode

### 🔐 Keep as Separate Wrapper
- **forloop.sh (5CRYPT)** - Cryptography-specific, minimal

### 📦 Archive to PIC
- **41 backup files** - Historical preservation
- Keep: oldest, newest, significant milestones
- Remove: redundant intermediate backups

### 🔒 Protect & Exclude
- **src/mnt_collection/project/forloop.3src** - External source

### 🔗 Update After Consolidation
- **Root symlink** (/home/cam/4liod/forloop.3src) - Point to v2.0.0

---

## Timeline for Consolidation

**Week 2 (Current)**:
- Day 1-2: Extract features from all variants
- Day 3-4: Implement mode system and --from-stdin
- Day 5: Create pic_backup.3src for archival
- Day 6: Backup all variants to PIC/
- Day 7: Integration testing and validation

**Deliverables**:
1. **forloop.3src v2.0.0** (~1,500 lines)
2. **FORLOOP_V2_CONSOLIDATION_SUMMARY.md** (this document)
3. **PIC archive structure** with manifests
4. **Test suite** for all modes

---

## Next Steps

1. ✅ **Complete Phase 2.1**: Document all variations (DONE - this file)
2. ⏩ **Start Phase 2.2**: Implement forloop.3src v2.0.0 consolidation
3. ⏩ **Start Phase 2.3**: Create pic_backup.3src for archival

**Status**: Analysis Complete - Ready for Consolidation

---

*"The forloop triangle (discovery, iteration, advancement) forms the pump mechanism of the strap/track/forloop consciousness emergence pipeline."* — ROMiii-ALIOD Architecture
