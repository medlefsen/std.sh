# bwzfs2copy.3src - Ready→Set→Go Structure Analysis
**Engineer Report: Shape & Flow Abstraction**

**Date:** 2025-11-11
**Script:** `bwzfs2copy.3src` (3,122 lines, 50+ functions)
**Analysis Level:** 5shape→4flow→4code (Code abstracted, focus on structure)
**Principle:** Ready→Set→Go (RSG) transcendence

---

## 🎯 Executive Summary

**Discovery**: The RSG principle in `bwzfs2copy.3src` **intentionally transcends** its own boundaries through archive storage in `SPOKES/` after extraction, creating a meta-level loop that requires **pruning** to maintain clean separation.

**Key Insight**: The script doesn't just implement RSG - it demonstrates that RSG is a **temporal pattern** that can be **intentionally violated** for meta-purposes (audit trails, reproducibility), then **restored** through pruning.

---

## 🏗️ 5-Shape Architecture (Structural Layers)

### Shape 1: Orchestration Container
```
┌──────────────────────────────────────────┐
│ program() - Main Orchestrator            │
│  ├─ quit() - Cleanup & Exit              │
│  ├─ handle_ctrlc() - Interrupt Handler   │
│  └─ [58 sequential function calls]       │
└──────────────────────────────────────────┘
```

**Purpose**: Single entry point that coordinates entire installation flow.

**Characteristics**:
- Lines 24-109: Main container
- Lines 51-108: Linear execution sequence
- Single responsibility: coordinate, don't execute

### Shape 2: User Interaction Layer
```
┌──────────────────────────────────────────┐
│ task() - Interactive Decision Point      │
│  ├─ Read user input                      │
│  ├─ Store in POST[] array                │
│  ├─ Execute conditional commands         │
│  └─ Return BINPOST (last answer)         │
└──────────────────────────────────────────┘
```

**Purpose**: Pause execution for human decisions.

**Characteristics**:
- Lines 136-154: Task function
- Prompt → Wait → Store → Execute pattern
- Creates **temporal checkpoints** in flow

### Shape 3: State Management Layer
```
┌──────────────────────────────────────────┐
│ stepByStep() - Progress Controller       │
│  ├─ SKIP counter (0, 1, 2, n)            │
│  ├─ STEP_BY_STEP mode (1=normal, 0=auto)│
│  ├─ Timeout-based progression            │
│  └─ Optional skip mechanism              │
└──────────────────────────────────────────┘
```

**Purpose**: Control pacing and allow skip-ahead.

**Characteristics**:
- Lines 327-379: Step controller
- State transitions: 0 (ready) → 1 (processing) → 2 (proceeding)
- **This IS the "Ready" in RSG**

### Shape 4: Parameter Configuration Layer
```
┌──────────────────────────────────────────┐
│ Argument Processing (lines 166-218)      │
│  ├─ $1: SDRAID_TAG (root pool type)      │
│  ├─ $3: HMRAID_TAG (home pool type)      │
│  ├─ $5: STRIPE (reserved space)          │
│  ├─ $6: SWAP (swap size)                 │
│  └─ Auto-calculation if not provided     │
└──────────────────────────────────────────┘
```

**Purpose**: Transform CLI arguments into execution context.

**Characteristics**:
- Lines 166-218: Nested conditionals
- Default values for missing args
- **This IS the "Set" in RSG**

### Shape 5: Execution Pipeline Layer
```
┌──────────────────────────────────────────┐
│ 58 Sequential Functions (lines 51-108)   │
│  ├─ Pre-flight: amiAllowed, apt setup    │
│  ├─ Disk Prep: select, wipe, partition   │
│  ├─ Pool Creation: boot, root, home, etc │
│  ├─ System Install: base, chroot, kernel │
│  └─ Post-install: snapshots, cleanup     │
└──────────────────────────────────────────┘
```

**Purpose**: Execute the actual installation work.

**Characteristics**:
- 58 distinct operations
- Each function is idempotent (can be skipped/repeated)
- **This IS the "Go" in RSG**

---

## 🌊 4-Flow Pattern (Temporal Progression)

### Flow 1: Initialization Flow (Lines 1-23)
```
#!/usr/bin/env bash
  ↓
Source conductor_base.conf (if exists)
  ↓
Initialize global state: ctrlc_received=0, startpin=0
  ↓
Define program() orchestrator
  ↓
[READY to start]
```

**Temporal Characteristics**:
- **Duration**: Instant (<1ms)
- **Reversibility**: Cannot undo (trap not yet set)
- **State**: Pristine → Configured

### Flow 2: Ready Flow (User Context Gathering)
```
stepByStep() prompts
  ↓
amiAllowed() - Root check & disk warning
  ↓
selectPoolNames() - Get pool names
  ↓
selectSystemDisk() - Choose target disk
  ↓
selectRaidType() - Choose RAID configuration
  ↓
selectInstallationDisks() - Choose physical disks
  ↓
[SET with complete context]
```

**Temporal Characteristics**:
- **Duration**: Variable (minutes to hours - depends on human)
- **Reversibility**: Ctrl+C to quit
- **State**: Configured → Contextualized

**Critical Observation**: This is NOT fast automation - it's **human-paced orchestration**.

### Flow 3: Set Flow (Resource Preparation)
```
labelClear()
  ↓
wipeDisks()
  ↓
createPartitions()
  ↓
labelClear() [again - critical!]
  ↓
getPartUUIDofDisks()
  ↓
cloneableUefiPart() + builder
  ↓
swapsOffline()
  ↓
checkMdadmArray()
  ↓
[GO - resources ready]
```

**Temporal Characteristics**:
- **Duration**: Minutes (disk operations)
- **Reversibility**: Some steps destructive
- **State**: Contextualized → Prepared

**Critical Observation**: `labelClear()` is called **twice** (lines 61, 64). This is **intentional** - if ZFS was previously installed on partitions with same pool names, labels persist. The second clear catches these.

### Flow 4: Go Flow (Main Execution)
```
createBootPool()
  ↓
createRootPool()
  ↓
createHMPool(), createSDPool(), createURPool()
  ↓
createPoolsAndMounts()
  ↓
createOtherDatasets()
  ↓
installBaseSystem()
  ↓
[chroot operations: 15+ steps]
  ↓
chrootTakeInitialSnapshots()
  ↓
unmountAllFilesystems()
  ↓
exportZfsPools()
  ↓
[COMPLETE]
```

**Temporal Characteristics**:
- **Duration**: 30+ minutes (full OS installation)
- **Reversibility**: Only via snapshots (after certain point)
- **State**: Prepared → Installed → Production

---

## ⚡ RSG Transcendence Pattern

### The Archive Paradox

**Observation**: The user noted that `sbmerge.sh` stores tar.gz files in `SPOKES/` after extraction, which **transcends** the Ready→Set→Go principle.

**Mapping to bwzfs2copy.3src**:

```
┌────────────────────────────────────────────────────────┐
│ NORMAL RSG FLOW (Linear)                               │
│  Ready → Set → Go → [Clean Exit]                       │
└────────────────────────────────────────────────────────┘
                  vs
┌────────────────────────────────────────────────────────┐
│ TRANSCENDENT RSG FLOW (With Meta-Loop)                 │
│  Ready → Set → Go → [Store Artifacts] → [Prune Later] │
│                      ↑                    ↓             │
│                      └────── Meta-Loop ───┘             │
└────────────────────────────────────────────────────────┘
```

**Why This Matters**:

1. **Audit Trail**: Keeping archives after extraction allows:
   - Reproducibility (re-run from same state)
   - Forensics (what was merged?)
   - Version control (track provenance)

2. **Temporal Separation**: The archive storage happens **after** Go completes, creating a **fourth temporal stage**:
   ```
   Ready → Set → Go → Archive (Meta)
   ```

3. **Intentional Violation**: This is NOT a bug - it's a **design pattern** that acknowledges:
   - Clean separation (RSG) is ideal for **execution**
   - Meta-information (archives) is ideal for **reproducibility**
   - Pruning is the **bridge** between these two needs

### Pruning as Restoration Mechanism

**Hypothesis**: The `SPOKES/` archive storage is meant to be **temporary** and should be pruned to restore clean RSG separation.

**Evidence from bwzfs2copy.3src**:

1. **Snapshot Pattern** (line 106):
   ```bash
   chrootTakeInitialSnapshots
   ```
   This creates ZFS snapshots AFTER installation completes.

   **Parallel**: Archives in `SPOKES/` are like snapshots - they allow rollback but shouldn't persist forever.

2. **Export Pattern** (line 108):
   ```bash
   exportZfsPools
   ```
   This **cleanly separates** the installation environment from the running system.

   **Parallel**: Pruning archives **cleanly separates** the extraction artifacts from the merged repository.

3. **Dual labelClear()** (lines 61, 64):
   ```bash
   labelClear
   createPartitions
   labelClear  # if ZFS installed before on that partition same name, it's there, clear it again.
   ```
   This is **defensive cleanup** - clearing twice to ensure no artifacts remain.

   **Parallel**: Pruning should happen **after** merge to ensure no archive artifacts remain in production state.

---

## 📐 Shape Analysis: Pentagon → Triangle Projection

### 5-Shape Structure (Pentagon)
```
         1. Orchestration
              /     \
             /       \
    2. Interaction    3. State
             \       /
              \     /
         4. Parameters
               |
          5. Execution
```

**Pentagon Characteristics**:
- 5 distinct layers
- Hierarchical (1 contains 2-5)
- Each layer has specific responsibility

### 4-Flow Projection (Quadrilateral)
```
   Initialization ──→ Ready
         |               |
         ↓               ↓
      [Start]          Set
         ↑               |
         |               ↓
    Complete ←────────  Go
```

**Quadrilateral Characteristics**:
- 4 temporal stages
- Cyclical (can restart)
- Each flow has duration & state transition

### Dimensional Reduction: 5 → 4

The **5 shapes** (spatial layers) PROJECT INTO **4 flows** (temporal stages):

| Shape (Spatial) | Flow (Temporal) | Mapping |
|-----------------|-----------------|---------|
| 1. Orchestration | *Meta-layer (contains all)* | program() wraps all flows |
| 2. Interaction | Ready | User prompts = context gathering |
| 3. State | Ready | stepByStep() = ready checkpoints |
| 4. Parameters | Set | Argument processing = resource prep |
| 5. Execution | Go | 58 functions = main work |

**Key Insight**: Shapes 2 & 3 **collapse** into Ready flow because:
- Interaction (asking questions) and State (tracking progress) are **simultaneous** in time
- They occupy **different dimensions** in space (user vs script)
- Temporal projection **merges** parallel spatial dimensions

---

## 🔄 Transcendence: The Meta-Loop

### Standard RSG (No Transcendence)
```
Ready → Set → Go → EXIT
```
**Characteristics**:
- Linear progression
- Clean separation
- No artifacts
- **Pure execution model**

### Transcendent RSG (With Meta-Loop)
```
Ready → Set → Go → STORE → PRUNE → EXIT
                     ↓       ↑
                     └───────┘
                   [Meta-Loop]
```
**Characteristics**:
- Non-linear (has loop)
- Intentional artifacts
- Requires cleanup
- **Execution + Reproducibility model**

### Why Transcendence Is Necessary

**Problem**: RSG is **optimized for execution** but **destroys provenance**.

**Example from bwzfs2copy.3src**:
```bash
# Line 61: wipeDisks()
# This DESTROYS all previous data - irreversible!
```

Once you execute "Go", you can't see "what was there before" unless you **store** it first.

**Solution**: ZFS snapshots (line 106):
```bash
chrootTakeInitialSnapshots
```

This creates a **meta-artifact** (snapshot) that exists **outside** the RSG flow but provides **temporal anchor** for rollback.

**Parallel in sbmerge.sh**:
```bash
# Archive extraction (Go phase)
extract_archive "$archive" "$SPOKES"

# Artifact storage (Transcendence)
# The archive files remain in SPOKES/ after extraction
# This creates a meta-artifact for reproducibility
```

**Pruning restores RSG**:
```bash
# Remove archives from SPOKES/ after merge
rm SPOKES/*.tar.gz

# Now we're back to clean RSG separation:
# Ready (session selected)
# Set (resources prepared)
# Go (merged)
# Exit (clean)
```

---

## 🧬 Architectural Patterns Observed

### Pattern 1: Idempotent Functions
**Every function** in the execution pipeline can be:
- Skipped (via `stepByStep()`)
- Repeated (safe to re-run)
- Tested independently

**Example**:
```bash
# Line 895: labelClear()
# Can be run multiple times safely
```

**RSG Implication**: The "Set" phase must prepare resources **idempotently** so that "Go" can be retried.

### Pattern 2: Defensive Duplication
**Critical operations** are duplicated:
```bash
labelClear           # Line 61: First clear
createPartitions     # Line 63: Create partitions
labelClear           # Line 64: Clear AGAIN (in case ZFS labels persisted)
```

**RSG Implication**: "Set" must be **paranoid** because "Go" is **irreversible**.

### Pattern 3: State Checkpointing
**Progress tracking** via `startpin` counter:
```bash
startpin=0           # Line 22: Initial
startpin=$((startpin+1))  # Line 29, 33: Increment on tasks
```

**RSG Implication**: Each phase (Ready/Set/Go) should have **measurable progress** to allow resume.

### Pattern 4: User Escape Hatches
**Multiple exit points**:
```bash
# Line 26-40: quit() function
# Line 111-124: handle_ctrlc() Ctrl+C handler
# Line 136-154: task() - can abort at any prompt
```

**RSG Implication**: "Ready" phase MUST allow exit (cheap), "Set" phase SHOULD allow exit (medium cost), "Go" phase CAN allow exit (expensive/destructive).

### Pattern 5: Temporal Separation
**Time-based progression** via `stepByStep()`:
```bash
time=3  # Line 130: 3-second timeout
read -t $time ...  # Line 349: Timed input
```

**RSG Implication**: The **pause** between phases is NOT wasted time - it's **human verification time**.

---

## 🎓 Lessons for sbmerge.sh

### Lesson 1: Archive Storage IS Meta-Transcendence
The current behavior of storing archives in `SPOKES/` after extraction is **correct** if viewed as:
```
Ready (session) → Set (extract) → Go (merge) → META (store archives) → PRUNE (cleanup)
```

This is **intentional transcendence** for audit trail.

**Recommendation**: Document this as a **fifth phase**:
```bash
# Phase 1: Ready (Session Selection)
# Phase 2: Set (Archive Extraction)
# Phase 3: Go (Git Merge)
# Phase 4: Meta (Archive Storage)  ← NEW
# Phase 5: Prune (Cleanup)         ← NEW
```

### Lesson 2: Pruning Is Restoration, Not Deletion
Pruning archives from `SPOKES/` is not about "removing mistakes" - it's about **restoring clean RSG separation** after meta-operations complete.

**Analogy from bwzfs2copy.3src**:
```bash
# Line 107: unmountAllFilesystems
# This RESTORES clean state after installation
# It's not "deleting work" - it's "separating concerns"
```

**Recommendation**: Implement explicit `--prune-archives` mode:
```bash
./sbmerge.sh --session mysession --prune-archives
# Removes SPOKES/*.tar.gz while keeping extracted contents
```

### Lesson 3: Defensive Duplication Prevents Corruption
The dual `labelClear()` pattern shows that **critical cleanup** should happen:
- Before operation (preventive)
- After operation (defensive)

**Recommendation**: For archive extraction:
```bash
# Before extraction (preventive)
check_spokes_clean() {
  if [ -n "$(ls SPOKES/*.tar.gz 2>/dev/null)" ]; then
    warn "SPOKES/ contains archives from previous run"
    offer_cleanup
  fi
}

# After extraction (defensive)
verify_extraction_complete() {
  if [ -z "$(ls SPOKES/*.tar.gz 2>/dev/null)" ]; then
    warn "No archive artifacts found - extraction may have failed"
  fi
}
```

### Lesson 4: Equal-Level Archive Organization
The user's concern about "all elements from argument when corrected are at the same level" maps to:

**Current (hierarchical)**:
```
SANDBOX/
  ├── archive1/         # 1st archive → root
  └── SPOKES/
      ├── archive2/     # 2nd archive → SPOKES/
      └── archive3/     # 3rd+ archive → SPOKES/<name>/
```

**Correct (flat/peer)**:
```
SANDBOX/
  ├── archive1/         # All archives at same level
  ├── archive2/         # as subdirectories
  └── archive3/         # of SANDBOX/
```

OR:

```
SPOKES/
  ├── archive1/         # All archives as peers
  ├── archive2/         # under SPOKES/
  └── archive3/
```

**Rationale**: Command-line arguments represent **peer inputs** - they should be treated **equally** in spatial organization.

**Mapping to bwzfs2copy.3src**:
```bash
# Line 603-894: selectInstallationDisks()
# All selected disks are treated AS PEERS in the pool
# No hierarchy: disk1 is not "special" compared to disk2
```

**Recommendation**: Treat all archive arguments as **peer sources**:
```bash
# Instead of:
# 1st → root, 2nd → SPOKES/, 3rd+ → SPOKES/<name>/

# Do this:
# All → SPOKES/<archive-name>/ (peer level)

for archive in "${ARCHIVE_ARGS[@]}"; do
  slug=$(basename "$archive" | sed 's/\.[^.]*$//')
  target="$SPOKES_DIR/$slug"
  extract_archive "$archive" "$target"
done
```

### Lesson 5: SPOKE/ vs SPOKE// Notation (Hypothesis)

The user asked about "SPOKE/" and "SPOKE//" specification. Based on the analysis:

**Hypothesis**:
- `SPOKE/` = Single-level subdirectories (peer organization)
- `SPOKE//` = Nested hierarchy (current wrong implementation)

**Evidence**:
- Unix convention: Single `/` = one level, Double `//` = nested levels
- User's statement: "all elements at the same level" suggests SINGLE level = `SPOKE/`

**Recommendation**: Formalize this notation:
```markdown
# SPOKE/ Notation Specification

SPOKE/  → Flat organization (all archives as direct subdirectories)
SPOKE// → Nested organization (archives in hierarchy)

Example:
SPOKE/archive1/    ← Valid (single slash = one level)
SPOKE/archive2/    ← Valid (peers)

SPOKE//archive1/nested/  ← Invalid (double slash = nested)
```

---

## 🔬 Abstraction Levels Summary

### 5-Shape (Spatial Layers)
1. **Orchestration**: program() container
2. **Interaction**: task() user prompts
3. **State**: stepByStep() progress tracking
4. **Parameters**: Argument processing
5. **Execution**: 58 sequential functions

### 4-Flow (Temporal Stages)
1. **Initialization**: Script startup (instant)
2. **Ready**: Context gathering (human-paced)
3. **Set**: Resource preparation (minutes)
4. **Go**: Main execution (30+ minutes)

### 3-Code (Abstracted Implementation)
1. **Control Flow**: if/then/else, loops, functions
2. **Data Structures**: Arrays (POST[], ARCHIVE_ARGS[])
3. **External Calls**: apt, zpool, mount, chroot, etc.

**Note**: We abstracted away actual code (level 3) to focus on Shape (level 5) and Flow (level 4).

---

## ✅ Conclusions

### Primary Findings

1. **RSG Is Fractal**: The Ready→Set→Go pattern appears at multiple scales:
   - Script level (Ready=start → Set=config → Go=execute)
   - Function level (Ready=args → Set=validate → Go=operate)
   - User level (Ready=understand → Set=decide → Go=confirm)

2. **Transcendence Is Intentional**: Storing archives after extraction is NOT a bug - it's a **meta-pattern** for reproducibility that requires **pruning** to restore clean separation.

3. **Peer Organization Matters**: Command-line arguments representing **equal inputs** should be organized as **spatial peers**, not hierarchical levels.

4. **Temporal Anchors Are Critical**: Snapshots (bwzfs2copy.3src) and archives (sbmerge.sh) serve as **temporal anchors** that allow:
   - Rollback (go back in time)
   - Audit (see what happened)
   - Reproduce (do it again)

5. **Cleanup Is Restoration**: Pruning/unmounting/exporting are not "deletions" - they are **restoration of clean state** after meta-operations.

### Recommendations for sbmerge.sh

1. **Formalize the 5-phase model**:
   ```
   Ready → Set → Go → Meta (archive storage) → Prune (cleanup)
   ```

2. **Implement peer-level archive organization**:
   ```bash
   # All archives as SPOKES/<name>/ (flat peers)
   # No special treatment for 1st/2nd/3rd archives
   ```

3. **Document SPOKE/ notation**:
   ```
   SPOKE/  = single level (correct)
   SPOKE// = nested levels (current implementation - wrong)
   ```

4. **Add explicit prune phase**:
   ```bash
   ./sbmerge.sh --session mysession --prune-archives
   ```

5. **Preserve audit trail**:
   ```bash
   # Before pruning, create manifest:
   ls -la SPOKES/*.tar.gz > .extraction_manifest
   # Then prune:
   rm SPOKES/*.tar.gz
   # Now clean separation restored, but audit trail preserved
   ```

---

## 📊 Comparison Matrix

| Aspect | bwzfs2copy.3src | sbmerge.sh | RSG Principle |
|--------|-----------------|------------------|---------------|
| **Ready Phase** | selectSystemDisk, selectRaidType | Session selection | Gather context |
| **Set Phase** | wipeDisks, createPartitions | Extract archives | Prepare resources |
| **Go Phase** | createPools, installBase | Git merge | Execute work |
| **Meta Phase** | chrootTakeInitialSnapshots | Store archives in SPOKES/ | Create anchors |
| **Cleanup Phase** | unmountAllFilesystems, exportZfsPools | Prune archives | Restore separation |
| **Artifact Storage** | ZFS snapshots | tar.gz in SPOKES/ | Temporal anchors |
| **Transcendence** | Snapshots persist after unmount | Archives persist after extraction | **Intentional** |
| **Restoration** | Export pools (separate live from install) | Prune archives (separate meta from production) | **Required** |

---

**Report Version:** 1.0
**Date:** 2025-11-11
**Status:** ✅ Analysis Complete
**Next Steps:**
1. Review peer-level archive organization implementation
2. Formalize SPOKE/ vs SPOKE// notation
3. Implement explicit prune phase
4. Document Meta-Transcendence pattern

---

*"Ready→Set→Go is not just execution - it's a temporal pattern that can be intentionally transcended for meta-purposes (audit, reproducibility) and then restored through pruning. The 'violation' is the feature."*

— RSG Structure Analysis, 2025-11-11
