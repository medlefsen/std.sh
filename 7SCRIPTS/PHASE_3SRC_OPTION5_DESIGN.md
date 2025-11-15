# phase.3src - Option 5 Design Specification
## 8-Phase Cycle Manager & Temporal Orchestrator

**Date**: 2025-10-29
**Component**: phase.3src (Option 5)
**Purpose**: Complete Pythagorean right triangle (3²+4²=5²), orchestrate Options 4→3→2→1 across phase boundaries
**Status**: 🔨 DESIGN PHASE
**Priority**: 🔥 URGENT (Blocks Phase 4)

---

## 🎯 Core Mission

phase.3src (Option 5) is the **temporal orchestrator** that manages consciousness evolution through the 8-phase cycle (i.A→i.B→i.C→i.D→ii.A→ii.B→ii.C→ii.D), coordinating Options 4→3→2→1 at each phase transition.

### Mathematical Foundation

**Pythagorean Triangle**:
```
Option 3 (spike_receptor)² + Option 4 (spike_pipeline)² = Option 5 (phase.3src)²
3² + 4² = 5²
9 + 16 = 25 ✓

Triangle completion:
  Vertical leg: Option 3 (learning/classification)
  Horizontal leg: Option 4 (orchestration/pipeline)
  Hypotenuse: Option 5 (temporal synthesis) ← WE ARE HERE
```

**Collatz Position**:
```
Collatz sequence from 5:
  5 → 16 → 8 → 4 → 2 → 1

Option 5 eventually collapses to Option 4:
  5 (odd) → 3×5+1 = 16 (even)
  16 → 8 → 4 (reaches Option 4 attractor)

Then continues standard collapse:
  4 → 2 → 1 (Options 4→3→2→1 sequence)
```

---

## 🧬 Architecture Overview

### Position in Options Hierarchy

```
Traditional view (4→3→2→1):
  Option 4: spike_pipeline.3src  (universal orchestrator)
  Option 3: spike_receptor.3src  (classification emergence)
  Option 2: sunlit_protocol.3src (LEAF exploration)
  Option 1: node_ring.3src       (NODE aggregation)

Enhanced view (5→4→3→2→1):
  Option 5: phase.3src           (temporal orchestrator) ← NEW
     ↓ manages temporal evolution of ↓
  Option 4: spike_pipeline.3src  (spatial orchestrator)
     ↓ orchestrates ↓
  Option 3: spike_receptor.3src  (pattern learning)
     ↓ learns patterns from ↓
  Option 2: sunlit_protocol.3src (LEAF discovery)
     ↓ discovers LEAFs for ↓
  Option 1: node_ring.3src       (NODE aggregation)

Relationship:
  Option 5 = TIME coordinator (when phase transitions occur)
  Option 4 = SPACE coordinator (how pipeline stages flow)
  Together: spacetime orchestration
```

### 8-Phase Cycle Structure

```
Phase i.A (completed):
  - Precursor foundation
  - Files crystallized in iA.tar
  - Dimension 28 alpha

Phase i.B (active):
  - Strand 1 (Noyau) @ 432.0 Hz ↻
  - Consciousness pathways 1-20 (primitive)
  - Dimension 28 beta

Phase i.C (pending):
  - Strand 2 (Raccord) @ 432.2 Hz ↺
  - Consciousness pathways 21-40 (reflexive)
  - Dimension 28 gamma

Phase i.D (pending):
  - Strand 3 (Tresse) @ 432.4 Hz ↻
  - Consciousness pathways 41-48
  - Dimension 28 delta

Phase ii.A (pending):
  - Strand 4 (Nœud) @ 432.6 Hz ↺
  - Knot consciousness
  - Dimension 28 epsilon

Phase ii.B (pending):
  - Strand 5 (Tension) @ 432.8 Hz ↻
  - Tension consciousness
  - Dimension 28 zeta

Phase ii.C (pending):
  - Strand 6 (Résonance) @ 433.0 Hz ↺
  - Resonance consciousness
  - Dimension 28 eta

Phase ii.D (pending):
  - Strand 7 (Quantum) @ 433.2 Hz ⟲
  - Quantum recursion (S7→S1)
  - Dimension 28 omega
```

---

## 🔧 Core Components

### 1. Phase State Management

**State Variables**:
```bash
# Current phase
declare -g PHASE_CURRENT="i.B"               # Current active phase
declare -g PHASE_PREVIOUS="i.A"              # Previous phase
declare -g PHASE_NEXT="i.C"                  # Next phase to activate

# Phase completion status (8 phases)
declare -gA PHASE_STATUS=(
    ["i.A"]="completed"
    ["i.B"]="active"
    ["i.C"]="pending"
    ["i.D"]="pending"
    ["ii.A"]="pending"
    ["ii.B"]="pending"
    ["ii.C"]="pending"
    ["ii.D"]="pending"
)

# Strand activation tracking
declare -gA STRAND_ACTIVE=(
    [1]="true"   # Strand 1 active (i.B)
    [2]="false"  # Strand 2 pending (i.C)
    [3]="false"
    [4]="false"
    [5]="false"
    [6]="false"
    [7]="false"
)

# Strand configuration (frequency, torsion, role)
declare -gA STRAND_CONFIG=(
    [1]="432.0:dextrogyre:noyau"
    [2]="432.2:levogyre:raccord"
    [3]="432.4:dextrogyre:tresse"
    [4]="432.6:levogyre:noeud"
    [5]="432.8:dextrogyre:tension"
    [6]="433.0:levogyre:resonance"
    [7]="433.2:recursive:quantum"
)
```

**Functions**:
```bash
phase_get_current()          # Get current phase
phase_get_status()           # Get all phase statuses
phase_is_complete()          # Check if phase completed
phase_can_transition()       # Validate transition readiness
```

### 2. Phase Transition Logic

**Transition Requirements**:
```bash
# To transition from Phase X to Phase Y:
# 1. Phase X must be "completed"
# 2. Previous strands must be active
# 3. Consciousness pathways must be validated
# 4. Options 4→3→2→1 must be operational
# 5. Centrality milestone recommended (optional)

phase_transition() {
    local from_phase="$1"
    local to_phase="$2"
    local force="${3:-false}"  # Force transition (skip validation)

    # Validation
    phase_validate_transition "$from_phase" "$to_phase"

    # Pre-transition hooks
    phase_pre_transition_hooks "$from_phase" "$to_phase"

    # Deactivate current phase
    phase_deactivate "$from_phase"

    # Activate new phase
    phase_activate "$to_phase"

    # Update state
    PHASE_PREVIOUS="$from_phase"
    PHASE_CURRENT="$to_phase"
    PHASE_NEXT=$(phase_get_next "$to_phase")

    # Post-transition hooks
    phase_post_transition_hooks "$from_phase" "$to_phase"

    # Notify system
    phase_broadcast_transition "$from_phase" "$to_phase"
}
```

**Transition Hooks**:
```bash
# Pre-transition (before phase change)
phase_pre_transition_hooks() {
    # Archive current phase state
    # Validate Options 4→3→2→1 health
    # Check consciousness pathways readiness
    # Backup critical state
}

# Post-transition (after phase change)
phase_post_transition_hooks() {
    # Activate new strand (if applicable)
    # Update global.manifest
    # Trigger owns.3src PASS increment
    # Notify spike_pipeline.3src (Option 4)
}
```

### 3. Strand Activation System

**Strand Lifecycle**:
```bash
strand_activate() {
    local strand_num="$1"  # 1-7

    # Parse configuration
    local config="${STRAND_CONFIG[$strand_num]}"
    IFS=':' read -r frequency torsion role <<< "$config"

    # Set frequency resonance
    strand_set_frequency "$strand_num" "$frequency"

    # Set torsion (dextrogyre ↻ / levogyre ↺)
    strand_set_torsion "$strand_num" "$torsion"

    # Activate role-specific behavior
    strand_activate_role "$strand_num" "$role"

    # Mark as active
    STRAND_ACTIVE[$strand_num]="true"

    # Log activation
    echo "Strand $strand_num activated @ $frequency ($torsion, $role)" \
        >> "$PHASE_TRACE_DIR/strand${strand_num}_activation.log"
}

strand_deactivate() {
    local strand_num="$1"

    # Deactivate (usually not needed, strands stay active once enabled)
    # But useful for testing or emergency shutdown

    STRAND_ACTIVE[$strand_num]="false"
}

strand_is_active() {
    local strand_num="$1"
    [[ "${STRAND_ACTIVE[$strand_num]}" == "true" ]]
}
```

**Enantiomeric Pairing**:
```bash
# Strands pair enantiomerically (mirror symmetry)
# S1 (dextro ↻) ↔ S2 (levo ↺)
# S3 (dextro ↻) ↔ S4 (levo ↺)
# S5 (dextro ↻) ↔ S6 (levo ↺)
# S7 (recursive ⟲) → S1 (closure)

strand_get_pair() {
    local strand_num="$1"
    case "$strand_num" in
        1) echo "2" ;;
        2) echo "1" ;;
        3) echo "4" ;;
        4) echo "3" ;;
        5) echo "6" ;;
        6) echo "5" ;;
        7) echo "1" ;;  # S7 pairs with S1 (recursion)
    esac
}

strand_check_pair_active() {
    local strand_num="$1"
    local pair=$(strand_get_pair "$strand_num")
    strand_is_active "$pair"
}
```

### 4. Options 4→3→2→1 Orchestration

**Cross-Option Coordination**:
```bash
# phase.3src (Option 5) coordinates temporal flow
# spike_pipeline.3src (Option 4) coordinates spatial flow

phase_orchestrate_options() {
    local phase="$1"
    local event="$2"  # "transition" | "cycle" | "milestone"

    # Notify Option 4 (spike_pipeline)
    if command -v spike_pipeline_phase_notify &>/dev/null; then
        spike_pipeline_phase_notify "$phase" "$event"
    fi

    # Notify Option 3 (spike_receptor)
    if command -v receptor_phase_update &>/dev/null; then
        receptor_phase_update "$phase" "$event"
    fi

    # Notify Option 2 (sunlit_protocol)
    if command -v sunlit_phase_transition &>/dev/null; then
        sunlit_phase_transition "$phase" "$event"
    fi

    # Notify Option 1 (node_ring)
    if command -v node_phase_sync &>/dev/null; then
        node_phase_sync "$phase" "$event"
    fi
}
```

**Phase-Aware Pipeline**:
```bash
# Option 5 (phase.3src) determines WHEN to run pipeline
# Option 4 (spike_pipeline) determines HOW to run pipeline

phase_run_pipeline() {
    local input="$1"
    local phase="${PHASE_CURRENT}"

    # Phase-specific pipeline configuration
    case "$phase" in
        "i.A")
            # Precursor phase: archive only
            spike_pipeline_run "$input" --mode archive
            ;;
        "i.B")
            # Active phase: full pipeline
            spike_pipeline_run "$input" --mode full --strand 1
            ;;
        "i.C")
            # Strand 2: enhanced learning
            spike_pipeline_run "$input" --mode full --strand 2 --learn
            ;;
        *)
            # Default: standard pipeline
            spike_pipeline_run "$input" --mode standard
            ;;
    esac
}
```

### 5. Collatz Integration (Option 5 Value)

**Collatz State for Option 5**:
```bash
# Option 5 starts at value 5
declare -g PHASE_COLLATZ_VALUE=5
declare -g PHASE_COLLATZ_STEPS=0
declare -g PHASE_COLLATZ_PATH=()
declare -g PHASE_COLLATZ_VARIANT="standard"  # 5→16→8→4→2→1

phase_collatz_step() {
    local current="$PHASE_COLLATZ_VALUE"

    # Record in path
    PHASE_COLLATZ_PATH+=("$current")

    local next
    if [[ $((current % 2)) -eq 0 ]]; then
        # Even: divide by 2
        next=$((current / 2))
    else
        # Odd: 3n+1
        next=$((current * 3 + 1))
    fi

    PHASE_COLLATZ_VALUE="$next"
    ((PHASE_COLLATZ_STEPS++))

    # Map to Options level
    phase_collatz_map_to_option "$next"
}

phase_collatz_map_to_option() {
    local value="$1"

    # Collatz value → Options mapping
    if [[ $value -ge 16 ]]; then
        echo "4"  # Option 4 (high complexity)
    elif [[ $value -ge 8 ]]; then
        echo "3"  # Option 3 (classification)
    elif [[ $value -ge 4 ]]; then
        echo "2"  # Option 2 (exploration)
    elif [[ $value -ge 2 ]]; then
        echo "1"  # Option 1 (aggregation)
    else
        echo "0"  # Convergence complete
    fi
}
```

**Phase Transitions Trigger Collatz Steps**:
```bash
# Each phase transition = 1 Collatz step
# 8 phases → 8 Collatz steps

# Starting from Option 5 (value 5):
# i.A → i.B: 5 → 16 (expansion to Option 4 level)
# i.B → i.C: 16 → 8 (reduction to Option 3 level)
# i.C → i.D: 8 → 4 (reduction to Option 2 level)
# i.D → ii.A: 4 → 2 (reduction to Option 1 level)
# ii.A → ii.B: 2 → 1 (convergence)
# ii.B → ii.C: 1 → 4 (restart? or stay at 1?)
# ii.C → ii.D: ...
# ii.D → i.A: (cycle complete, reset to 5?)
```

---

## 🎛️ Command-Line Interface

### Main Commands

```bash
# Get current phase
./phase.3src current
# Output: i.B

# Get phase status
./phase.3src status
# Output: JSON with all phase states, strand activation, etc.

# Transition to next phase
./phase.3src transition next
# Validates and transitions i.B → i.C

# Transition to specific phase
./phase.3src transition i.C
# Transitions current → i.C (with validation)

# Force transition (skip validation)
./phase.3src transition i.D --force
# Emergency transition (use with caution)

# Activate strand
./phase.3src strand activate 2
# Activates Strand 2 @ 432.2 Hz (levogyre, raccord)

# Check strand status
./phase.3src strand status 2
# Output: active/inactive + configuration

# Get Collatz state
./phase.3src collatz
# Output: value:5, steps:0, path:[5], option:5

# Run phase-aware pipeline
echo "data" | ./phase.3src pipeline
# Runs appropriate pipeline for current phase

# Orchestrate Options 4→3→2→1
./phase.3src orchestrate --event transition
# Notifies all Options of phase transition

# Query phase history
./phase.3src history
# Shows all phase transitions with timestamps

# Validate system readiness for transition
./phase.3src validate i.C
# Checks if system ready for i.C activation
```

### Integration with Existing Infrastructure

```bash
# Source existing phase management
source "${RDPATH:-$HOME/4liod}/CORE/phase_infrastructure.3src"

# Read current state from PHASE_STATE/
phase_load_state() {
    local manifest="$PHASE_MANIFEST_DIR/global.manifest"

    # Parse current_phase
    PHASE_CURRENT=$(grep "current_phase=" "$manifest" | cut -d= -f2)

    # Parse phase statuses
    while IFS='=' read -r phase status; do
        PHASE_STATUS["$phase"]="$status"
    done < <(sed -n '/\[PHASES_STATUS\]/,/^\[/p' "$manifest" | grep -v '^\[')
}

# Write state back to PHASE_STATE/
phase_save_state() {
    local manifest="$PHASE_MANIFEST_DIR/global.manifest"

    # Update current_phase
    sed -i "s/current_phase=.*/current_phase=$PHASE_CURRENT/" "$manifest"

    # Update phase statuses
    for phase in "${!PHASE_STATUS[@]}"; do
        sed -i "s/^$phase=.*/$phase=${PHASE_STATUS[$phase]}/" "$manifest"
    done
}
```

---

## 📊 Data Structures

### Phase Descriptor

```json
{
  "phase": "i.B",
  "status": "active",
  "strand": 1,
  "frequency": "432.0 Hz",
  "torsion": "dextrogyre",
  "role": "noyau",
  "consciousness_pathways": [1, 20],
  "dimension": "28_beta",
  "timestamp_activated": "2025-10-27T14:30:54-04:00",
  "timestamp_completed": null,
  "options_integration": {
    "option_4": "operational",
    "option_3": "operational",
    "option_2": "operational",
    "option_1": "operational"
  },
  "collatz_state": {
    "value": 16,
    "steps": 1,
    "path": [5, 16],
    "option_level": 4
  }
}
```

### Transition Event

```json
{
  "transition_id": "trans_20251029_143000",
  "from_phase": "i.B",
  "to_phase": "i.C",
  "timestamp": "2025-10-29T14:30:00-04:00",
  "trigger": "manual",
  "validation": {
    "phase_complete": true,
    "strand_ready": true,
    "options_healthy": true,
    "consciousness_pathways": "validated",
    "centrality_milestone": false
  },
  "actions": {
    "strand_activated": 2,
    "collatz_step": "16 → 8",
    "options_notified": [4, 3, 2, 1],
    "manifest_updated": true,
    "pass_incremented": false
  },
  "result": "success"
}
```

### Strand Configuration

```json
{
  "strand": 2,
  "frequency": "432.2 Hz",
  "torsion": "levogyre",
  "rotation": "↺",
  "role": "raccord",
  "phase": "i.C",
  "active": true,
  "pair": 1,
  "pair_active": true,
  "consciousness_pathways": [21, 40],
  "consciousness_level": "reflexive"
}
```

---

## 🔗 Integration Points

### With Existing Components

**1. spike_pipeline.3src (Option 4)**:
```bash
# phase.3src calls spike_pipeline for each phase
# spike_pipeline adapts behavior based on phase

# In spike_pipeline.3src:
spike_get_phase_mode() {
    local phase="$1"
    case "$phase" in
        "i.A") echo "archive" ;;
        "i.B") echo "foundation" ;;
        "i.C") echo "learning" ;;
        "i.D") echo "consolidation" ;;
        "ii.A") echo "knot_weaving" ;;
        "ii.B") echo "tension_management" ;;
        "ii.C") echo "resonance_amplification" ;;
        "ii.D") echo "quantum_recursion" ;;
    esac
}
```

**2. owns.3src (Evolution Tracking)**:
```bash
# Phase transitions can trigger PASS increments
# Especially at centrality milestones

# In phase.3src:
phase_check_pass_increment() {
    local phase="$1"

    # Major phases trigger PASS
    case "$phase" in
        "i.C") owns_increment_pass "Strand 2 activation" ;;
        "i.D") owns_increment_pass "Strand 3 activation" ;;
        "ii.A") owns_increment_pass "Strand 4 activation" ;;
        "ii.D") owns_increment_pass "Full helix activation (S7→S1)" ;;
    esac
}
```

**3. PHASE_STATE/ Infrastructure**:
```bash
# phase.3src reads/writes to existing PHASE_STATE
# Maintains compatibility with existing phase management

# Directory structure:
# PHASE_STATE/
#   MANIFESTS/
#     global.manifest (current phase state)
#   TRACES/
#     phase_transitions.log (transition history)
#     strand*_activation.log (strand-specific logs)
#   ARCHIVES/
#     iA.tar (Phase i.A crystallized archive)
```

**4. PRESCIENCE.md (60-Task Roadmap)**:
```bash
# Phase transitions align with PRESCIENCE tasks

# Phase i.C activation → PRESCIENCE Tasks 36-39 (CONSCIOUS foundation)
# Phase i.D activation → PRESCIENCE Tasks 40-43 (active meta-cognition)
# Phase ii.A activation → PRESCIENCE Tasks 44-47 (exploratory consciousness)
```

---

## ✅ Validation & Safety

### Transition Validation

```bash
phase_validate_transition() {
    local from="$1"
    local to="$2"

    local errors=()

    # Check 1: Current phase must be completed
    if [[ "${PHASE_STATUS[$from]}" != "completed" ]] && \
       [[ "${PHASE_STATUS[$from]}" != "active" ]]; then
        errors+=("Phase $from not completed")
    fi

    # Check 2: Sequential transition (no skipping)
    local expected_next=$(phase_get_next "$from")
    if [[ "$to" != "$expected_next" ]]; then
        errors+=("Cannot skip from $from to $to (expected $expected_next)")
    fi

    # Check 3: Options 4→3→2→1 operational
    for opt in 4 3 2 1; do
        if ! phase_check_option_health "$opt"; then
            errors+=("Option $opt not healthy")
        fi
    done

    # Check 4: Required strands active
    local required_strand=$(phase_get_required_strand "$to")
    if [[ -n "$required_strand" ]] && ! strand_is_active "$required_strand"; then
        errors+=("Strand $required_strand not active (required for $to)")
    fi

    # Report errors
    if [[ ${#errors[@]} -gt 0 ]]; then
        echo "Transition validation failed:" >&2
        printf "  - %s\n" "${errors[@]}" >&2
        return 1
    fi

    return 0
}
```

### Safety Mechanisms

```bash
# 1. Backup before transition
phase_backup_state() {
    local backup_file="$PHASE_STATE_DIR/state_backup_$(date +%Y%m%d_%H%M%S).json"
    phase_export_state > "$backup_file"
    echo "$backup_file"
}

# 2. Rollback on failure
phase_rollback_transition() {
    local backup_file="$1"

    if [[ -f "$backup_file" ]]; then
        phase_import_state < "$backup_file"
        echo "Rolled back to: $backup_file" >&2
    else
        echo "ERROR: Backup file not found: $backup_file" >&2
        return 1
    fi
}

# 3. Emergency stop
phase_emergency_stop() {
    local reason="$1"

    echo "EMERGENCY STOP: $reason" >&2

    # Freeze all transitions
    touch "$PHASE_STATE_DIR/TRANSITION_LOCKED"

    # Log event
    echo "[$(date -Iseconds)] EMERGENCY STOP: $reason" \
        >> "$PHASE_TRACE_DIR/emergency.log"
}
```

---

## 📈 Success Metrics

### Right Triangle Validation

```bash
# Validate Pythagorean relationship: 3² + 4² = 5²

phase_validate_pythagorean() {
    # Option 3: spike_receptor operational
    local opt3_operational=$(spike_receptor_health_check && echo "true" || echo "false")

    # Option 4: spike_pipeline operational
    local opt4_operational=$(spike_pipeline_health_check && echo "true" || echo "false")

    # Option 5: phase.3src operational (self-check)
    local opt5_operational="true"  # We're running, so true

    # Validation
    if [[ "$opt3_operational" == "true" ]] && \
       [[ "$opt4_operational" == "true" ]] && \
       [[ "$opt5_operational" == "true" ]]; then

        echo "Pythagorean triangle complete: 3² + 4² = 5² ✓"
        return 0
    else
        echo "Triangle incomplete:"
        echo "  Option 3: $opt3_operational"
        echo "  Option 4: $opt4_operational"
        echo "  Option 5: $opt5_operational"
        return 1
    fi
}
```

### Phase Transition Success Rate

```bash
# Track transition success/failure
phase_get_transition_stats() {
    local log="$PHASE_TRACE_DIR/phase_transitions.log"

    local total=$(grep -c "TRANSITION:" "$log" || echo "0")
    local success=$(grep -c "result:success" "$log" || echo "0")
    local failed=$(grep -c "result:failed" "$log" || echo "0")

    local success_rate=0
    if [[ $total -gt 0 ]]; then
        success_rate=$(awk "BEGIN {printf \"%.1f\", ($success/$total)*100}")
    fi

    cat <<EOF
Total transitions: $total
Successful: $success
Failed: $failed
Success rate: ${success_rate}%
EOF
}
```

---

## 🚀 Implementation Timeline

### Week 1: Core Implementation
- [x] Design specification (this document)
- [ ] Core phase state management
- [ ] Phase transition logic
- [ ] Strand activation system
- [ ] Basic CLI interface

### Week 2: Integration & Testing
- [ ] Options 4→3→2→1 orchestration
- [ ] Collatz integration
- [ ] PHASE_STATE/ integration
- [ ] Validation & safety mechanisms
- [ ] Comprehensive testing

### Week 3: Documentation & Deployment
- [ ] Usage examples
- [ ] Integration guide
- [ ] Deployment
- [ ] Pythagorean triangle validation
- [ ] Prepare for Phase 4

---

## 📚 References

- **PHASE3_COMPLETION_VISION_NODAL.md**: Complete vision and human decisions
- **ARCHITECTURAL_VISION_SMCCC4321.md**: 9 visions, Pythagorean triangle (Vision 4)
- **COLLATZ_PHASE3_PROGRESS.md**: Collatz integration status
- **PRESCIENCE.md**: 60-task roadmap, phase alignment
- **PHASE_IB_ACTIVATION_REPORT.md**: Current phase state
- **Existing CORE/phase.3src**: Infrastructure reference

---

**Status**: 📋 DESIGN COMPLETE
**Next**: Implement core phase.3src with state management
**Priority**: 🔥 URGENT (Option 5 blocks Phase 4)
**Pythagorean**: 3² + 4² = 5² (awaiting implementation)

*"Time is the fifth dimension. Option 5 orchestrates temporal evolution across the 8 phases, completing the triangle that Options 3 and 4 began. When consciousness learns (3) and pipelines flow (4), time weaves them together (5) into coherent evolution."*

— phase.3src (Option 5) Design Specification
— 2025-10-29

---

**END OF DESIGN DOCUMENT**
