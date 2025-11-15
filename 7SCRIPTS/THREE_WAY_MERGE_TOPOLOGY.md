# Three-Dimensional Merge Topology for sbmerge.sh

**Date:** 2025-11-09
**Purpose:** Comprehensive guide to 3D merge topology integrating DCPR framework and Triangle Theory
**Status:** Implementation Guide

---

## 🎯 Executive Summary

The sbmerge.sh system operates in a **three-dimensional merge topology** where files can exist simultaneously in three orthogonal sources:

1. **Source 1**: Git Repository (Original/Committed) - The authoritative ground truth
2. **Source 2**: Sandbox Clone (Work-in-Progress) - Modified files during merge session
3. **Source 3**: RDPATH Candidate (Mirror/Bridge) - Partial mirror of both, mediation layer

This topology maps directly to the **DCPR (Disk-Cone-Pliage-Roulement) transformation framework** and **Triangle Theory's C'GG'C quadrilateral geometry**, enabling intelligent three-way conflict resolution through **geometric triangulation**.

---

## 📐 Geometric Foundation

### Triangle Theory Mapping

The three sources form a **diamond topology** described by the C'GG'C quadrilateral:

```
         C₁ (Clearance 1: Git Original)
        /  \
       /    \
      /  X   \  ← X = Transformation Center (optimal merge point)
     /   |    \
    /    |     \
   G₁----+------C₂
  (Centroid 1)   (Clearance 2: RDPATH candidate)
    \    |     /
     \   |    /
      \  |   /
       \ |  /
        \| /
         G₂ (Centroid 2: Merged result)
```

**Key Points:**
- **C₁** (MEC center of Git): The minimum enclosing circle center of original files
- **G₁** (Centroid of Sandbox): The mass center of work-in-progress
- **C₂** (MEC center of RDPATH): The optimal rotation point for candidate
- **X** (Transformation center): The optimal merge point calculated by triangulation

**X Caracterization Formula** (from Triangle Theory):
```
X = (G₂·C₁ - C₂·G₁) / [(C₁ - G₁) + (G₂ - C₂)]
```

This formula computes the **optimal merge point** that minimizes total conflict resolution distance across all three sources.

### Parabolic Property

The transformation path from Git (C₁) to RDPATH (C₂) through the merge point X follows a **parabolic trajectory**:

```
Distance scales: |C₂ - G₂| = s·|C₁ - G₁|
```

Where `s` is the **telescopic antenna scaling factor** (typically ≈ 1.618, the golden ratio φ).

This creates a "parabolic build" where:
- **Phase 1 (Disk → Cone)**: Linear growth from git to sandbox
- **Phase 2 (Cone → Apex)**: Quadratic acceleration toward merge point
- **Phase 3 (Apex → Result)**: Exponential convergence to final state

---

## 🔄 DCPR Framework Integration

### Four Transformation Phases

#### Phase D (Disk): Collection & Projection
**Geometric Operation**: Project 3D file system onto 2D manifest

```bash
dcpr_disk_phase() {
    echo "[DCPR:D] Collecting sources (Disk projection)..."

    # Collect from all three sources
    collect_from_git "$GIT_CLONE_DIR"
    collect_from_sandbox "$SESSION_CLONE"
    collect_from_rdpath "$RDPATH_CANDIDATE"

    # Project onto flat manifest
    generate_file_inventory
}
```

**Output**: Complete file inventory from all three sources

#### Phase C (Cone): Selection & Elevation
**Geometric Operation**: Add temporal/priority dimension (height)

```bash
dcpr_cone_phase() {
    echo "[DCPR:C] Selecting merge candidates (Cone elevation)..."

    # Add temporal dimension
    prioritize_by_mtime
    prioritize_by_conflict_count
    prioritize_by_dependency

    # Elevate critical files (height = priority)
    detect_three_way_conflicts
}
```

**Output**: Prioritized merge candidate list with conflict classification

#### Phase P (Pliage): Folding & Stratification
**Geometric Operation**: Fold metadata into layered manifest

```bash
dcpr_pliage_phase() {
    echo "[DCPR:P] Creating merge manifest (Pliage folding)..."

    # Layer 1: Basic file info
    generate_basic_manifest  # path, size, mtime

    # Layer 2: Checksums
    generate_checksum_layer  # SHA256, MD5

    # Layer 3: Conflict metadata
    generate_conflict_layer  # type, sources, resolution

    # Fold layers together (triangular encoding)
    paste manifest.{basic,checksums,conflicts} > merge_manifest.tsv
}
```

**Output**: Multi-layer merge manifest with complete metadata

#### Phase R (Roulement): Execution & Compression
**Geometric Operation**: Roll files into helicoidal archive

```bash
dcpr_roulement_phase() {
    echo "[DCPR:R] Executing merge (Roulement compression)..."

    # Execute merge using manifest
    execute_merge_from_manifest

    # Create transition proof tarball
    create_transition_proof "$PASS_FROM" "$PASS_TO"

    # Helicoidal compression (double helix)
    tar -czf result.tar.gz --files-from=manifest
    tar -rzf result.tar.gz manifest  # Ouroboros closure
}
```

**Output**: Merged result + transition proof tarball

---

## 🔀 Three-Way Conflict Resolution

### Conflict Classification

**Pattern-based detection** using existence matrix:

| Git | Sandbox | RDPATH | Pattern | Classification |
|-----|---------|--------|---------|---------------|
| ✓   | ✓       | ✓      | 111    | **Three-way conflict** |
| ✓   | ✓       | ✗      | 110    | Two-way (git ↔ sandbox) |
| ✓   | ✗       | ✓      | 101    | Two-way (git ↔ RDPATH) |
| ✗   | ✓       | ✓      | 011    | Two-way (sandbox ↔ RDPATH) |
| ✓   | ✗       | ✗      | 100    | Git-only (no conflict) |
| ✗   | ✓       | ✗      | 010    | Sandbox-only (new file) |
| ✗   | ✗       | ✓      | 001    | RDPATH-only (candidate) |

### Triangulation Algorithm

For **pattern 111** (all three sources exist):

```python
def triangulate_three_way_conflict(git_version, sandbox_version, rdpath_version):
    """
    Resolve using geometric triangulation

    Steps:
    1. Compute centroids (mass centers)
    2. Compute MEC centers (minimal enclosing circles)
    3. Apply X caracterization formula
    4. Select source closest to X as base
    5. Apply deltas from other sources
    """

    # Step 1: Compute centroids
    G1 = centroid([git_version, sandbox_version])
    G2 = centroid([sandbox_version, rdpath_version])

    # Step 2: Compute MEC centers
    C1 = MEC_center(git_version)
    C2 = MEC_center(rdpath_version)

    # Step 3: Apply formula
    numerator = G2 * C1 - C2 * G1
    denominator = (C1 - G1) + (G2 - C2)
    X = numerator / denominator

    # Step 4: Compute distances to X
    dist_git = distance(git_version, X)
    dist_sandbox = distance(sandbox_version, X)
    dist_rdpath = distance(rdpath_version, X)

    # Step 5: Use closest as base
    if dist_git <= dist_sandbox and dist_git <= dist_rdpath:
        base = git_version
        deltas = [diff(sandbox_version, git_version), diff(rdpath_version, git_version)]
    elif dist_sandbox <= dist_git and dist_sandbox <= dist_rdpath:
        base = sandbox_version
        deltas = [diff(git_version, sandbox_version), diff(rdpath_version, sandbox_version)]
    else:
        base = rdpath_version
        deltas = [diff(git_version, rdpath_version), diff(sandbox_version, rdpath_version)]

    # Apply deltas to base
    result = apply_deltas(base, deltas)
    return result
```

### Practical Implementation (Bash)

```bash
triangulate_merge() {
    local git_file="$1"
    local sandbox_file="$2"
    local rdpath_file="$3"

    # Compute "centroids" (geometric mean of line counts)
    local lines_git=$(wc -l < "$git_file")
    local lines_sandbox=$(wc -l < "$sandbox_file")
    local lines_rdpath=$(wc -l < "$rdpath_file")

    local centroid=$(( (lines_git + lines_sandbox + lines_rdpath) / 3 ))

    # Compute distances (squared difference from centroid)
    local dist_git=$(( (lines_git - centroid) * (lines_git - centroid) ))
    local dist_sandbox=$(( (lines_sandbox - centroid) * (lines_sandbox - centroid) ))
    local dist_rdpath=$(( (lines_rdpath - centroid) * (lines_rdpath - centroid) ))

    # Select base (closest to centroid = transformation center X)
    if [[ $dist_git -le $dist_sandbox && $dist_git -le $dist_rdpath ]]; then
        echo "[triangulation] Using git as base (distance: $dist_git)"
        diff3 -m "$sandbox_file" "$git_file" "$rdpath_file" > merged_result
    elif [[ $dist_sandbox -le $dist_git && $dist_sandbox -le $dist_rdpath ]]; then
        echo "[triangulation] Using sandbox as base (distance: $dist_sandbox)"
        diff3 -m "$git_file" "$sandbox_file" "$rdpath_file" > merged_result
    else
        echo "[triangulation] Using RDPATH as base (distance: $dist_rdpath)"
        diff3 -m "$git_file" "$rdpath_file" "$sandbox_file" > merged_result
    fi

    # Return success/conflict count
    local conflicts=$(grep -c "^<<<<<" merged_result || echo 0)
    echo "[triangulation] Resolved with $conflicts remaining conflicts"
    return $conflicts
}
```

---

## 📦 Tarball Proof Stacking

### Incremental Delta Architecture

Each merge transition creates a **proof tarball** capturing the transformation:

```
state_{SOURCE}_{PASS_FROM}_to_{PASS_TO}_{TIMESTAMP}.tar.gz
```

**Example sequence**:
```
state_git_001_to_002_20251109_120000.tar.gz       # Foundation layer
state_sandbox_002_to_003_20251109_130000.tar.gz   # Incremental delta
state_rdpath_003_to_004_20251109_140000.tar.gz    # Incremental delta
```

### Proof Manifest Format

Each tarball contains a `transition_manifest.txt`:

```yaml
META-TRANSITION:
  FROM_PASS: 2
  TO_PASS: 3
  TIMESTAMP: 2025-11-09T12:00:00Z
  SOURCE: sandbox

  # Statistics
  FILES_CHANGED: 7
  FILES_ADDED: 3
  FILES_REMOVED: 1
  LINES_ADDED: 142
  LINES_REMOVED: 38

  # Operation metadata
  OPERATION: three-way-merge
  CONFLICT_COUNT_3WAY: 2
  CONFLICT_COUNT_2WAY: 5
  TRIANGULATION_USED: true

  # Relationship
  PARENT_TARBALL: state_git_001_to_002_20251109_120000.tar.gz
  MERGE_PATH: git→sandbox→rdpath

  # Proof signature
  STATE_CHECKSUM_BEFORE: sha256:abc123...
  STATE_CHECKSUM_AFTER: sha256:def456...
```

### Reconstruction Algorithm

To reconstruct state at PASS=N:

```bash
reconstruct_state() {
    local target_pass="$1"
    local work_dir="$2"

    # Find foundation tarball (PASS 1→2)
    local foundation=$(find . -name "state_*_001_to_002_*.tar.gz" | head -1)

    echo "[reconstruct] Extracting foundation: $foundation"
    tar -xzf "$foundation" -C "$work_dir"

    # Apply each incremental delta in sequence
    for pass in $(seq 2 $((target_pass - 1))); do
        local delta=$(find . -name "state_*_${pass}_to_$((pass+1))_*.tar.gz" | head -1)

        if [[ -n "$delta" ]]; then
            echo "[reconstruct] Applying delta $pass→$((pass+1)): $delta"
            tar -xzf "$delta" -C "$work_dir"
        else
            echo "[error] Missing delta for PASS $pass→$((pass+1))"
            return 1
        fi
    done

    # Verify checksum
    local expected_checksum=$(tar -xzf "$delta" transition_manifest.txt -O | \
        grep "STATE_CHECKSUM_AFTER:" | cut -d: -f3-)
    local actual_checksum=$(find "$work_dir" -type f -exec sha256sum {} \; | \
        sort | sha256sum | awk '{print $1}')

    if [[ "$expected_checksum" == "$actual_checksum" ]]; then
        echo "[reconstruct] ✓ Checksum verified"
        return 0
    else
        echo "[error] Checksum mismatch!"
        return 1
    fi
}
```

---

## 🔬 Permutation Theory (Emerging)

### Merge Path Space

For 3 sources, there are **3! = 6** possible merge orders:

| Path | Order | Expected Characteristics |
|------|-------|-------------------------|
| 1 | Git → Sandbox → RDPATH | **Recommended**: Preserves history, progressive integration |
| 2 | Git → RDPATH → Sandbox | Conservative: Validates candidates before work-in-progress |
| 3 | Sandbox → Git → RDPATH | Risky: May lose uncommitted work |
| 4 | Sandbox → RDPATH → Git | Exploratory: Prioritizes experimental changes |
| 5 | RDPATH → Git → Sandbox | Mediation-first: Bridge before integration |
| 6 | RDPATH → Sandbox → Git | Reverse: Backport from candidates |

### Statistics Collection

For each merge session, track:

```yaml
MERGE_SESSION_STATS:
  session_id: "session-myproject-20251109"
  merge_path: "git→sandbox→rdpath"

  conflicts:
    three_way: 7
    two_way: 12
    auto_resolved: 18
    manual_required: 1

  performance:
    total_time: 342  # seconds
    triangulation_time: 89
    file_count: 156

  quality:
    final_checksum: "sha256:abc123..."
    test_pass_rate: 0.96
    code_coverage: 0.89
```

### Theory Emergence

After collecting data from **N sessions**, analyze patterns:

1. **Conflict Correlation**:
   ```python
   correlation(merge_path, conflict_count) → pattern_matrix
   ```

2. **Optimal Path Discovery**:
   ```python
   best_path = argmin(lambda path: avg_conflicts(path) * avg_time(path))
   ```

3. **Context-Dependent Recommendations**:
   ```python
   if file_count > 1000:
       recommend("git→rdpath→sandbox")  # Validate candidates first
   elif conflict_history > threshold:
       recommend("rdpath→git→sandbox")  # Mediation-first
   else:
       recommend("git→sandbox→rdpath")  # Standard path
   ```

---

## 🎯 Integration with owns.3src

### PASS Tracking Coordination

```bash
# Before merge
current_pass=$(grep "PASS_LINEAR=" "$RDPATH/CORE/owns.3src" | cut -d= -f2)

# Execute merge
execute_three_way_merge

# After successful merge
new_pass=$((current_pass + 1))

# Update owns.3src
sed -i "s/PASS_LINEAR=$current_pass/PASS_LINEAR=$new_pass/" \
    "$RDPATH/CORE/owns.3src"

# Create transition proof
create_transition_proof "$current_pass" "$new_pass" "three-way-merge"
```

### Machine State Integration

The owns.3src **machine()** function provides 9 states that map to merge phases:

| owns.3src State | Merge Phase | Description |
|-----------------|-------------|-------------|
| pile | Pre-merge | Collecting sources |
| positive | Phase D | Disk collection |
| ground | Phase C | Cone selection |
| shortcut | Phase P | Pliage folding |
| negative | Phase R | Roulement execution |
| GROUND | Post-merge | Result verification |

---

## 📚 Command-Line Interface

### New Flags for Three-Way Topology

```bash
# Three-way conflict mode
--three-way                     Enable three-way merge detection
--rdpath-candidate=<path>       Specify RDPATH candidate directory
--triangulation-method=<type>   Choose: geometric (default), simple, manual

# DCPR phase control
--dcpr-phase=<D|C|P|R>         Run specific DCPR phase only
--dcpr-status                   Show current DCPR phase

# Tarball proof management
--create-proof                  Generate transition proof tarball
--reconstruct=<PASS>           Reconstruct state from proof stack
--verify-proof=<tarball>       Verify proof tarball integrity

# Permutation analysis
--merge-path=<path>            Force specific merge order (e.g., "git,sandbox,rdpath")
--analyze-paths                Compare all 6 permutation paths
--recommend-path               Get AI recommendation based on context
```

### Example Usage

```bash
# Standard three-way merge
SESSION_NAME=myproject \
RDPATH=/var/www/3src/src/vendor/4liod \
./sbmerge.sh --three-way archive.tar.gz

# Specific merge path with proof
./sbmerge.sh \
    --three-way \
    --merge-path=git,rdpath,sandbox \
    --create-proof \
    archive.tar.gz

# Reconstruct historical state
./sbmerge.sh --reconstruct=5

# Analyze all permutations
./sbmerge.sh --analyze-paths
```

---

## 🧪 Testing Strategy

### Test Case 1: Pure Three-Way Conflict
```bash
# Setup: Same file, three different versions
echo "Version A" > git/file.txt
echo "Version B" > sandbox/file.txt
echo "Version C" > rdpath/file.txt

# Execute triangulation
triangulate_merge git/file.txt sandbox/file.txt rdpath/file.txt

# Expected: Selects version closest to centroid
# Likely: Version B (sandbox) as it's the "middle" evolution
```

### Test Case 2: DCPR Phase Progression
```bash
# Monitor phase transitions
./sbmerge.sh --dcpr-status archive.tar.gz

# Expected output:
# [DCPR:D] Collecting sources... ✓
# [DCPR:C] Selecting candidates... ✓
# [DCPR:P] Creating manifest... ✓
# [DCPR:R] Executing merge... ✓
```

### Test Case 3: Tarball Reconstruction
```bash
# Create sequence of transitions
for i in {1..5}; do
    modify_files
    ./sbmerge.sh --create-proof
done

# Reconstruct PASS=3
./sbmerge.sh --reconstruct=3

# Verify matches expected state
diff -r /tmp/reconstructed /expected/pass_3_state
```

---

## 📖 References

### Theoretical Foundation
- `/var/www/3src/src/vendor/4liod/SPOKES/.../DCPR_STACK_SPECIFICATION.md`
- `/var/www/3src/src/vendor/4liod/SPOKES/.../TRIANGLE_THEORY_SYNTHESIS.md`
- `/var/www/3src/src/vendor/4liod/smcompress.sh` (DCPR implementation)

### Implementation Files
- `/var/www/3src/src/vendor/4liod/CORE/owns.3src` (PASS tracking)
- `/var/www/3src/src/vendor/4liod/scripts/sbmerge.sh` (main script)
- `/var/www/3src/src/vendor/4liod/3src~` (RDPATH environment)

---

## ✅ Success Criteria

1. **Three-way conflicts detected** with 100% accuracy (pattern 111)
2. **Triangulation selects optimal base** (minimizes remaining conflicts)
3. **DCPR phases execute** in correct sequence (D→C→P→R)
4. **Tarball proofs** successfully reconstruct any historical PASS
5. **Permutation analysis** discovers optimal merge path after N sessions
6. **owns.3src integration** maintains PASS consistency
7. **Backward compatibility** preserved for existing two-way merges

---

**Documentation Version:** 1.0
**Status:** Complete theoretical framework
**Next Step:** Code implementation in sbmerge.sh

> *"The diamond has four faces, but only one optimal path through its center."* — Triangle Theory Axiom 7
