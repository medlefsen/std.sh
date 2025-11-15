# BROOM.3SRC - 3D Motif Detection Architecture
## Ultrathink Design Session

**Date**: 2025-11-03
**Purpose**: Refine broom.3src from simple motif search to 3D structural analysis
**Integration**: toolbox.sh (awk/grep) + REVPREPER intelligence

---

## I. CONCEPTUAL FOUNDATION

### A. The Broom Metaphor

**Traditional Broom** (current broom.3src):
- Sweeps linearly through files
- Finds matches (sand grains)
- No structural awareness

**Archaeological Broom** (enhanced):
- Sweeps with 3D awareness (depth × horizontal × vertical)
- Distinguishes sand (common patterns) from artifacts (anomalies)
- Maps pathways through transformation sequences
- Measures structural fingerprints

### B. 3D Matrix Model

```
Vertical Axis (Y):   Document sections (parents) - non-linear terrain
Horizontal Axis (X): Linear progression within sections (children)
Depth Axis (Z):      Hierarchical nesting level
```

**Example Document Structure**:
```
# Section A (Y=0, parent)
  ## Subsection A.1 (Y=0, Z=1, first child)
    ### Detail A.1.a (Y=0, Z=2)
    ### Detail A.1.b (Y=0, Z=2)
  ## Subsection A.2 (Y=0, Z=1, last child) ← depth[0] = 1

# Section B (Y=1, parent)
  ## Subsection B.1 (Y=1, Z=1)
    ### Detail B.1.a (Y=1, Z=2)
      #### Deep B.1.a.i (Y=1, Z=3, last child) ← depth[1] = 3
```

**Depth Array**: `depth = [1, 3]`
- Index 0 (Section A): Last child at depth 1
- Index 1 (Section B): Last child at depth 3

**Structural Signature**: The depth array creates a fingerprint of document hierarchy.

---

## II. PATHWAY TRANSFORMATIONS

### A. Transformation Sequence

Between **first parent** (Section A) and **last child** (deepest leaf), there are finite horizontal transformations:

```
Pathway: Parent → Child₁ → Child₂ → ... → Childₙ

Transformations:
  T₀: Entry (receptor)
  T₁: First horizontal step
  T₂: Second horizontal step
  ...
  Tₙ₋₁: Last horizontal step
  Tₙ: Exit (receptor)
```

**Border Transformations** (receptors):
- **T₀ (Entry)**: Ingress point (first parent)
- **Tₙ (Exit)**: Egress point (last child)

**Internal Transformations**: T₁...Tₙ₋₁

**Key Insight**: The two border transformations (T₀, Tₙ) act as receptors in the pathway mapping system.

### B. Pathway Naming Convention

Each transformation can be named based on:
1. **Vertical position** (Y coordinate - section index)
2. **Horizontal position** (X coordinate - child index within section)
3. **Depth** (Z coordinate - nesting level)

**Example**:
```
T(Y=0, X=0, Z=0) = "A.entry"         # Section A, entry point
T(Y=0, X=1, Z=1) = "A.child1.L1"     # Section A, first child, level 1
T(Y=0, X=2, Z=1) = "A.child2.L1"     # Section A, second child, level 1 (exit)
T(Y=1, X=0, Z=0) = "B.entry"         # Section B, entry point
T(Y=1, X=1, Z=1) = "B.child1.L1"
T(Y=1, X=2, Z=2) = "B.child1.L2"
T(Y=1, X=3, Z=3) = "B.child1.L3"     # Section B, deepest child (exit)
```

---

## III. SAND vs ARTIFACTS

### A. Sand (Common Patterns)

**Definition**: Motifs that appear frequently with regular structure

**Characteristics**:
- High frequency across documents
- Consistent depth array patterns
- Predictable transformation sequences

**Examples**:
- Markdown headers (`#`, `##`, `###`)
- Code blocks (` ```bash `)
- List items (`-`, `*`, `1.`)

### B. Artifacts (Anomalies)

**Definition**: Motifs that deviate from expected patterns

**Characteristics**:
- Low frequency (unique or rare)
- Irregular depth array patterns
- Unexpected transformation sequences
- Structural outliers

**Examples**:
- Deeply nested sections (Z > threshold)
- Missing intermediate levels (Z=1, Z=3, but no Z=2)
- Orphaned sections (no children)
- Asymmetric structures (unbalanced depth arrays)

### C. Bebelles (Treasures)

**Definition**: Artifacts with high archaeological value

**Characteristics**:
- Unique structural patterns
- Complex transformation pathways
- Contextual significance (referenced elsewhere)
- Metadata-rich

**Examples**:
- Novel hierarchical patterns (new depth array signature)
- Cross-document motif bridges
- SRA protocol violations (for debugging)
- Emergent organizational patterns

---

## IV. BROOM.3SRC ALGORITHM

### A. Phase I: 3D Matrix Construction

**Input**: File path(s)
**Output**: 3D matrix representation + depth array

**Steps**:
1. **Parse Document** (using awk):
   - Extract headers/sections (vertical axis)
   - Track nesting level (depth axis)
   - Count children per section (horizontal axis)

2. **Build Depth Array**:
   ```bash
   depth_array=()
   for section in sections; do
       last_child_depth=$(get_last_child_depth "$section")
       depth_array+=("$last_child_depth")
   done
   ```

3. **Construct Matrix**:
   ```bash
   matrix[Y][X][Z] = {
       content: "section text",
       motifs: ["pattern1", "pattern2"],
       parent: Y_parent,
       children: [X1, X2, ...],
       depth: Z_level
   }
   ```

### B. Phase II: Motif Detection

**Input**: 3D matrix + motif pattern
**Output**: Motif occurrences with 3D coordinates

**Strategies**:

1. **Simple Motif Search** (using toolbox.sh grepawk):
   ```bash
   source toolbox.sh
   grepawk --pattern "$motif" --file "$file"
   ```

2. **Structural Motif Search** (depth-aware):
   ```bash
   # Find motif only at specific depths
   find_motif_at_depth "$motif" "$depth_min" "$depth_max"
   ```

3. **Pathway Motif Search** (transformation-aware):
   ```bash
   # Find motif along specific transformation pathways
   find_motif_on_pathway "$motif" "T0→T1→T2"
   ```

### C. Phase III: Sand vs Artifact Classification

**Input**: Motif occurrences + frequency threshold
**Output**: Classified motifs (sand/artifact/bebelle)

**Classification Logic**:
```bash
classify_motif() {
    local motif="$1"
    local frequency=$(count_occurrences "$motif")
    local depth_variance=$(calc_depth_variance "$motif")
    local pathway_complexity=$(calc_pathway_complexity "$motif")

    if [ "$frequency" -gt "$SAND_THRESHOLD" ]; then
        echo "sand"
    elif [ "$pathway_complexity" -gt "$BEBELLE_THRESHOLD" ]; then
        echo "bebelle"
    else
        echo "artifact"
    fi
}
```

**Thresholds** (configurable):
- `SAND_THRESHOLD=10` (appears >10 times → sand)
- `ARTIFACT_THRESHOLD=3` (appears 1-3 times → artifact)
- `BEBELLE_THRESHOLD=5` (pathway complexity >5 → bebelle)

### D. Phase IV: Pathway Mapping

**Input**: 3D matrix + depth array
**Output**: Complete transformation pathway map

**Algorithm**:
```bash
map_pathways() {
    local file="$1"
    local pathways=()

    for y in "${!sections[@]}"; do
        local section="${sections[$y]}"
        local entry="T($y,0,0)"  # First parent (receptor)
        local exit="T($y,X_last,Z_last)"  # Last child (receptor)

        # Trace transformation sequence
        local pathway="$entry"
        for x in $(seq 1 "$X_last"); do
            local z=$(get_depth "$y" "$x")
            pathway="$pathway → T($y,$x,$z)"
        done
        pathway="$pathway → $exit"

        pathways+=("$pathway")
    done

    echo "${pathways[@]}"
}
```

### E. Phase V: Determinant Pathway Detection

**Input**: Pathway map + structural signatures
**Output**: Determinant pathways (optimization opportunities)

**Determinant Pathway**: A pathway that uniquely identifies a structural pattern

**Detection Algorithm**:
```bash
find_determinant_pathways() {
    local -A signature_map

    # Group files by depth array signature
    for file in files; do
        local sig=$(get_depth_array_signature "$file")
        signature_map["$sig"]+="$file "
    done

    # Find unique signatures (determinant pathways)
    for sig in "${!signature_map[@]}"; do
        local count=$(wc -w <<< "${signature_map[$sig]}")
        if [ "$count" -eq 1 ]; then
            echo "DETERMINANT: $sig → ${signature_map[$sig]}"
        elif [ "$count" -lt 5 ]; then
            echo "RARE: $sig → ${signature_map[$sig]}"
        fi
    done
}
```

---

## V. TOOLBOX.SH INTEGRATION

### A. Using wrapawk for Block Extraction

**Purpose**: Extract structural blocks (sections) for 3D matrix construction

**Usage**:
```bash
source /home/cam/4liod/arc/spark/toolbox.sh

# Extract all blocks containing motif at depth Z=2
STAT='^##'  # Level 2 headers
wrapawk --pattern "$motif" --file "$file"
```

### B. Using grepawk for Motif Search

**Purpose**: Pattern matching with context awareness

**Usage**:
```bash
# Search with context routing
grepawk --target "owns.3src" --pattern "$motif" --file "$file"

# Fallback to local grep if target not available
grepawk --mode fallback --pattern "$motif" --file "$file"
```

### C. Custom AWK Scripts

**Purpose**: Advanced 3D matrix operations

**Example - Depth Array Extraction**:
```bash
$AWK '
    BEGIN {
        depth = 0
        max_depth[0] = 0
        section = -1
    }
    /^# / {
        section++
        depth = 0
        max_depth[section] = 0
    }
    /^##/ { depth = 1; if (depth > max_depth[section]) max_depth[section] = depth }
    /^###/ { depth = 2; if (depth > max_depth[section]) max_depth[section] = depth }
    /^####/ { depth = 3; if (depth > max_depth[section]) max_depth[section] = depth }
    END {
        printf "depth_array = ["
        for (i = 0; i <= section; i++) {
            printf "%d", max_depth[i]
            if (i < section) printf ","
        }
        printf "]\n"
    }
' "$file"
```

---

## VI. REVPREPER INTEGRATION

### A. Intelligence Refinement

**Purpose**: Use broom.3src to enhance REVPREPER analysis

**Applications**:

1. **Document Structure Fingerprinting**:
   ```bash
   # Generate depth array signature for all DOCS
   for doc in DOCS/*.md; do
       ./broom.3src --mode fingerprint "$doc" >> fingerprints.json
   done
   ```

2. **Orphan Detection Enhancement**:
   ```bash
   # Find documents with anomalous structures (potential orphans)
   ./broom.3src --mode detect-artifacts DOCS/ | \
       jq '.artifacts[] | select(.type == "orphaned_section")'
   ```

3. **Coherence Scoring Refinement**:
   ```bash
   # Calculate structural coherence based on depth array consistency
   coherence_score=$(./broom.3src --mode coherence-score DOCS/)
   ```

### B. Per-File Optimization Matrix

**Metrics**:
- **Depth variance**: σ²(depth_array) - structural complexity
- **Horizontal density**: avg(children_per_section) - content density
- **Vertical balance**: ratio(max_depth/avg_depth) - hierarchy balance

**Matrix Format**:
```json
{
  "file": "CLAUDE.md",
  "matrix_3d": {
    "depth": [1, 3, 2, 1],
    "horizontal": [2, 4, 3, 1],
    "vertical": 4
  },
  "metrics": {
    "depth_variance": 0.69,
    "horizontal_density": 2.5,
    "vertical_balance": 1.5,
    "determinant_pathway": "T(0,0,0)→T(0,1,1)→T(0,2,1)"
  },
  "classification": {
    "sand": 45,
    "artifacts": 3,
    "bebelles": 1
  }
}
```

### C. ROCS Enhancement

**Coherence (C) Score Refinement**:

**Current** (Phase VI): Estimated at 0.75 (reference count based)

**Enhanced** (with broom.3src):
```
C_new = 0.5 * C_references + 0.3 * C_structural + 0.2 * C_pathway

Where:
- C_references: Bidirectional reference score (existing)
- C_structural: Depth array consistency score (new)
- C_pathway: Determinant pathway clarity score (new)
```

**Example**:
```bash
# Calculate structural coherence
C_structural=$(./broom.3src --mode coherence \
    --depth-variance-threshold 1.0 \
    --file "$file")

# C_structural = 1.0 - (depth_variance / threshold)
# If depth_variance = 0.69, threshold = 1.0 → C_structural = 0.31
```

---

## VII. OPTIMIZATION OPPORTUNITIES

### A. Determinant Pathway Cache

**Problem**: Recalculating pathways for every analysis is expensive

**Solution**: Cache determinant pathways per file
```bash
# Generate cache
./broom.3src --mode generate-cache DOCS/ > pathways_cache.json

# Use cache for fast lookup
./broom.3src --mode query --cache pathways_cache.json \
    --pattern "owns.3src"
```

### B. Parallel Processing

**Problem**: 1,562 .md files × 3D matrix construction = slow

**Solution**: Use GNU parallel with broom.3src
```bash
find DOCS/ -name "*.md" | \
    parallel -j 8 "./broom.3src --mode fingerprint {}" | \
    jq -s '.' > all_fingerprints.json
```

### C. Incremental Updates

**Problem**: Re-analyzing entire system on file change

**Solution**: Track file hashes and only update changed files
```bash
# Check if file changed
current_hash=$(sha256sum "$file" | cut -d' ' -f1)
cached_hash=$(jq -r ".\"$file\".hash" cache.json)

if [ "$current_hash" != "$cached_hash" ]; then
    # Recompute fingerprint
    ./broom.3src --mode fingerprint "$file" > fingerprint_new.json
    # Merge with cache
    jq ".\"$file\" = $(cat fingerprint_new.json)" cache.json > cache_updated.json
fi
```

---

## VIII. COLLISION AVOIDANCE (toolbox.sh)

### A. Namespace Isolation

**Problem**: broom.3src and toolbox.sh both use AWK/grep - potential collision

**Solution**: Isolate via sourcing and function prefixes

**toolbox.sh functions**:
- `wrapawk()`
- `grepawk()`
- Global vars: `$AWK`, `$GREP`, `$SED`

**broom.3src functions** (prefixed with `broom_`):
- `broom_extract_matrix()`
- `broom_classify_motif()`
- `broom_map_pathways()`

**Usage**:
```bash
# Source toolbox.sh for awk/grep power
source /home/cam/4liod/arc/spark/toolbox.sh

# Use toolbox.sh functions
grepawk --pattern "$motif" --file "$file"

# Use broom.3src functions (no collision)
broom_extract_matrix "$file"
```

### B. Variable Scope

**Avoid global variable pollution**:
```bash
# Bad (pollutes global namespace)
motif="$1"
file="$2"

# Good (local scope)
local motif="$1"
local file="$2"
```

### C. Function Return Values

**toolbox.sh uses**:
- `echo` for output (stdout)
- `return 0/1` for success/failure

**broom.3src should follow same pattern**:
```bash
broom_extract_matrix() {
    local file="$1"
    local matrix_json
    matrix_json=$(awk '...' "$file")

    if [ $? -eq 0 ]; then
        echo "$matrix_json"  # stdout output
        return 0             # success
    else
        return 1             # failure
    fi
}
```

---

## IX. IMPLEMENTATION ROADMAP

### Phase 1: Core 3D Matrix (1-2 hours)
- [x] Design architecture (this document)
- [ ] Implement `broom_extract_matrix()` with AWK
- [ ] Implement `broom_build_depth_array()`
- [ ] Test with sample .md file

### Phase 2: Motif Classification (1 hour)
- [ ] Implement `broom_classify_motif()` (sand/artifact/bebelle)
- [ ] Set configurable thresholds
- [ ] Test with CLAUDE.md

### Phase 3: Pathway Mapping (1 hour)
- [ ] Implement `broom_map_pathways()`
- [ ] Generate pathway naming convention
- [ ] Detect determinant pathways

### Phase 4: toolbox.sh Integration (30 min)
- [ ] Source toolbox.sh
- [ ] Use wrapawk for block extraction
- [ ] Use grepawk for motif search
- [ ] Test collision avoidance

### Phase 5: REVPREPER Integration (1 hour)
- [ ] Generate document fingerprints
- [ ] Calculate structural coherence scores
- [ ] Enhance ROCS C (Coherence) component
- [ ] Update Phase VI outputs with structural metrics

### Phase 6: Optimization (1 hour)
- [ ] Implement determinant pathway cache
- [ ] Add parallel processing support
- [ ] Create incremental update system

**Total Estimated Time**: 5.5-6.5 hours

---

## X. SUCCESS CRITERIA

### A. Functional Requirements
- [x] 3D matrix construction (depth × horizontal × vertical)
- [ ] Depth array extraction per file
- [ ] Pathway transformation mapping
- [ ] Sand vs artifact classification
- [ ] Determinant pathway detection
- [ ] toolbox.sh integration (no collisions)
- [ ] REVPREPER coherence enhancement

### B. Performance Requirements
- [ ] <1 second per file (3D matrix construction)
- [ ] <10 seconds for 100 files (with parallelization)
- [ ] <5 MB memory per file analysis

### C. Quality Requirements
- [ ] No namespace collisions with toolbox.sh
- [ ] Idempotent operations (same input → same output)
- [ ] Error handling for malformed documents
- [ ] Logging integration (via toolbox.sh log_message)

---

## XI. FUTURE ENHANCEMENTS

### A. Machine Learning Integration
- Train model on depth array signatures
- Predict optimal document structure
- Anomaly detection for structural outliers

### B. Interactive Visualization
- D3.js 3D matrix visualization
- Pathway graph rendering
- Real-time motif highlighting

### C. Cross-Document Pattern Mining
- Find common pathways across documents
- Detect structural templates
- Suggest organizational improvements

---

**Status**: Architecture Design Complete ✅
**Next Step**: Implement Phase 1 (Core 3D Matrix)

---

*"The broom sweeps not just to clean, but to discover. Every grain of sand tells a story. Every artifact reveals a pattern. The determinant pathways show us where to sweep next."*
— Broom.3src Ultrathink, 2025-11-03
