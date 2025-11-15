# DPATH - Dynamic Discovery & PIC Flow Analysis
## From Historical Discovery to Molecular Visualization Layer

**Date**: 2025-11-10
**Branch**: claude/sandbox-merge-search-011CUyL2CbudLUQwSGSnkgdK
**Context**: Exploration of DPATH as dynamically discovered path system
**References**:
- `DOCS/docs/ROMiii_excerpt_from_1980.md` (501.7KB)
- `3SRC/6SPIKES/12TETRAHEDRONS/src/4LIOD/ROMiii.txt`
- `2RL/` visualization layer
- `ALIOD_DIMENSIONAL_ALIGNMENT_ANALYSIS.md` (branch: aliod-dimensional-alignment)
- `PATHUNDER_LABYRINTH.md` (branch: crownstrand-archive-dedup)

---

## Table of Contents

1. [DPATH Definition & Historical Discovery](#1-dpath-definition--historical-discovery)
2. [DPATH vs RDPATH](#2-dpath-vs-rdpath)
3. [PIC Flow: pre→con←int](#3-pic-flow-preconint)
4. [Dynamic Path Discovery Mechanism](#4-dynamic-path-discovery-mechanism)
5. [2RL Visualization Layer](#5-2rl-visualization-layer)
6. [Receptor/Acquire/Molecular Shape Emergence](#6-receptoracquiremolecular-shape-emergence)
7. [Integration Architecture](#7-integration-architecture)
8. [Future: PATHUNDER_VISUALIZATION_LAYER](#8-future-pathunder_visualization_layer)

---

## 1. DPATH Definition & Historical Discovery

### 1.1 Origin in ROMiii.txt (line 6707)

**Discovery Context**: Historical conversation from 1980-era computational exploration

**Quote from ROMiii.txt**:
```
You ran 3src dev new_program
It recognized /var/www/3src/src/vendor/4liod as the active DPATH
```

**First Mention**: `3SRC/6SPIKES/12TETRAHEDRONS/src/4LIOD/ROMiii.txt:6707`

### 1.2 Semantic Meaning

**DPATH** = **D**ynamic **PATH** or **D**irectory **PATH**

**Nature**:
- **Dynamically discovered** at runtime
- **Script-specific** (changes per execution context)
- **Relative to executing script** location

**From paths.inc:45-50**:
```bash
# DPATH: Script Directory Path (directory of currently executing script)
# Dynamically set by each script, but provide default
if [[ -z "${DPATH}" ]]; then
    DPATH="$(dirname -- "$(readlink -f -- "$0")")"
fi
export DPATH
```

### 1.3 Dynamic Discovery Mechanism

**Discovery Process**:
```bash
# Step 1: Get script path
SCRIPT_PATH="$0"

# Step 2: Resolve symbolic links
REAL_PATH="$(readlink -f -- "$SCRIPT_PATH")"

# Step 3: Extract directory
DPATH="$(dirname -- "$REAL_PATH")"

# Step 4: Export for child processes
export DPATH
```

**Why "Dynamic"?**
- Changes based on **where script is executed**
- Different for each script in the system
- Cannot be statically defined (unlike RDPATH)

---

## 2. DPATH vs RDPATH

### 2.1 Comparison Table

| Aspect | RDPATH | DPATH |
|--------|--------|-------|
| **Definition** | Root Directory Path | Dynamic/Directory Path |
| **Scope** | Global (project root) | Local (script directory) |
| **Mutability** | Set once at initialization | Changes per script execution |
| **Discovery** | Static (pwd at startup) | Dynamic (readlink -f each time) |
| **Usage** | Project-wide paths | Script-relative paths |
| **Export** | `export RDPATH="${RDPATH:-$(pwd)}"` | `export DPATH="$(dirname -- "$0")"` |
| **Persistence** | Single value per session | Multiple values across scripts |

### 2.2 Relationship Hierarchy

```
$RDPATH (Root)
  ├── CORE/
  │   ├── do.3src
  │   │   └── DPATH = $RDPATH/CORE
  │   └── owns.3src
  │       └── DPATH = $RDPATH/CORE
  ├── 3SRC/
  │   └── 6SPIKES/
  │       └── 12TETRAHEDRONS/
  │           └── src/
  │               └── 4LIOD/
  │                   └── script.3src
  │                       └── DPATH = $RDPATH/3SRC/6SPIKES/12TETRAHEDRONS/src/4LIOD
  └── 1R/
      └── 3SRC/
          └── strand1.3src
              └── DPATH = $RDPATH/1R/3SRC
```

**Pattern**: `DPATH` is always **under** `RDPATH`, but **relative** to script location.

### 2.3 Use Cases

**RDPATH Use Cases**:
- Access global resources: `$RDPATH/conductor/`
- Reference configuration: `$RDPATH/paths.inc`
- Project-wide state: `$RDPATH/scope/triangles.reg`

**DPATH Use Cases**:
- Source sibling files: `source "$DPATH/helper.inc"`
- Write local logs: `echo "..." >> "$DPATH/script.log"`
- Relative file operations: `cp "$file" "$DPATH/output/"`

---

## 3. PIC Flow: pre→con←int

### 3.1 PIC System Recap

**From paths.inc:152-157** and **PIC/README.md**:

- **pre/** (Precursor) - Historical, foundational versions
- **int/** (Intermediary) - Transitional, development versions
- **con/** (Contemporary) - Current, active versions

### 3.2 The Flow: pre→con←int

```
      pre/                  int/
       ↓                     ↓
       └─────→ con/ ←────────┘

Historical     Current    Transitional
Foundation   (Active)     Development
```

**Flow Interpretation**:

1. **pre→con**: Historical knowledge flows into contemporary understanding
2. **int→con**: Development experiments flow into contemporary implementation
3. **con**: Synthesis of both historical foundation and transitional innovation

### 3.3 Application to ROMiii.txt → ROMiii_excerpt_from_1980.md

**Actual Flow**:
```
3SRC/6SPIKES/12TETRAHEDRONS/src/4LIOD/ROMiii.txt (Precursor)
                    ↓ (extraction)
DOCS/docs/ROMiii_excerpt_from_1980.md (Contemporary)
                    ↑ (synthesis)
              [Intermediary analysis] (not yet created)
```

**Pre (Precursor)**:
- **File**: `ROMiii.txt`
- **Location**: `3SRC/6SPIKES/12TETRAHEDRONS/src/4LIOD/`
- **Nature**: Original 1980-era conversation transcript
- **Size**: Unknown (large, contains SPIN/PILE recursion discussion)
- **State**: Historical foundation

**Con (Contemporary)**:
- **File**: `ROMiii_excerpt_from_1980.md`
- **Location**: `DOCS/docs/`
- **Nature**: Extracted, curated excerpt for documentation
- **Size**: 501.7KB (large markdown)
- **State**: Active reference

**Int (Intermediary)** - **MISSING**:
- **Hypothetical**: `ROMiii_analysis_draft.md` or similar
- **Location**: Could be `PIC/int/` or `DOCS/drafts/`
- **Nature**: Transitional analysis linking historical discovery to modern implementation
- **State**: Not yet created (opportunity for future work)

### 3.4 DPATH Discovery in PIC Context

**Timeline**:
```
1980: DPATH concept discovered (pre/)
      ↓
      [Analysis and understanding period] (int/)
      ↓
2025: DPATH formalized in paths.inc:45-50 (con/)
```

**Evidence**:
- **Pre**: ROMiii.txt mentions "active DPATH" as runtime discovery
- **Con**: paths.inc implements `DPATH="$(dirname -- "$0")"` as standard
- **Int**: ❓ Gap - No documented intermediary analysis of this evolution

---

## 4. Dynamic Path Discovery Mechanism

### 4.1 Three-Stage Discovery

**Stage 1: Script Invocation**
```bash
# User runs:
./CORE/do.3src

# Shell sets:
$0 = "./CORE/do.3src"  # or full path if invoked absolutely
```

**Stage 2: Path Resolution**
```bash
# Within do.3src or sourced paths.inc:
SCRIPT_REAL="$(readlink -f -- "$0")"
# Resolves: ./CORE/do.3src → /home/user/4liod/CORE/do.3src

DPATH="$(dirname -- "$SCRIPT_REAL")"
# Extracts: /home/user/4liod/CORE
```

**Stage 3: Export & Propagation**
```bash
export DPATH
# Now all child processes know script's directory
```

### 4.2 Dynamic Discovery vs Static Definition

**Static Paths** (like `CORE_PATH`):
```bash
export CORE_PATH="${RDPATH}/CORE"
# Always the same, defined once
```

**Dynamic Paths** (like `DPATH`):
```bash
# Different for each script:
CORE/do.3src        → DPATH=/home/user/4liod/CORE
1R/3SRC/strand1.3src → DPATH=/home/user/4liod/1R/3SRC
scope.inc           → DPATH=/home/user/4liod
```

### 4.3 Collision Avoidance

**Problem**: Multiple scripts sourcing `paths.inc` overwrite `$DPATH`

**Solution**: Each script should set DPATH **before** sourcing paths.inc:
```bash
#!/bin/bash
# my_script.3src

# Set DPATH first (script-specific)
DPATH="$(dirname -- "$(readlink -f -- "$0")")"
export DPATH

# Then source paths.inc (uses RDPATH, not DPATH)
[[ -z "${RDPATH}" ]] && RDPATH="$(pwd)"
source "${RDPATH}/paths.inc"
```

**Current Implementation** (paths.inc:45-50):
```bash
if [[ -z "${DPATH}" ]]; then
    DPATH="$(dirname -- "$(readlink -f -- "$0")")"
fi
export DPATH
```

**Issue**: `$0` in `paths.inc` refers to the script that **sourced** paths.inc, not paths.inc itself!

**Correct Implementation**:
```bash
# Each script should do this BEFORE sourcing paths.inc:
export DPATH="$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")"
```

---

## 5. 2RL Visualization Layer

### 5.1 2RL Directory Structure

**Discovered Structure**:
```
2RL/
├── 4LIOD/
│   └── ALIOD.tsx                    # (2,877 lines, 123 KB)
├── CollatzExplorer.tsx              # Collatz visualization
├── Phase2_enroulement_complet.html  # Phase 2 winding visualization
├── Phase3_topologie_complete.html   # Phase 3 topology visualization
├── dcp.2rl                          # NxMOT file (2 letters)
├── dcprx.2rl                        # NxMOT file
└── has.2rl                          # NxMOT file
```

**NxMOT Observation**: `.2rl` extension = **2 letters** = Rendering/React Logic layer

### 5.2 ALIOD.tsx - The Visualization Engine

**From ALIOD_DIMENSIONAL_ALIGNMENT_ANALYSIS.md**:

**Purpose**: Multi-dimensional consciousness visualization and dimensional alignment explorer

**Technology Stack**:
- React 18 + TypeScript
- Three.js (3D rendering)
- VHDA control system (Vitesse-Hauteur-Distance-Azimut)

**Key Features**:
- 28 dimensions collapsed into 4D VHDA interface
- 8 transformational phases (-1 to 6)
- RA (Recursion Anomaly) system
- Lie Bracket Stratification
- Archimedes Spiral (7 threads)

**Visualization Phases**:
```
Step -1: Initialization & Reset
Step 0: Foundation Disk
Step 1: Vertical Extrusion
Step 2: Spiral Winding (logarithmic)
Step 3: Torsion Application
Step 4: Topological Mapping (SPOKES)
Step 5: Collatz Integration
Step 6: Yin-Yang Final Form
```

### 5.3 2RL as PATHUNDER Visualization

**Connection to PATHUNDER_LABYRINTH.md**:

**Collatz Pathways**:
- **Computational**: Line-based execution scripture (example.sh)
- **Visual**: CollatzExplorer.tsx renders pathways in 3D
- **Integration**: Phase 5 in ALIOD.tsx

**Path Visualization**:
```
Collatz Path: 27 → 82 → 41 → 124 → ...
      ↓
ALIOD.tsx renders as 3D spiral trajectory
      ↓
User navigates with VHDA controls
      ↓
Archimedes spiral with 7 information threads
```

---

## 6. Receptor/Acquire/Molecular Shape Emergence

### 6.1 Conceptual Framework

**Hypothesis**: The visualization layer (2RL) should reveal **molecular-like shapes** that emerge from:
1. **Receptor** - Interface points where data enters the system
2. **Acquire** - Mechanisms for capturing and binding data
3. **Molecular Shape** - Geometric patterns formed by data flow

### 6.2 Receptor Points in ALIOD.tsx

**VHDA Sliders as Receptors**:
```typescript
// 4 receptor points (dimensional inputs)
V (Vitesse)  - Temporal receptor
H (Hauteur)  - Vertical receptor
D (Distance) - Radial receptor
A (Azimut)   - Angular receptor
```

**Coupling Mechanism**:
```typescript
// Receptors are coupled (not independent)
const effectiveRadius = baseRadius * (1 + d / 100);
const rotatedX = x * Math.cos(a * Math.PI / 180) - y * Math.sin(a * Math.PI / 180);
const animationDelta = baseSpeed * (v / 50);
const adjustedZ = z + h;
```

**Molecular Analogy**:
- **V** = Time-domain receptor (enzyme kinetics)
- **H** = Elevation receptor (membrane potential)
- **D** = Radial receptor (concentration gradient)
- **A** = Angular receptor (rotational binding site)

### 6.3 Acquire Mechanisms

**Data Acquisition Layers**:

1. **User Input Layer** (direct acquisition):
   - Slider interactions → dimensional state changes
   - Mouse/keyboard → camera controls
   - Phase stepper → transformation progression

2. **Computational Layer** (derived acquisition):
   - Collatz sequence generation
   - RA anomaly detection
   - Lie bracket calculations

3. **Geometric Layer** (emergent acquisition):
   - Vector controllers (6 systems)
   - Archimedes spiral threading
   - SyncClap frame synchronization

**Acquisition Flow**:
```
User Interaction (Receptor)
      ↓
VHDA State Change (Signal)
      ↓
Geometric Transformation (Processing)
      ↓
3D Render Update (Molecular Shape Visualization)
```

### 6.4 Molecular Shape Emergence

**Geometric Primitives in ALIOD.tsx**:

1. **Generator Line** - Linear molecular backbone
2. **Ovoide Surface** - Ellipsoidal membrane
3. **Slit Aperture** - Channel opening
4. **Fold Mechanism** - Protein folding analog
5. **Cornet Geometry** - Funnel structure (active site)
6. **LogCurve Pathway** - Diffusion curve

**Emergent Molecular Shapes** (based on phase):

**Phase 0** (Foundation Disk):
```
    ●●●●●●●
  ●         ●
 ●           ●
●             ●
●      ·      ●  ← Flat receptor surface
●             ●
 ●           ●
  ●         ●
    ●●●●●●●
```
**Molecular Analog**: Cell membrane (flat bilayer)

**Phase 1** (Vertical Extrusion):
```
    |||||
    |||||
    |||||
    ●●●●●  ← Vertical channel
```
**Molecular Analog**: Transmembrane protein

**Phase 2** (Spiral Winding):
```
      ╱╲
     ╱  ╲
    ╱    ╲
   ╱      ╲  ← Helical structure
  ╱        ╲
 ╱          ╲
```
**Molecular Analog**: DNA helix, α-helix protein

**Phase 3** (Torsion):
```
    ╱╲
   ╱  ╲
  ╱    ╲⟲  ← Twisted helix
 ╱      ╲
╱        ╲
```
**Molecular Analog**: Supercoiled DNA

**Phase 4** (Topological Mapping):
```
    ●───●───●
    │   │   │
    ●───●───●  ← SPOKES network
    │   │   │
    ●───●───●
```
**Molecular Analog**: Protein-protein interaction network

**Phase 5** (Collatz Integration):
```
●─→●─→●─→●
 ↘   ↗   ↘   ← Pathway branching
  ●─→●─→●
```
**Molecular Analog**: Metabolic pathway network

**Phase 6** (Yin-Yang):
```
   ╱────╲
  ╱  ●  ╲
 │  ●●  │  ← Balanced dual domains
  ╲  ●  ╱
   ╲────╱
```
**Molecular Analog**: Allosteric regulation (two-state model)

### 6.5 Dimensional Alignment as Molecular Docking

**Concept**: The VHDA system implements **molecular docking** dynamics

**Alignment Process**:
```
Ligand (Input data) + Receptor (VHDA interface)
         ↓
    Conformational Search (phase transitions)
         ↓
    Energy Minimization (dimensional alignment)
         ↓
    Bound Complex (rendered molecular shape)
```

**VHDA Dimensions as Docking Degrees of Freedom**:
- **V** (Vitesse) - Binding rate constant (kon)
- **H** (Hauteur) - Vertical translation
- **D** (Distance) - Radial approach distance
- **A** (Azimut) - Rotational orientation

**Alignment Score** (hypothetical):
```typescript
const alignmentScore = (v: number, h: number, d: number, a: number): number => {
  // Compute geometric fit
  const spatial = Math.sqrt(h*h + d*d);
  const temporal = v / 100;
  const angular = Math.cos(a * Math.PI / 180);

  // Minimize misalignment
  return 1.0 - (spatial * temporal * angular);
};
```

---

## 7. Integration Architecture

### 7.1 DPATH in 2RL Context

**Current State**:
```
$RDPATH/2RL/
├── 4LIOD/ALIOD.tsx
│   └── DPATH (when running) = $RDPATH/2RL/4LIOD
├── CollatzExplorer.tsx
│   └── DPATH (when running) = $RDPATH/2RL
└── *.2rl files
    └── DPATH (when running) = $RDPATH/2RL
```

**Issue**: TypeScript/React files don't have direct access to bash `$DPATH`

**Solution**: Pass via environment or build config
```bash
# Build script
export DPATH="$RDPATH/2RL/4LIOD"
npm run build

# Or runtime
REACT_APP_DPATH="$DPATH" npm start
```

### 7.2 Visualization Layer Integration

**Proposed Architecture**:
```
Bash Scripts (3SRC, CORE)
      ↓ (generate data)
JSON/TSV Output
      ↓ (consumed by)
2RL Visualization Layer
      ↓ (renders)
ALIOD.tsx 3D Interface
      ↓ (displays)
Molecular Shape Emergence
```

**Data Flow**:
```bash
# 1. Generate Collatz path
collatz_generate_path "standard" 27 > /tmp/collatz_27.json

# 2. Launch visualization
cd $RDPATH/2RL/4LIOD
COLLATZ_DATA=/tmp/collatz_27.json npm run dev

# 3. ALIOD.tsx reads JSON, renders 3D pathway
```

### 7.3 PIC Flow in Visualization

**Pre (Precursor)**:
- Historical visualization concepts (Phase2_enroulement_complet.html)
- Original SPIN/PILE recursion ideas

**Int (Intermediary)**:
- CollatzExplorer.tsx (transitional implementation)
- Experimental 3D renderings

**Con (Contemporary)**:
- ALIOD.tsx (current state-of-the-art)
- Full 28D → 4D VHDA system
- RA anomaly visualization

**Flow**:
```
Phase2_enroulement_complet.html (pre/)
            ↓
   CollatzExplorer.tsx (int/)
            ↓
      ALIOD.tsx (con/)
```

---

## 8. Future: PATHUNDER_VISUALIZATION_LAYER

### 8.1 Proposed File

**Path**: `$RDPATH/2RL/PATHUNDER_VISUALIZATION_LAYER.md`

**Purpose**: Document the visualization layer for PATHUNDER labyrinth navigation

**Contents** (proposed):

```markdown
# PATHUNDER Visualization Layer

## 1. Collatz Path Rendering

### 1.1 3D Spiral Representation
- Map Collatz sequence to 3D spiral coordinates
- Use Archimedes spiral with 7 threads (one per variant)

### 1.2 Line Execution Visualization
- Each line number → 3D point
- Self-modification creates new branches
- Temporal layering visualized as Z-axis

## 2. Molecular Shape Emergence

### 2.1 Receptor Sites
- VHDA sliders as 4 receptor dimensions
- Interactive docking interface

### 2.2 Binding Pathways
- Collatz paths as ligand trajectories
- Convergence to line 1 as binding event

### 2.3 Shape Evolution
- Phase -1 to 6 as conformational changes
- RA anomalies as binding pockets

## 3. Implementation

### 3.1 Data Input
- Read Collatz paths from JSON
- Parse scripture line mappings

### 3.2 Rendering Pipeline
- Three.js for 3D geometry
- React for UI controls
- VHDA for dimensional manipulation

### 3.3 Interaction
- Navigate labyrinth with mouse/keyboard
- Adjust VHDA to explore different conformations
- Phase stepper to see evolution
```

### 8.2 Implementation Roadmap

**Phase 1** (Week 1):
- Create `PATHUNDER_VISUALIZATION_LAYER.md`
- Document current 2RL visualization capabilities
- Map Collatz pathways to ALIOD.tsx phases

**Phase 2** (Month 1):
- Implement Collatz path → 3D coordinates mapping
- Add line-execution visualization mode
- Integrate with collatz_conductor.3src

**Phase 3** (Quarter 1):
- Full molecular shape library
- Receptor/acquire mechanism visualization
- Real-time scripture modification tracking

### 8.3 Receptor/Acquire/Molecular Shape Specification

**Proposed Structure**:
```
2RL/
├── 4LIOD/
│   ├── ALIOD.tsx (current)
│   ├── MolecularShapeEngine.tsx (new)
│   ├── ReceptorInterface.tsx (new)
│   └── AcquisitionLayer.tsx (new)
├── visualizations/
│   ├── receptor_binding.json
│   ├── molecular_shapes.json
│   └── acquisition_pathways.json
└── PATHUNDER_VISUALIZATION_LAYER.md (new)
```

**MolecularShapeEngine.tsx** (conceptual):
```typescript
interface MolecularShape {
  phase: number;           // -1 to 6
  geometry: THREE.Geometry;
  receptors: ReceptorSite[];
  pathways: CollatzPath[];
}

interface ReceptorSite {
  dimension: 'V' | 'H' | 'D' | 'A';
  position: THREE.Vector3;
  bindingAffinity: number;
  occupancy: number;
}

class MolecularShapeEngine {
  generateShape(phase: number, vhda: VHDA): MolecularShape {
    // Phase-specific geometry
    const geometry = this.phaseGeometry(phase);

    // Receptor sites from VHDA
    const receptors = this.vhdaToReceptors(vhda);

    // Collatz pathways as acquisition routes
    const pathways = this.collatzToPathways(phase);

    return { phase, geometry, receptors, pathways };
  }
}
```

---

## 9. Conclusions & Recommendations

### 9.1 Key Discoveries

1. **DPATH is dynamic** - discovered at runtime per script
2. **Historical precedent** - mentioned in 1980-era ROMiii.txt
3. **PIC flow** - ROMiii.txt (pre) → ROMiii_excerpt (con), missing (int)
4. **2RL layer** - visualization engine with molecular shape potential
5. **Receptor/acquire** - VHDA system implements binding interface
6. **Molecular shapes** - emerge from 8 transformational phases

### 9.2 Gaps Identified

1. **PATHUNDER_VISUALIZATION_LAYER.md** - doesn't exist yet
2. **Intermediary PIC analysis** - no documented transition from historical to contemporary
3. **DPATH formalization** - needs clearer documentation in paths.inc
4. **Molecular shape library** - conceptual but not implemented
5. **2RL integration with DPATH** - bash→TypeScript bridge needed

### 9.3 Action Items

**Immediate** (Week 1):
1. Create `PATHUNDER_VISUALIZATION_LAYER.md`
2. Document DPATH usage patterns in `paths.inc`
3. Update `2RL/README.md` with visualization layer info

**Short-term** (Month 1):
4. Implement MolecularShapeEngine.tsx
5. Bridge collatz_conductor.3src → ALIOD.tsx
6. Create PIC intermediary analysis of DPATH evolution

**Long-term** (Quarter 1):
7. Full receptor/acquire/molecular shape visualization
8. PATHUNDER labyrinth 3D navigation
9. Integration with Crownstrand archive system

### 9.4 References

**Files Analyzed**:
- `DOCS/docs/ROMiii_excerpt_from_1980.md` (501.7KB)
- `3SRC/6SPIKES/12TETRAHEDRONS/src/4LIOD/ROMiii.txt` (line 6707)
- `paths.inc` (lines 45-50)
- `2RL/` directory structure
- `ALIOD_DIMENSIONAL_ALIGNMENT_ANALYSIS.md` (branch)
- `PATHUNDER_LABYRINTH.md` (branch)

**Related Documents**:
- [RDPATH_COMPLETE_TRACE.md](RDPATH_COMPLETE_TRACE.md)
- [RDPATH_INFRASTRUCTURE_CREATED.md](RDPATH_INFRASTRUCTURE_CREATED.md)
- [PIC/README.md](PIC/README.md)
- [1R/README.md](1R/README.md)

---

**End of DPATH Dynamic Discovery Analysis**

*"From historical discovery to molecular visualization - DPATH as the dynamic backbone of context-aware computation"*
