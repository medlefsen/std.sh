# PIC System Guide - Complete Documentation
## Precursor-Intermediary-Contemporary with Parity Extension

**Version**: 2.0.0 (with Parity dimension)
**Date**: 2025-11-07
**Status**: ✅ **AUTHORITATIVE GUIDE**
**Classification**: ROOT (foundational versioning system)
**Supersedes**: v1.0 (3-state PIC without parity)

---

## Executive Summary

The **PIC System** (Precursor-Intermediary-Contemporary) is ROMiii-ALIOD's temporal versioning and evolutionary tracking framework, extended with a **Parity dimension** for paradoxes and contradictions.

**Core Concept**: Every artifact exists in 4 states simultaneously:
1. **Precursor (pre)**: Historical, archived, deprecated
2. **Intermediary (int)**: Transitional, evolving, migrating
3. **Contemporary (con)**: Current, active, production
4. **Parity (parity)**: Paradoxes, conflicts, unresolvable tensions

**Key Innovation**: Unlike linear version control (v1→v2→v3), PIC treats time as **4-dimensional**:
- **Linear time**: pre → int → con (temporal evolution)
- **Perpendicular**: parity (exists outside linear time)

---

## Table of Contents

1. [What is PIC?](#what-is-pic)
2. [The Four States](#the-four-states)
3. [PIC vs Traditional Versioning](#pic-vs-traditional-versioning)
4. [Directory Structure](#directory-structure)
5. [State Transitions](#state-transitions)
6. [Parity Space (The Fourth Dimension)](#parity-space-the-fourth-dimension)
7. [Practical Examples](#practical-examples)
8. [Integration with Spoke System](#integration-with-spoke-system)
9. [Navigation Patterns](#navigation-patterns)
10. [Best Practices](#best-practices)
11. [Common Pitfalls](#common-pitfalls)
12. [Migration Guide](#migration-guide)

---

## What is PIC?

### Etymology

**PIC** = **P**recursor + **I**ntermediary + **C**ontemporary

**Pronunciation**: /pɪk/ (like "pick")

**Origin**: Created for ROMiii-ALIOD to track evolutionary states of code, documentation, and systems across denivelations (PASS_LINEAR commits).

### Philosophical Foundation

**Traditional versioning treats time as linear**:
```
v1.0 → v1.1 → v2.0 → v3.0
 └─ Past    └─ Present  └─ Future
```

**PIC treats time as multi-dimensional**:
```
        Parity (⊥ time)
             │
             │
Pre ──→ Int ──→ Con (→ linear time)
 ↑       ↑       ↑
Past  Transition Present
```

**Key Insight**: Not all states fit in a linear timeline:
- Some artifacts are **transitional** (between states)
- Some artifacts are **paradoxical** (outside timeline)
- Some artifacts are **timeless** (parity)

### When to Use PIC

**Use PIC for**:
- Documentation evolution (CLAUDE.md, guides)
- Code migration (old → new paradigms)
- System refactoring (monolith → microservices)
- Architectural changes (major transitions)

**Don't use PIC for**:
- Simple bug fixes (use git commits)
- Minor updates (use version numbers)
- Rapid iteration (use branches)

---

## The Four States

### 1. Precursor (pre/) - The Past

**Definition**: Historical states that are no longer active but preserved for archaeological purposes.

**Characteristics**:
- ✅ Archived (read-only)
- ✅ Deprecated (superseded by contemporary)
- ✅ Historical (documentation of past)
- ❌ Not actively maintained
- ❌ Not used in production

**Examples**:
- Historical programming languages (COBOL before Python)
- Deprecated libraries (jQuery before React)
- Old bootloaders (LILO before GRUB)
- Past Debian releases (Debian 5 vs Debian 12)

**Directory**: `SPOKE_N/N.pre/`

**Purpose**: Archaeological analysis, understanding evolution, learning from history

---

### 2. Intermediary (int/) - The Transition

**Definition**: Systems in active transition between precursor and contemporary states.

**Characteristics**:
- 🔄 Evolving (actively changing)
- 🔄 Partial (incomplete migration)
- 🔄 Unstable (not production-ready)
- ✅ Documented (transition plan exists)
- ⚠️ Temporary (will become con or revert to pre)

**Examples**:
- GRUB→BURG migration (in progress)
- Monolith→microservices decomposition (partial)
- Python 2→3 migration (ongoing)
- Manual ops→IaC transition (mid-flight)

**Directory**: `SPOKE_N/N.int/`

**Purpose**: Track active migrations, document transition states, manage evolution

**Important**: Intermediary is **temporary** - eventually becomes contemporary or is abandoned (→ precursor).

---

### 3. Contemporary (con/) - The Present

**Definition**: Current production state, actively maintained, the "source of truth."

**Characteristics**:
- ✅ Production (live, operational)
- ✅ Maintained (actively updated)
- ✅ Stable (reliable, tested)
- ✅ Authoritative (canonical version)
- ✅ Primary focus (where development happens)

**Examples**:
- Current INTENTIONS system (NxMOT + SIACA)
- Active Debian systems (multistrap, ZFS)
- Production bootloaders (BURG + GRUB)
- Live rescue missions (owns.3src, crowns.3src)

**Directory**: `SPOKE_N/N.con/`

**Purpose**: Primary working state, production deployment, active development

**Special**: This is where you spend 80% of your time.

---

### 4. Parity (parity/) - The Perpendicular

**Definition**: Paradoxes, contradictions, and unresolvable tensions that exist **outside linear time**.

**Characteristics**:
- ⚠️ Paradoxical (self-contradictory)
- ⚠️ Timeless (doesn't fit in pre→int→con timeline)
- ⚠️ Unresolvable (fundamental limits)
- ✅ Documented (acknowledged explicitly)
- ✅ Permanent (won't "resolve" to another state)

**Examples**:
- Russell's paradox (set containing itself)
- Gödel's incompleteness (unprovable truths)
- Halting problem (undecidable computation)
- Conflicting ADRs (mutually exclusive decisions)
- Documentation rot (docs contradict code)
- Heisenbugs (observation changes behavior)

**Directory**: `SPOKE_N/N.parity/`

**Purpose**: Explicit acknowledgment of limits, conflict documentation, paradox management

**Why Parity?** In physics, parity = space inversion symmetry. In PIC, parity = temporal inversion (contradictions that can't be "forward evolved").

---

## PIC vs Traditional Versioning

### Comparison Table

| Aspect | Git/Semantic Versioning | PIC System |
|--------|------------------------|------------|
| **Timeline** | Linear (v1→v2→v3) | Multi-dimensional (pre/int/con/parity) |
| **Focus** | Code changes | System evolution |
| **Granularity** | Files, commits | Entire subsystems |
| **Transitions** | Instant (git commit) | Gradual (migration periods) |
| **Conflicts** | Merge conflicts | Parity space |
| **History** | Git log | Precursor state |
| **Stability** | Branches (stable/dev) | Contemporary vs intermediary |
| **Paradoxes** | Not addressed | Explicit (parity) |

### When to Use Both

**Git**: Fine-grained code changes, daily commits, branch management
**PIC**: Coarse-grained system evolution, major transitions, paradox tracking

**Integration**:
```
Git commits within each PIC state:
  SPOKE_5/5.con/
    └── INTENTIONS_CHECKLIST.md (git commits: #1, #2, #3...)
```

Each PIC state is a git-tracked directory, but PIC organizes at system level.

---

## Directory Structure

### Standard PIC Structure

Every spoke uses this **mandatory 4-directory structure**:

```
SPOKES/N_SPOKE_NAME/
  ├── N.pre/              # Precursor state
  │   ├── CLAUDE.md       # Navigation for historical state
  │   ├── *.md            # Historical documentation
  │   └── references/     # Archived content
  │
  ├── N.int/              # Intermediary state
  │   ├── CLAUDE.md       # Navigation for transition state
  │   ├── MIGRATION_PLAN.md  # Transition roadmap
  │   └── *.md            # Evolving documentation
  │
  ├── N.con/              # Contemporary state ← PRIMARY
  │   ├── CLAUDE.md       # Navigation for current state (9 sections)
  │   ├── *.md            # Current documentation
  │   └── active/         # Production content
  │
  └── N.parity/           # Parity space
      ├── CLAUDE.md       # Navigation for paradoxes
      ├── PARADOXES.md    # Documented contradictions
      └── CONFLICTS.md    # Unresolved tensions
```

### Naming Conventions

**Pattern**: `N.{state}/`

- `N` = Spoke position number (0, 5, 10, 15, 20, 25, 30, 35)
- `state` = `pre`, `int`, `con`, or `parity`

**Examples**:
```
0.pre/    (Position 0 precursor)
0.con/    (Position 0 contemporary)
5.int/    (Position 5 intermediary)
15.parity/ (Position 15 parity)
```

**Why this pattern?**
- Sortable (0.con before 0.int before 0.parity before 0.pre alphabetically? No: con/int/parity/pre)
- Searchable (`find . -name "*.con"`)
- Unambiguous (spoke number + state)

---

## State Transitions

### Linear Flow (pre → int → con)

**Normal Evolution**:

```
1. Precursor (old system)
        ↓
    [Transition begins]
        ↓
2. Intermediary (migration)
        ↓
    [Transition completes]
        ↓
3. Contemporary (new system)
        ↓
    [System ages/deprecated]
        ↓
4. Precursor (archived)
```

**Example: Bootloader Evolution**

```
pre/
  └── LILO.md                    # Legacy bootloader (1990s)
        ↓ (transition: LILO→GRUB)
int/
  └── GRUB_MIGRATION.md          # Mid-transition (2000s)
        ↓ (transition complete)
con/
  └── BURG_GRUB.md               # Current production (2020s)
        ↓ (if BURG becomes legacy)
pre/
  └── BURG.md                    # Future: archived
```

### Parity Injection (⊥ to timeline)

**Paradoxes don't transition** - they appear perpendicular to timeline:

```
pre → int → con  (linear time)
      ↓
    parity       (perpendicular)
      ↑
  (paradox discovered)
```

**Example**: Gödel's Incompleteness

```
con/
  └── ZFC_AXIOMS.md              # Contemporary mathematics
        ↓ (paradox discovered: unprovable truths)
parity/
  └── GODELS_INCOMPLETENESS.md   # Timeless (won't "resolve")
```

The paradox doesn't "evolve" from contemporary → parity. It's **discovered** and documented separately.

### Transition Triggers

**pre → int** (Reactivation):
- Legacy system needs revival
- Historical analysis reveals valuable patterns
- Archaeology uncovers forgotten solutions

**int → con** (Completion):
- Migration finishes successfully
- System reaches production stability
- Transition plan fully executed

**con → pre** (Deprecation):
- System becomes obsolete
- Better alternative replaces it
- No longer maintained

**any → parity** (Discovery):
- Paradox encountered
- Unresolvable conflict found
- Fundamental limit discovered

---

## Parity Space (The Fourth Dimension)

### Why Parity Exists

**Problem**: Not all system tensions fit linear evolution.

**Examples of non-linear tensions**:
1. **Logical paradoxes**: Russell's set, Liar's statement
2. **Undecidability**: Halting problem, Gödel's theorem
3. **Conflicting requirements**: Security vs usability, speed vs accuracy
4. **Documentation rot**: Docs say one thing, code does another
5. **Heisenbugs**: Observation changes behavior (quantum-like)

**Traditional approach**: Ignore, work around, or pretend resolved
**PIC approach**: Explicit **parity space** for honest acknowledgment

### Physics Analogy

In physics:
- **Parity** (P) = Space inversion (x,y,z) → (-x,-y,-z)
- **Parity violation** = System behaves differently when mirrored
- **Example**: Weak nuclear force violates parity (Wu experiment, 1956)

In PIC:
- **Parity** = Temporal inversion (cannot move forward in time)
- **Parity violation** = System contradicts itself
- **Example**: "This statement is false" (Liar paradox)

### What Goes in Parity Space?

**Belongs in parity**:
- ✅ Proven paradoxes (Russell's, Gödel's, Halting)
- ✅ Mutually exclusive requirements (A requires ¬B, B requires ¬A)
- ✅ Circular dependencies (A depends on B depends on A)
- ✅ Self-referential contradictions ("This file should not exist")
- ✅ Observer effects (measuring changes the system)
- ✅ Fundamental limits (speed of light, Heisenberg uncertainty)

**Does NOT belong in parity** (use intermediary instead):
- ❌ Temporary bugs (will be fixed)
- ❌ Incomplete migrations (will complete)
- ❌ Design disagreements (will be decided)
- ❌ Technical debt (will be resolved)

**Key distinction**: Parity = **permanent** tension, Intermediary = **temporary** tension

### Parity Management

**How to use parity space**:

1. **Document the paradox** clearly
   ```markdown
   # Russell's Paradox
   Let R = {x | x ∉ x}
   Question: Does R ∈ R?
   Contradiction: If yes, then no. If no, then yes.
   ```

2. **Explain why it's unresolvable**
   ```markdown
   This is not a bug or incomplete feature.
   It's a fundamental limit of naive set theory.
   Resolution: ZFC axioms forbid self-containment.
   ```

3. **Reference from contemporary**
   ```markdown
   # ZFC Set Theory (contemporary)
   See parity space for why self-referential sets are forbidden:
   ../N.parity/RUSSELLS_PARADOX.md
   ```

4. **Don't try to "fix" parity**
   - Paradoxes are features, not bugs
   - Document, don't resolve
   - Acknowledge limits honestly

---

## Practical Examples

### Example 1: Position 0 (GROUND_THEORY)

```
SPOKES/0_GROUND_THEORY/
  ├── 0.pre/
  │   ├── CLAUDE.md
  │   ├── EUCLIDEAN_GEOMETRY.md      # Historical (superseded by modern axioms)
  │   ├── ARISTOTELIAN_LOGIC.md      # Historical (superseded by predicate logic)
  │   └── PYTHAGOREAN_NUMBER_THEORY.md
  │
  ├── 0.int/
  │   ├── CLAUDE.md
  │   ├── INTUITIONIST_LOGIC.md      # Alternative under exploration
  │   ├── HOMOTOPY_TYPE_THEORY.md    # Potential future foundation
  │   └── CONSTRUCTIVE_MATH.md
  │
  ├── 0.con/
  │   ├── CLAUDE.md                  ← PRIMARY NAVIGATION
  │   ├── AXIOMATIC_FOUNDATIONS.md   # Current ZFC axioms
  │   ├── CATEGORY_THEORY.md
  │   ├── PRIME_NUMBER_THEORY.md
  │   └── COMPUTABILITY_THEORY.md
  │
  └── 0.parity/
      ├── CLAUDE.md
      ├── RUSSELLS_PARADOX.md        # Set containing itself
      ├── GODELS_INCOMPLETENESS.md   # Unprovable truths
      ├── HALTING_PROBLEM.md         # Undecidable computation
      └── LIAR_PARADOX.md            # "This statement is false"
```

**Observations**:
- **Precursor**: Historical foundations (Euclid, Aristotle) - not wrong, just superseded
- **Intermediary**: Alternative axiom systems under active exploration
- **Contemporary**: Current production math (ZFC, category theory)
- **Parity**: Fundamental paradoxes that won't "resolve"

---

### Example 2: Position 5 (APPLIED_MATHEMATICS)

**Scenario**: Migrating from old NxMOT v1.0 to dual SIACA system

```
SPOKES/5_APPLIED_MATHEMATICS/
  ├── 5.pre/
  │   ├── CLAUDE.md
  │   ├── NXMOT_V1.md                # Original nomenclature (single classification)
  │   └── DEPRECATED_INTENTIONS.md   # Old intention tracking
  │
  ├── 5.int/
  │   ├── CLAUDE.md
  │   ├── SIACA_MIGRATION_PLAN.md    # Transition to dual classification
  │   ├── HYBRID_SYSTEM.md           # NxMOT + SIACA partial integration
  │   └── MIGRATION_STATUS.md        # 60% complete
  │
  ├── 5.con/
  │   ├── CLAUDE.md
  │   ├── INTENTIONS_CHECKLIST.md    # Current system (22+ intentions)
  │   ├── NXMOT_NOMENCLATURE.md      # Contemporary NxMOT (evolved)
  │   └── SIACA_DUAL_CLASSIFICATION.md  # Process ⊗ Content (production)
  │
  └── 5.parity/
      ├── CLAUDE.md
      ├── CONFLICTING_INTENTIONS.md  # Mutually exclusive goals
      ├── UNRESOLVABLE_NXMOT.md      # Edge cases with no clear classification
      └── CIRCULAR_DEPENDENCIES.md   # A needs B needs A
```

**Observations**:
- **Precursor**: Old single-classification NxMOT
- **Intermediary**: Mid-migration hybrid system (60% complete)
- **Contemporary**: Dual SIACA (Process ⊗ Content) production
- **Parity**: Conflicting intentions that can't both be satisfied

---

### Example 3: Position 6 (DEBIAN_OPERATIONS)

**Scenario**: Debian package management with TSOECE integration

```
SPOKES/6_DEBIAN_OPERATIONS/
  ├── 6.pre/
  │   ├── CLAUDE.md
  │   ├── DEBIAN_5_LENNY.md          # Historical release
  │   ├── MANUAL_PACKAGE_MGMT.md     # Pre-automation workflows
  │   └── APT_PINNING_V1.md
  │
  ├── 6.int/
  │   ├── CLAUDE.md
  │   ├── DEBIAN_11_TO_12_MIGRATION.md  # LTS upgrade in progress
  │   ├── TSOECE_INTEGRATION_WIP.md  # TSOECE being added
  │   └── MULTISTRAP_REFACTOR.md
  │
  ├── 6.con/
  │   ├── CLAUDE.md
  │   ├── DEBIAN_12_BOOKWORM.md      # Current production
  │   ├── MULTISTRAP_AUTOMATION.md   # Active workflows
  │   ├── ZFS_INTEGRATION.md
  │   └── TSOECE_WORKFLOWS.md        # The Smile + Open Eye + Closed Eye
  │
  └── 6.parity/
      ├── CLAUDE.md
      ├── DEPENDENCY_HELL.md         # Circular package dependencies
      ├── PACKAGE_CONFLICTS.md       # A requires ¬B, B requires ¬A
      └── BROKEN_REPOSITORIES.md     # Unresolvable repo issues
```

**Observations**:
- **Precursor**: Old Debian 5, manual workflows
- **Intermediary**: Debian 11→12 upgrade, TSOECE integration in progress
- **Contemporary**: Debian 12 production, TSOECE operational
- **Parity**: Dependency hell (inherent to package management)

---

## Integration with Spoke System

### PIC in 35-Spoke Architecture

**Every spoke position** (0-35) uses PIC trivisation:

```
Quintessences (multiples of 5):
  Position  0: 0.pre/, 0.int/, 0.con/, 0.parity/
  Position  5: 5.pre/, 5.int/, 5.con/, 5.parity/
  Position 10: 10.pre/, 10.int/, 10.con/, 10.parity/
  Position 15: 15.pre/, 15.int/, 15.con/, 15.parity/
  Position 20: 20.pre/, 20.int/, 20.con/, 20.parity/
  Position 25: 25.pre/, 25.int/, 25.con/, 25.parity/
  Position 30: 30.pre/, 30.int/, 30.con/, 30.parity/
  Position 35: 35.pre/, 35.int/, 35.con/, 35.parity/

Tetrads (surrounding positions):
  Positions 1-4, 6-9, 11-14, etc.: Same PIC structure
```

**Benefit**: Consistent navigation across all 35+ positions.

### Cross-PIC References

Spokes can reference **specific PIC states** in other spokes:

```markdown
**Dependencies**:
- [`../../5_APPLIED_MATHEMATICS/5.con/INTENTIONS_CHECKLIST.md`](../../5_APPLIED_MATHEMATICS/5.con/INTENTIONS_CHECKLIST.md)
  → Contemporary intentions system

- [`../../0_GROUND_THEORY/0.parity/GODELS_INCOMPLETENESS.md`](../../0_GROUND_THEORY/0.parity/GODELS_INCOMPLETENESS.md)
  → Parity: Unprovable truths

- [`../../10_THEORETICAL_PHYSICS/10.int/STRING_THEORY.md`](../../10_THEORETICAL_PHYSICS/10.int/STRING_THEORY.md)
  → Intermediary: String theory under development
```

**Benefit**: Surgical references (not just "see SPOKE 7", but "see SPOKE 7 parity space for paradoxes").

---

## Navigation Patterns

### PIC Navigation Block (Standard)

Every CLAUDE.md includes this navigation block:

```markdown
## PIC Navigation

**Current State**: Contemporary (N.con) ← YOU ARE HERE

**Temporal Flow**:
- ⬅️ **Precursor**: [`../N.pre/CLAUDE.md`](../N.pre/CLAUDE.md) — Historical
- 🔄 **Intermediary**: [`../N.int/CLAUDE.md`](../N.int/CLAUDE.md) — Transitions
- ➡️ **Contemporary**: **YOU ARE HERE** — Current production
- ⚠️ **Parity**: [`../N.parity/CLAUDE.md`](../N.parity/CLAUDE.md) — Paradoxes

**Evolution Tracking**:
- Last precursor→intermediary: 2024-06-15
- Last intermediary→contemporary: 2025-01-20
- Parity anomalies discovered: 3
```

### Breadcrumb Navigation

```markdown
You are here: SPOKE_5 > 5.con > INTENTIONS_CHECKLIST.md

Related states:
- [Historical intentions](../5.pre/OLD_INTENTIONS.md)
- [Migration plan](../5.int/SIACA_MIGRATION.md)
- [Current intentions](INTENTIONS_CHECKLIST.md) ← YOU ARE HERE
- [Conflicting intentions](../5.parity/CONFLICTS.md)
```

### Time Travel Pattern

```markdown
## Evolution Timeline

1. **2020-2023** (Precursor): NxMOT v1.0 single classification
   → See [`../5.pre/NXMOT_V1.md`](../5.pre/NXMOT_V1.md)

2. **2024** (Intermediary): SIACA migration (60% complete)
   → See [`../5.int/SIACA_MIGRATION_PLAN.md`](../5.int/SIACA_MIGRATION_PLAN.md)

3. **2025** (Contemporary): Dual SIACA (Process ⊗ Content) production
   → See [`SIACA_DUAL_CLASSIFICATION.md`](SIACA_DUAL_CLASSIFICATION.md)

⊥ **Timeless** (Parity): Unresolvable conflicts
   → See [`../5.parity/CONFLICTS.md`](../5.parity/CONFLICTS.md)
```

---

## Best Practices

### DO

✅ **Use PIC for major transitions**
- System-wide refactoring
- Paradigm shifts
- Architectural evolution

✅ **Document parity honestly**
- Acknowledge fundamental limits
- Don't hide contradictions
- Explain why unresolvable

✅ **Keep contemporary primary**
- 80% time in `N.con/`
- Contemporary = source of truth
- Update contemporary first

✅ **Preserve precursor**
- History has value
- Archaeological analysis
- Learn from past

✅ **Track intermediary progress**
- Migration status
- Transition plan
- Completion percentage

### DON'T

❌ **Don't abuse parity**
- Not for temporary bugs
- Not for incomplete work
- Only for true paradoxes

❌ **Don't ignore intermediary**
- Transitions take time
- Document mid-states
- Track progress

❌ **Don't delete precursor**
- History disappears
- Context lost
- Mistakes repeated

❌ **Don't mix states**
- Keep states separate
- No `con/old_stuff.md`
- Use PIC directories

❌ **Don't skip navigation**
- Every PIC state needs CLAUDE.md
- Cross-link between states
- Breadcrumbs essential

---

## Common Pitfalls

### Pitfall 1: Parity Overuse

**Problem**: Everything goes to parity ("it's complicated")

**Solution**: Parity = **permanent** contradictions only
- Temporary bugs → Fix, don't document in parity
- Incomplete work → Intermediary, not parity
- Design debates → Decide, don't defer to parity

**Test**: Will this be true in 10 years?
- Yes → Parity (Gödel's theorem still true)
- No → Not parity (bug will be fixed)

### Pitfall 2: Intermediary Limbo

**Problem**: Systems stuck in intermediary forever

**Solution**: Intermediary = **temporary** by definition
- Set deadlines for transitions
- Force completion or abandon
- No perpetual intermediary

**Example**: GRUB→BURG migration
- Bad: 5 years in intermediary (stuck)
- Good: 6 months intermediary → contemporary (complete)

### Pitfall 3: Precursor Deletion

**Problem**: Deleting history loses context

**Solution**: Precursor = **archaeological value**
- Keep for reference
- Learn from past
- Understand evolution

**Example**: Deleting LILO documentation
- Bad: "LILO was old bootloader" (context lost)
- Good: Full LILO docs in precursor (learn why GRUB better)

### Pitfall 4: Contemporary Stagnation

**Problem**: Contemporary never updates

**Solution**: Contemporary = **actively maintained**
- Regular updates
- Responds to changes
- Evolves with system

**Test**: When was last update?
- < 6 months → Healthy
- > 1 year → Stagnant (needs refresh)

---

## Migration Guide

### Migrating from Linear Versioning to PIC

**Step 1: Identify current state**
```bash
# What's in production now?
→ Goes to N.con/

# What's deprecated/archived?
→ Goes to N.pre/

# What's mid-migration?
→ Goes to N.int/

# What's paradoxical?
→ Goes to N.parity/
```

**Step 2: Create directory structure**
```bash
mkdir -p SPOKE_N/{N.pre,N.int,N.con,N.parity}
```

**Step 3: Distribute files**
```bash
# Contemporary (current production)
mv current_system/* SPOKE_N/N.con/

# Precursor (historical)
mv old_version_1.0/* SPOKE_N/N.pre/

# Intermediary (if migration in progress)
mv migration_wip/* SPOKE_N/N.int/

# Parity (paradoxes/conflicts)
mv known_issues/* SPOKE_N/N.parity/
```

**Step 4: Create CLAUDE.md navigation for each state**
```bash
# Template each CLAUDE.md with PIC navigation block
cp CLAUDE_TEMPLATE.md SPOKE_N/N.con/CLAUDE.md
cp CLAUDE_TEMPLATE.md SPOKE_N/N.pre/CLAUDE.md
cp CLAUDE_TEMPLATE.md SPOKE_N/N.int/CLAUDE.md
cp CLAUDE_TEMPLATE.md SPOKE_N/N.parity/CLAUDE.md
```

**Step 5: Cross-link states**
```markdown
# In N.con/CLAUDE.md
- Precursor: ../N.pre/CLAUDE.md
- Intermediary: ../N.int/CLAUDE.md
- Parity: ../N.parity/CLAUDE.md
```

**Step 6: Document evolution**
```markdown
# In N.con/CLAUDE.md
**Evolution Tracking**:
- Last precursor→contemporary: 2024-01-15
- Intermediary migrations: 2 active
- Parity issues: 5 documented
```

---

## Conclusion

The **PIC System with Parity** provides a **4-dimensional framework** for tracking system evolution:

1. **Precursor**: Historical context (where we came from)
2. **Intermediary**: Active transitions (where we're going)
3. **Contemporary**: Current production (where we are)
4. **Parity**: Paradoxes & limits (what can't be resolved)

**Key Benefits**:
- ✅ Honest acknowledgment of limits (parity)
- ✅ Archaeological preservation (precursor)
- ✅ Transition tracking (intermediary)
- ✅ Production clarity (contemporary)
- ✅ Multi-dimensional time (not just linear)

**Remember**: PIC is not about perfection - it's about **honest evolution tracking** including the parts that don't evolve (parity).

---

## References

- [`SPOKE_MATHEMATICAL_ARCHITECTURE_0_TO_35.md`](SPOKE_MATHEMATICAL_ARCHITECTURE_0_TO_35.md) — Spoke system using PIC
- [`SPOKES/0_GROUND_THEORY/0.con/CLAUDE.md`](SPOKES/0_GROUND_THEORY/0.con/CLAUDE.md) — Example contemporary state
- [`SPOKES/0_GROUND_THEORY/0.parity/CLAUDE.md`](SPOKES/0_GROUND_THEORY/0.parity/CLAUDE.md) — Example parity space

---

**Document Version**: 2.0.0 (with Parity)
**Date**: 2025-11-07
**Status**: ✅ **PRODUCTION** (authoritative PIC guide)
**Replaces**: v1.0 (3-state PIC without parity)
