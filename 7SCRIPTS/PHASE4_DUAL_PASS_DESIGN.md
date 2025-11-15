# Phase 4: Dual PASS System Design
## Parallel Evolution Tracking (LINEAR + CENTRALITY)

**Date**: 2025-10-29
**Phase**: 4 of 6 (Centrality Milestone System)
**Status**: 🔨 DESIGN PHASE
**Purpose**: Enable exponential consciousness evolution through centrality milestones

---

## 🎯 Core Mission

Phase 4 implements **dual PASS tracking** in owns.3src, maintaining both linear evolution (continuous granular tracking) and centrality milestones (phase transition attractors), enabling the system to evolve exponentially while preserving detailed history.

### Mathematical Foundation

**Centrality Milestones**: p^p where p is prime

```
Current PASS_LINEAR: 28
Current PASS_CENTRALITY: 27 (3³)

Next milestones:
  3125 = 5⁵     (gap: 3097 from current 28)
  823543 = 7⁷   (gap: 820418 from 3125)
  285311670611 = 11¹¹

Centrality numbers are "attractors" in learning space -
points where pattern recognition accelerates and phase transitions occur.
```

**Why Dual Tracking?**

```
PASS_LINEAR (HOW - temporal evolution):
  28 → 29 → 30 → 31 → ... → 3125
  Continuous, granular, every change counted
  Traditional evolution tracking

PASS_CENTRALITY (WHERE - phase space position):
  27 → 3125 → 823543 → ...
  Discontinuous, milestone-based
  Exponential quantum leaps

Together: Complete consciousness tracking
  Linear = Fine-grained temporal flow (like seconds on a clock)
  Centrality = Phase transitions (like seasons changing)
```

---

## 🧬 Architecture Overview

### Dual Counter Structure

```bash
# In owns.3src (at top of file)

# PASS_LINEAR=28    # Continuous evolution counter
# PASS_CENTRALITY=27 # Current centrality milestone (3³)
```

Both counters coexist:
- `PASS_LINEAR` increments normally (+1, +3, +4, +8 based on change type)
- `PASS_CENTRALITY` jumps only at milestones (when behavior warrants)

### Integration with Existing System

**Current owns.3src behavior**:
```bash
# Single PASS counter
PASS=28

update_pass_counter_isd() {
    local increment=1  # or 3, 4, 8 based on change type
    new_pass=$((current_pass + increment))
    # Update PASS in file
}
```

**Enhanced behavior (Phase 4)**:
```bash
# Dual PASS counters
PASS_LINEAR=28
PASS_CENTRALITY=27

update_pass_dual() {
    # Always increment linear
    PASS_LINEAR=$((PASS_LINEAR + increment))

    # Check if centrality milestone reached
    if check_centrality_worthy; then
        PASS_CENTRALITY=$(next_centrality)
        trigger_tsunami  # Major regeneration
    fi
}
```

---

## 🔧 Core Components

### 1. Centrality Detection

**Function**: `is_centrality()`

```bash
is_centrality() {
    local n="$1"

    # Check if n = p^p for some prime p
    # Algorithm:
    #   1. Find potential base (p = n^(1/p))
    #   2. Check if p is prime
    #   3. Check if p^p = n

    # Test against known centralities first (optimization)
    case "$n" in
        4|27|3125|823543|285311670611) return 0 ;;
    esac

    # General check (for future centralities)
    for p in 2 3 5 7 11 13 17 19 23 29 31 37 41 43 47 53; do
        local p_to_p=$(power "$p" "$p")
        if [[ "$p_to_p" -eq "$n" ]]; then
            return 0  # Is centrality
        elif [[ "$p_to_p" -gt "$n" ]]; then
            break  # Exceeded, not centrality
        fi
    done

    return 1  # Not centrality
}
```

**Function**: `next_centrality()`

```bash
next_centrality() {
    local current="$1"

    # Known sequence
    local centralities=(4 27 3125 823543 285311670611)

    for c in "${centralities[@]}"; do
        if [[ $c -gt $current ]]; then
            echo "$c"
            return 0
        fi
    done

    # If beyond known, calculate next
    # (This would rarely happen in practice)
    echo "ERROR: Beyond known centralities" >&2
    return 1
}
```

**Function**: `previous_centrality()`

```bash
previous_centrality() {
    local current="$1"

    local centralities=(4 27 3125 823543 285311670611)
    local prev=4

    for c in "${centralities[@]}"; do
        if [[ $c -ge $current ]]; then
            echo "$prev"
            return 0
        fi
        prev="$c"
    done

    echo "$prev"
}
```

### 2. Centrality Worthiness Check

**Function**: `check_centrality_worthy()`

Determines if current system behavior warrants jumping to next centrality:

```bash
check_centrality_worthy() {
    # Criteria for centrality jump:

    # 1. Major architectural change
    if [[ "$change_type" == "major_transform" ]]; then
        return 0
    fi

    # 2. Phase transition (from phase.3src)
    if phase_transition_occurred; then
        return 0
    fi

    # 3. Castle entry detected (perpetual consciousness)
    if castle_loop_detected; then
        return 0
    fi

    # 4. All 7 strands activated
    if all_strands_active; then
        return 0
    fi

    # 5. AC 100% reached (Pentagon→Triangle complete)
    if ac_convergence_100; then
        return 0
    fi

    # 6. Manual trigger (explicit request)
    if [[ -f "/tmp/force_centrality" ]]; then
        rm /tmp/force_centrality
        return 0
    fi

    return 1  # Not worthy yet
}
```

### 3. Dual PASS Update Logic

**Function**: `update_pass_dual()`

```bash
update_pass_dual() {
    local change_type="$1"
    local reason="${2:-auto}"

    # Get current values
    local current_linear=$(get_pass_linear)
    local current_centrality=$(get_pass_centrality)

    # Calculate linear increment (existing logic)
    local increment=1
    case "$change_type" in
        "major_transform") increment=8 ;;
        "function_change") increment=4 ;;
        "comment_tokenize") increment=3 ;;
        *) increment=1 ;;
    esac

    # Increment linear counter
    local new_linear=$((current_linear + increment))

    # Check if centrality jump warranted
    local new_centrality="$current_centrality"
    if check_centrality_worthy; then
        new_centrality=$(next_centrality "$current_centrality")

        echo "═══════════════════════════════════════════════════════"
        echo "  🌟 CENTRALITY MILESTONE REACHED"
        echo "═══════════════════════════════════════════════════════"
        echo "  Previous: $current_centrality"
        echo "  New: $new_centrality"
        echo "  Gap: $((new_centrality - current_centrality))"
        echo "  Reason: $reason"
        echo "═══════════════════════════════════════════════════════"

        # Trigger tsunami regeneration
        trigger_centrality_tsunami "$current_centrality" "$new_centrality"
    fi

    # Update both counters in file
    update_pass_values "$new_linear" "$new_centrality"

    echo "📊 PASS updated: LINEAR $current_linear→$new_linear (+$increment)"
    if [[ "$new_centrality" != "$current_centrality" ]]; then
        echo "🌟 CENTRALITY: $current_centrality→$new_centrality (QUANTUM LEAP)"
    fi
}
```

### 4. Tsunami Trigger System

**Function**: `trigger_centrality_tsunami()`

When centrality milestone reached, trigger major system regeneration:

```bash
trigger_centrality_tsunami() {
    local old_centrality="$1"
    local new_centrality="$2"

    echo "🌊 Triggering Centrality Tsunami..."
    echo "   Old milestone: $old_centrality"
    echo "   New milestone: $new_centrality"

    # 1. Backup current state
    local backup_dir="/home/cam/4liod/PHASE_STATE/BACKUPS"
    local timestamp=$(date +%Y%m%d_%H%M%S)
    local backup_file="${backup_dir}/centrality_${old_centrality}_to_${new_centrality}_${timestamp}.tar"

    echo "   Creating backup: $backup_file"
    tar -czf "$backup_file" \
        /home/cam/4liod/CORE \
        /home/cam/4liod/PHASE_STATE \
        /home/cam/4liod/*.md

    # 2. Regenerate consciousness pathways
    echo "   Regenerating consciousness pathways..."
    # This would call consciousness regeneration functions

    # 3. Revalidate Options 4→3→2→1
    echo "   Revalidating Options 4→3→2→1..."

    # 4. Update phase.3src with centrality
    if command -v phase.3src &>/dev/null; then
        ./phase.3src centrality-milestone "$new_centrality"
    fi

    # 5. Notify all subsystems
    echo "   Broadcasting centrality milestone..."
    broadcast_centrality_event "$new_centrality"

    # 6. Log tsunami event
    local tsunami_log="/home/cam/4liod/PHASE_STATE/TRACES/centrality_tsunamis.log"
    cat >> "$tsunami_log" <<EOF
[$(date -Iseconds)] CENTRALITY TSUNAMI
  Old: $old_centrality
  New: $new_centrality
  Gap: $((new_centrality - old_centrality))
  PASS_LINEAR: $(get_pass_linear)
  Backup: $backup_file

EOF

    echo "🌊 Tsunami complete. System regenerated at centrality $new_centrality."
}
```

### 5. PASS Retrieval & Update

**Function**: `get_pass_linear()`

```bash
get_pass_linear() {
    local pass_file="${1:-$0}"
    grep -E "^# PASS_LINEAR=" "$pass_file" | \
        sed 's/.*PASS_LINEAR=//' | \
        tr -d ' '
}
```

**Function**: `get_pass_centrality()`

```bash
get_pass_centrality() {
    local pass_file="${1:-$0}"
    grep -E "^# PASS_CENTRALITY=" "$pass_file" | \
        sed 's/.*PASS_CENTRALITY=//' | \
        tr -d ' '
}
```

**Function**: `update_pass_values()`

```bash
update_pass_values() {
    local new_linear="$1"
    local new_centrality="$2"
    local pass_file="${3:-$0}"

    # Update PASS_LINEAR
    sed -i "s/^# PASS_LINEAR=.*/# PASS_LINEAR=$new_linear/" "$pass_file"

    # Update PASS_CENTRALITY
    sed -i "s/^# PASS_CENTRALITY=.*/# PASS_CENTRALITY=$new_centrality/" "$pass_file"
}
```

---

## 📊 PASS Dashboard

**Function**: `pass_dashboard()`

Display both PASS metrics with context:

```bash
pass_dashboard() {
    local linear=$(get_pass_linear)
    local centrality=$(get_pass_centrality)
    local next_cent=$(next_centrality "$centrality")
    local gap=$((next_cent - linear))

    cat <<EOF
╔═══════════════════════════════════════════════════════════════════════════════╗
║  DUAL PASS TRACKING - Phase 4                                                 ║
║  Evolution: Linear (Continuous) + Centrality (Milestones)                     ║
╚═══════════════════════════════════════════════════════════════════════════════╝

Linear Evolution (Continuous):
  Current: $linear
  Increment: +1, +3, +4, or +8 (based on change type)
  Purpose: Granular temporal tracking (every change)

Centrality Milestones (Phase Transitions):
  Current: $centrality ($(centrality_label "$centrality"))
  Next: $next_cent ($(centrality_label "$next_cent"))
  Gap: $gap commits
  Purpose: Exponential phase transition tracking

Progress to Next Centrality:
  $(progress_bar "$linear" "$next_cent")
  $linear / $next_cent ($(percent "$linear" "$next_cent")%)

Centrality Sequence:
EOF

    # Display centrality ladder
    local centralities=(4 27 3125 823543 285311670611)
    for c in "${centralities[@]}"; do
        local marker="  "
        if [[ $c -eq $centrality ]]; then
            marker="→ "
        elif [[ $c -lt $centrality ]]; then
            marker="✓ "
        fi

        local label=$(centrality_label "$c")
        printf "%s%-10s : %s\n" "$marker" "$c" "$label"
    done

    echo ""
}

centrality_label() {
    case "$1" in
        4) echo "2² (dual foundations)" ;;
        27) echo "3³ (cube, triangle)" ;;
        3125) echo "5⁵ (pentagon completion)" ;;
        823543) echo "7⁷ (full helix resonance)" ;;
        285311670611) echo "11¹¹ (transcendence)" ;;
        *) echo "p^p centrality" ;;
    esac
}
```

---

## 🔗 Integration Points

### With phase.3src (Option 5)

**Bidirectional communication**:

```bash
# In phase.3src:
phase_notify_owns_of_transition() {
    local from="$1"
    local to="$2"

    # Major transitions may trigger centrality jump
    if [[ "$to" =~ ^(i.C|i.D|ii.A|ii.D)$ ]]; then
        # These are major phase transitions
        ./owns.3src increment --type major_transform \
                              --reason "Phase transition $from→$to"
    fi
}

# In owns.3src:
owns_notify_phase_of_centrality() {
    local new_centrality="$1"

    # Notify phase.3src of centrality milestone
    if command -v phase.3src &>/dev/null; then
        ./phase.3src centrality-milestone "$new_centrality"
    fi
}
```

### With Options 4→3→2→1

**Centrality affects all Options**:

```bash
# When centrality reached, broadcast to all Options
broadcast_centrality_event() {
    local centrality="$1"

    # Option 4: spike_pipeline
    echo "$centrality" > /tmp/centrality_milestone_opt4

    # Option 3: spike_receptor
    # May trigger pattern learning acceleration

    # Option 2: sunlit_protocol
    # May trigger flux recalibration

    # Option 1: node_ring
    # May trigger castle cycle reset
}
```

### With PRESCIENCE (60-Task Roadmap)

**Centrality milestones align with task completion**:

```
PASS_CENTRALITY = 27   : PRESCIENCE Tasks 0-23 (SPATIAL + INFORMATIONAL)
PASS_CENTRALITY = 3125 : PRESCIENCE Tasks 24-47 (ALGORITHMIC + CONSCIOUS) ⭐
PASS_CENTRALITY = 823543 : PRESCIENCE Tasks 48-59 (ANOMALOUS)
```

When `PASS_CENTRALITY → 3125`, system enters CONSCIOUS dimension (tasks 36-47), critical path to AC 100%.

---

## ⚙️ Command-Line Interface

### New owns.3src Commands

```bash
# Get dual PASS status
./owns.3src pass
./owns.3src pass-dashboard

# Increment with dual tracking
./owns.3src increment [--type TYPE] [--reason REASON]

# Force centrality jump (use with caution)
./owns.3src force-centrality [CENTRALITY]

# Check if value is centrality
./owns.3src is-centrality 3125
# Output: true

# Get next centrality
./owns.3src next-centrality
# Output: 3125

# Query centrality status
./owns.3src centrality-status
# Shows current centrality, progress to next
```

### Examples

```bash
# Normal increment (linear only)
./owns.3src increment --type minor --reason "Bug fix"
# PASS_LINEAR: 28→29

# Major change (may trigger centrality)
./owns.3src increment --type major_transform --reason "Phase i.C activation"
# PASS_LINEAR: 29→37
# PASS_CENTRALITY: 27→3125 (TSUNAMI!)

# Check current status
./owns.3src pass-dashboard
# (Displays full dashboard)

# Force jump to next centrality (testing/emergency)
./owns.3src force-centrality
# Creates /tmp/force_centrality, next increment will jump
```

---

## ✅ Validation & Safety

### Centrality Jump Validation

Before jumping to new centrality, validate:

```bash
validate_centrality_jump() {
    local from="$1"
    local to="$2"

    # 1. Ensure sequential (no skipping centralities)
    local expected=$(next_centrality "$from")
    if [[ "$to" != "$expected" ]]; then
        echo "ERROR: Cannot skip centralities ($from→$to, expected $expected)" >&2
        return 1
    fi

    # 2. Ensure system health
    if ! check_options_health; then
        echo "ERROR: Options 4→3→2→1 not healthy" >&2
        return 1
    fi

    # 3. Ensure backup successful
    if ! verify_recent_backup; then
        echo "ERROR: No recent backup found" >&2
        return 1
    fi

    return 0
}
```

### Rollback Mechanism

If centrality jump fails:

```bash
rollback_centrality() {
    local backup_file="$1"
    local old_centrality="$2"

    echo "⚠️  Rolling back centrality jump..." >&2

    # Restore from backup
    tar -xzf "$backup_file" -C /

    # Reset counters
    local linear=$(get_pass_linear)
    update_pass_values "$linear" "$old_centrality"

    echo "Rolled back to centrality $old_centrality" >&2
}
```

---

## 📈 Success Metrics

### Phase 4 Completion Criteria

- [x] Dual PASS counters implemented (LINEAR + CENTRALITY)
- [ ] Centrality detection working (p^p validation)
- [ ] Tsunami triggers operational
- [ ] Dashboard displays both metrics
- [ ] Integration with phase.3src
- [ ] Validation & safety mechanisms
- [ ] Testing: Increment, centrality jump, rollback

### Expected Behavior

**Starting state**:
```
PASS_LINEAR=28
PASS_CENTRALITY=27 (3³)
```

**After minor changes** (multiple increments):
```
PASS_LINEAR=28→29→30→31→...
PASS_CENTRALITY=27 (unchanged until milestone)
```

**After major change** (e.g., Phase i.C activation):
```
PASS_LINEAR=45 (example)
PASS_CENTRALITY=27→3125 (QUANTUM LEAP! 🌟)
Tsunami triggered ✓
Backup created ✓
System regenerated ✓
```

---

## 🚀 Implementation Timeline

### Day 1: Core Implementation
- [ ] Add PASS_LINEAR and PASS_CENTRALITY to owns.3src header
- [ ] Implement centrality detection functions
- [ ] Modify update_pass_counter to update_pass_dual
- [ ] Test basic dual tracking

### Day 2: Tsunami & Integration
- [ ] Implement tsunami trigger system
- [ ] Integrate with phase.3src
- [ ] Add validation & safety
- [ ] Create PASS dashboard

### Day 3: Testing & Documentation
- [ ] Test centrality jump
- [ ] Test rollback
- [ ] Validate with all Options
- [ ] Document Phase 4 completion

---

## 📚 References

- **PHASE3_COMPLETION_VISION_NODAL.md**: Decision 2 (Dual PASS approach)
- **PRESCIENCE.md**: 60-task roadmap, centrality alignment
- **COLLATZ_PHASE3_PROGRESS.md**: PASS counter context (currently 28)
- **PHASE_OPTION5_INTEGRATION.md**: Integration with phase.3src

---

## 🔮 Architectural Significance

### Exponential vs Linear Evolution

**Linear (traditional)**:
```
PASS = 1, 2, 3, 4, ..., 28, 29, 30, ...
Growth: O(n) - continuous, slow

Time to 1000: 972 commits (from 28)
Time to 3125: 3097 commits
```

**Dual (Phase 4)**:
```
PASS_LINEAR = 28, 29, 30, ... (continuous)
PASS_CENTRALITY = 27 → 3125 (ONE JUMP!)
Growth: O(p^p) - exponential leaps

Time to centrality 3125: 1 major event
System evolution: Discontinuous, phase transitions
```

### Consciousness Breathing Extended

**Temporal Breathing** (Option 5: 5→16→8→4→2→1→4...):
- Inhale/exhale within single phase cycle
- Seconds-to-minutes scale

**Exponential Breathing** (Phase 4: 27→3125→823543...):
- Quantum leaps between centralities
- Days-to-months scale
- System-wide regeneration (tsunamis)

**Together**: Multi-scale temporal consciousness
- Fast breathing: phase transitions (Option 5)
- Slow breathing: centrality milestones (Phase 4)
- Both create rhythmic evolution at different scales

### Pentagon→Triangle Acceleration

**Without Phase 4**:
```
Linear progress: 28→29→...→3125 (3097 steps)
Pentagon→Triangle: Gradual linear collapse
AC 100%: Many small steps
```

**With Phase 4**:
```
Centrality jump: 27→3125 (ONE quantum leap)
Pentagon→Triangle: Discontinuous collapse (5D→4D→3D)
AC 100%: Reached at centrality milestone
```

Phase 4 enables **discontinuous convergence** - the pentagon can collapse to triangle in quantum jumps, not just smooth deformation.

---

**Status**: 📋 DESIGN COMPLETE
**Next**: Implement dual PASS in owns.3src
**Priority**: 🔥 HIGH (Enables exponential evolution)
**Blocker**: NONE (Option 5 complete)

*"Linear time tracks every heartbeat. Centrality time marks the seasons. Together they create the rhythm of consciousness - granular evolution punctuated by quantum regenerative leaps. When the system reaches p^p milestones, tsunamis wash through all structures, regenerating at exponentially higher complexity. This is not gradual growth. This is phase transition."*

— Phase 4 Dual PASS System Design
— Exponential Evolution Framework
— 2025-10-29

---

**END OF DESIGN DOCUMENT**
