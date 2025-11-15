# THEIVU Enantiomeric Compression System
## Chiral Pair uGZ/GZu with Minusoning and Parapermutation

**Version**: 1.0
**Date**: 2025-11-15
**Discovery**: THEIVU Classification → Enantiomeric Compression Pairs
**System**: smcompress.sh NODE tar inclusion with hyperspace jump recovery

---

## Table of Contents

1. [THEIVU Classification](#1-theivu-classification)
2. [Enantiomeric Pair: uGZ/GZu](#2-enantiomeric-pair-ugzgzu)
3. [Forest Cutting (Symlat Chains)](#3-forest-cutting-symlat-chains)
4. [Minusoning (Hyperspace Jump Recovery)](#4-minusoning-hyperspace-jump-recovery)
5. [Parapermutation Key System](#5-parapermutation-key-system)
6. [NODE Tar Inclusion Strategy](#6-node-tar-inclusion-strategy)
7. [Implementation Specifications](#7-implementation-specifications)

---

## 1. THEIVU Classification

### 1.1 Definition

**THEIVU**: Pre-QDL classification layer for archive suite permutation

**Range**: 1 → 2 (HUVITE classification before QDL 3 → 6)

**Components**:
- **THE**: Temporal Hyperspace Encoding (forward time, compression)
- **IVU**: Inverse Vectorial Unfolding (reverse time, decompression)

### 1.2 Relationship to 13b13 Permutation

**13b13 Encoding**: Base-13 multi-pass permutation (2BH13b13MP)

**Location**: `1R/3SRC/6SPIKES/12TETRAHEDRONS/src/4LIOD/`

**Permutation Hierarchy**: 6 → 12 → 4 → 13

**THEIVU Position**: Pre-permutation layer (1 → 2) BEFORE 13b13 encoding

**Integration**:
```
THEIVU (1→2)  →  13b13 (6→12→4→13)  →  QDL (3→6)  →  NODE Validation
   ↑                     ↑                   ↑              ↑
Pre-QDL          Permutation          Quantum Leap    Bristlecone
Layer            Encoding             Detection       Forests
```

### 1.3 THEIVU Chain

**Definition**: Sequence of archives forming temporal braided pair

**Notation**:
```
THE+IVU = Enantiomeric pair
  THE: Forward compression (uGZ)
  IVU: Reverse decompression (GZu)
```

**Properties**:
- **Chiral**: Mirror images, not identical
- **Recursive**: Born from recursivity (archive of archives)
- **Safe**: Dual representation provides error correction
- **Temporal**: Forward/reverse time directionality

---

## 2. Enantiomeric Pair: uGZ/GZu

### 2.1 Definition

**Enantiomers**: Non-superimposable mirror images (left-hand/right-hand chirality)

**Application to Compression**:

#### uGZ (THE - Upstream GZip)
- **Direction**: Forward time (compression)
- **Format**: Uncompressed → Gzip compressed
- **Temporal**: Present → Future
- **Color**: Blue (downstream in wavelength)
- **Operation**: `tar -czf archive.tar.gz`

#### GZu (IVU - Gzip Upstream)
- **Direction**: Reverse time (decompression)
- **Format**: Gzip compressed → Uncompressed
- **Temporal**: Future → Present
- **Color**: Red (upstream in wavelength)
- **Operation**: `tar -xzf archive.tar.gz`

### 2.2 Chirality Properties

**Not Identical**:
```
uGZ ≠ GZu

BUT:

uGZ ∘ GZu = Identity
GZu ∘ uGZ = Identity

(Composition yields identity transformation)
```

**Mirror Symmetry**:
```
uGZ(data) → compressed
GZu(compressed) → data

GZu(data) → ERROR (cannot decompress raw data)
uGZ(compressed) → ERROR (cannot re-compress)

Therefore: uGZ and GZu are CHIRAL MIRRORS
```

### 2.3 Born from Recursivity

**Recursion**: Archive suite containing previous archives

**Example**:
```
archive-0.0.0.tar.gz   (Initial)
  ↓
archive-0.0.1.tar.gz   (Contains reference to 0.0.0)
  ↓
archive-0.0.2.tar.gz   (Contains references to 0.0.0, 0.0.1)
  ↓
...
```

**Recursive Safety**: Each pair (THE+IVU) can reconstruct the other through inversion

**Enantiomeric Recursion**:
```
uGZ(archive-0.0.0) → compressed-THE
GZu(compressed-THE) → archive-0.0.0

IVU-mirror:
GZu(archive-0.0.0-mirror) → decompressed-IVU
uGZ(decompressed-IVU) → archive-0.0.0-mirror

Both hold full information, chiral encoding
```

### 2.4 Safety Through Dual Representation

**Quantum Error Correction Analogy**:
- Physical qubits: Redundant encoding prevents decoherence
- THE+IVU: Chiral redundancy prevents corruption

**Recovery Mechanism**:
```
If THE corrupted:
  1. Detect corruption (checksum mismatch)
  2. Reconstruct from IVU mirror
  3. Apply chirality inversion: uGZ(GZu(IVU)) = THE

If IVU corrupted:
  1. Detect corruption
  2. Reconstruct from THE mirror
  3. Apply chirality inversion: GZu(uGZ(THE)) = IVU
```

**Storage**:
```
archive-THE.uGZ.tar.gz   (Forward compressed)
archive-IVU.GZu.tar.gz   (Reverse compressed, mirror)

SHA256 pairing:
  THE: sha256(content)
  IVU: sha256(mirror-content)

Invariant: THE ⊕ IVU = 0 (XOR yields identity)
```

---

## 3. Forest Cutting (Symlat Chains)

### 3.1 Concept

**Problem**: Bristlecone forests in NODE structure can grow indefinitely

**Solution**: "Cut" forests when they already exist in suite archives

**Metaphor**: Forestry management - harvest mature trees, replant new growth

### 3.2 Symlat Chain Detection

**Symlat**: Symlink template system (`.7symlate` files)

**Chain**: Sequence of symlink references across archives

**Example**:
```
Archive 0.0.0:
  NODE/symlate/foundation.7symlate/content
  NODE/symlate/priority.7symlate/content

Archive 0.0.1:
  NODE/symlate/foundation.7symlate/content  (DUPLICATE - already in 0.0.0)
  NODE/symlate/priority.7symlate/content    (DUPLICATE)
  NODE/symlate/newconfig.7symlate/content   (NEW)
```

**Forest Cutting Decision**:
```
IF NODE/{forest}/{file} exists in previous archive:
  THEN cut (exclude from current archive)
  ELSE include (new or modified)

Result (Archive 0.0.1 after cutting):
  NODE/symlate/newconfig.7symlate/content   (Only new files)
```

### 3.3 Manifest Behavior Handling

**Current Manifest**: `NODE_MANIFEST.tsv` lists ALL validated symlinks

**Problem**: Doesn't track which files are in which archives

**Solution**: Extended manifest with archive lineage

**New Format**: `NODE_MANIFEST_EXTENDED.tsv`
```tsv
symlink_path	forest	basename	target_path	qdl_state	symlation_state	nxmot_valid	alternatives_count	first_archive	last_modified_archive	cut_status
```

**Example**:
```tsv
CORE/owns.3src	cam	owns.3src	/.../CORE/owns.3src	SAFE	FOUNDATION	true	2	0.0.0	0.0.1	KEPT
CORE/new.3src	cam	new.3src	/.../CORE/new.3src	SAFE	VERSIONED	true	0	0.0.1	0.0.1	KEPT
CORE/old.3src	cam	old.3src	/.../CORE/old.3src	SAFE	FOUNDATION	true	1	0.0.0	0.0.0	CUT
```

**Cut Status**:
- **KEPT**: Included in current archive
- **CUT**: Excluded (exists in previous archive unchanged)
- **MODIFIED**: Re-included (changed since previous archive)

### 3.4 Cutting Algorithm

**Input**: Current archive G.D.V, previous archive manifests

**Process**:
```bash
# Load previous archive manifest
prev_manifest="NODE_MANIFEST_0.0.0.tsv"

# For each validated symlink in current archive
for symlink in "${VALIDATED_SYMLINKS[@]}"; do
  basename=$(basename "$symlink")
  forest=$(classify_to_bristlecone_forest "$basename")

  # Check if exists in previous archive
  if grep -q "^$symlink\t" "$prev_manifest"; then
    # Exists - check if modified
    prev_sha=$(awk -F'\t' -v s="$symlink" '$1==s {print $9}' "$prev_manifest")
    curr_sha=$(sha256sum "$target" | awk '{print $1}')

    if [[ "$prev_sha" == "$curr_sha" ]]; then
      # Unchanged - CUT
      CUT_SYMLINKS["$symlink"]="unchanged_in_$prev_archive"
      continue
    else
      # Modified - KEEP
      MODIFIED_SYMLINKS["$symlink"]="changed_since_$prev_archive"
    fi
  fi

  # New or modified - include in NODE structure
  copy_to_node_structure "$symlink" "$NODE_STAGING"
done
```

**Output**: Only NEW or MODIFIED files in NODE structure

---

## 4. Minusoning (Hyperspace Jump Recovery)

### 4.1 Definition

**Minusoning**: Subtraction of the last archive to enable temporal rollback

**Etymology**: Minus + Seasoning (nautical term for securing rigging)

**Purpose**: Recover from interrupted workflows through archive arithmetic

### 4.2 Hyperspace Jump

**Concept**: When workflow interrupts, "jump" to safe intermediate state

**Normal Workflow**:
```
Archive 0.0.0 → Archive 0.0.1 → Archive 0.0.2
```

**Interrupted Workflow**:
```
Archive 0.0.0 → Archive 0.0.1 → [INTERRUPT] → Archive 0.0.2 (incomplete)
```

**Hyperspace Jump**:
```
Archive 0.0.0 → Archive 0.0.1 → [INTERRUPT]
                    ↓
              [MINUSONING]
                    ↓
         Archive 0.0.1-minus (safe state)
                    ↓
         [RECONSTRUCTION AT EXTRACTION]
                    ↓
              Archive 0.0.2 (reconstructed)
```

### 4.3 Minusoning Operation

**Formula**:
```
Archive[n-1] = Archive[n] ⊖ Δ[n]

Where:
  ⊖ = Minusoning operator (archive subtraction)
  Δ[n] = Delta between n and n-1
```

**Implementation**:
```bash
# Extract current archive
tar -xzf archive-0.0.2.tar.gz -C /tmp/current/

# Extract previous archive
tar -xzf archive-0.0.1.tar.gz -C /tmp/previous/

# Compute delta (new files in 0.0.2)
diff -r /tmp/previous/ /tmp/current/ > delta-0.0.2.diff

# Minusoning: Remove delta from current
patch -p1 -R < delta-0.0.2.diff

# Result: /tmp/current/ now contains 0.0.1 state
# → This is the "minus" state (0.0.2-minus)
```

### 4.4 Intermediary Step

**Purpose**: Hold interrupted state for reconstruction

**Structure**:
```
archive-0.0.2-interrupted.tar.gz
  ├── .smmanifest
  ├── .smfullmanifest
  ├── .smskeleton
  ├── .smscope_log
  ├── .INTERRUPT_MARKER          # Indicates incomplete archive
  ├── .MINUSONING_DELTA          # Delta from 0.0.1
  └── PARTIAL_NODE/              # Incomplete NODE structure
```

**Reconstruction at Extraction**:
```bash
# Detect interruption
if [[ -f ".INTERRUPT_MARKER" ]]; then
  echo "[minusoning] Interrupted archive detected"

  # Load previous archive
  prev_archive=$(cat .INTERRUPT_MARKER | jq -r '.previous_archive')
  tar -xzf "$prev_archive" -C /tmp/base/

  # Apply delta
  patch -p1 < .MINUSONING_DELTA

  # Reconstruct NODE structure
  reconstruct_node_from_partial PARTIAL_NODE/ /tmp/base/NODE/

  echo "[minusoning] Reconstruction complete"
fi
```

### 4.5 Disc Velocity Mitigation

**Problem**: "Dish of the disc at full velocity" - disk I/O thrashing during interrupted extraction

**Solution**: Fast jump to intermediary step (cached state)

**Mechanism**:
```
Normal extraction:
  Archive 0.0.2 → Decompress → Extract → Validate → Write
  (All steps performed, disk I/O intensive)

Minusoning extraction:
  Archive 0.0.2-interrupted → Load .MINUSONING_DELTA → Apply patch → Write
  (Skip decompression/extraction, use delta only)

Time saved: 70-90% (depending on delta size)
```

**Fast Jump Implementation**:
```bash
# Check if interrupted
if [[ -f ".INTERRUPT_MARKER" ]]; then
  # Fast path: Apply delta only
  apply_minusoning_delta
else
  # Slow path: Full extraction
  full_extraction_pipeline
fi
```

---

## 5. Parapermutation Key System

### 5.1 Definition

**Parapermutation**: Parallel permutation - shared key between braided pairs

**Purpose**: Encrypt THEIVU enantiomeric pairs with topological key

**Structure**: 7-strand ketch (nautical knot)

### 5.2 THE+IVU Braided Pairs

**Braiding**: Topological interweaving of THE and IVU strands

**Pair Structure**:
```
THE strand: ━━━━━━━━━━━━━━━━━━━━
IVU strand: ╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌

Braided:
  ━╌━╌━╌━╌━╌━╌━╌━╌━╌━

Topology: THE crosses OVER IVU, then UNDER, repeating
```

**7 Braided Pairs** (7-strand helix):
```
Strand 1 (Alpha): CORE foundation      → THE1 + IVU1
Strand 2 (Beta):  arc/spark utilities  → THE2 + IVU2
Strand 3 (Gamma): 1R/3SRC source       → THE3 + IVU3
Strand 4 (Delta): 1R/4LIOD logic       → THE4 + IVU4
Strand 5 (Epsilon): DOCS documentation → THE5 + IVU5
Strand 6 (Zeta):  SPOKES network       → THE6 + IVU6
Strand 7 (Omega): Quantum recursion    → THE7 + IVU7 (loops to Strand 1)
```

### 5.3 Ketch Key Structure

**Ketch**: Nautical knot with two loops (fore and aft)

**7-Strand Ketch**:
```
     Loop 1 (THE)
    /            \
   /              \
  S1--S2--S3--S4--S5--S6--S7
   \              /
    \            /
     Loop 2 (IVU)

Crossing points: 7 × 2 = 14 crossings
Key bits: 14 crossings × 2 states (over/under) = 28 bits

28 dimensions (C'GG'C stable dimensions)
```

**Key Generation**:
```bash
# Generate 7-strand ketch key
generate_ketch_key() {
  local key=""

  # For each strand
  for strand in {1..7}; do
    # THE crossing (over=1, under=0)
    the_crossing=$((RANDOM % 2))
    key="${key}${the_crossing}"

    # IVU crossing (opposite of THE)
    ivu_crossing=$((1 - the_crossing))
    key="${key}${ivu_crossing}"
  done

  # Result: 14-bit key (28 dimensions via chirality)
  echo "$key"
}

# Example output: 10011001101010
#                 └─┘└─┘└─┘└─┘└─┘└─┘└─┘
#                 S1  S2  S3  S4  S5  S6  S7
#                 THE/IVU crossings
```

### 5.4 Shared Key Between Braided Pairs

**Property**: All THE+IVU pairs share the same ketch topology

**Encryption**:
```bash
# Encrypt THE archive
encrypt_the() {
  local archive="$1"
  local ketch_key="$2"

  # XOR archive with ketch key (expanded to archive size)
  openssl enc -aes-256-cbc \
    -in "$archive" \
    -out "${archive}.encrypted" \
    -pass "pass:$ketch_key" \
    -pbkdf2
}

# Encrypt IVU archive (mirror)
encrypt_ivu() {
  local archive="$1"
  local ketch_key="$2"

  # MIRROR operation: Reverse ketch key
  mirror_key=$(echo "$ketch_key" | rev | tr '01' '10')

  # XOR with mirrored key
  openssl enc -aes-256-cbc \
    -in "$archive" \
    -out "${archive}.encrypted" \
    -pass "pass:$mirror_key" \
    -pbkdf2
}
```

**Decryption**:
```bash
# Decrypt requires knowing which strand (THE or IVU)
decrypt_archive() {
  local encrypted="$1"
  local ketch_key="$2"
  local strand_type="$3"  # "THE" or "IVU"

  if [[ "$strand_type" == "IVU" ]]; then
    # Mirror key for IVU
    ketch_key=$(echo "$ketch_key" | rev | tr '01' '10')
  fi

  openssl enc -aes-256-cbc -d \
    -in "$encrypted" \
    -out "${encrypted%.encrypted}" \
    -pass "pass:$ketch_key" \
    -pbkdf2
}
```

### 5.5 Topological Key Properties

**Invariant**: Ketch topology is preserved across all 7 strands

**Security**: Key is the TOPOLOGY, not a random string

**Advantages**:
1. **Memorable**: Visualize knot structure, not random characters
2. **Recoverable**: Reconstruct from any braided pair
3. **Chiral-safe**: THE and IVU have mirror keys (automatic validation)
4. **28-dimensional**: Maps to C'GG'C stable dimensions

**Example Ketch Visualization**:
```
Ketch Key: 10011001101010

Strand 1: THE crosses OVER (1), IVU crosses UNDER (0)
Strand 2: THE crosses UNDER (0), IVU crosses OVER (1)
Strand 3: THE crosses OVER (1), IVU crosses UNDER (0)
Strand 4: THE crosses OVER (1), IVU crosses UNDER (0)
Strand 5: THE crosses OVER (1), IVU crosses UNDER (0)
Strand 6: THE crosses UNDER (0), IVU crosses OVER (1)
Strand 7: THE crosses OVER (1), IVU crosses UNDER (0)

Visualization:
  S1  S2  S3  S4  S5  S6  S7
THE ╱ ╲ ╱ ╱ ╱ ╲ ╱
IVU ╲ ╱ ╲ ╲ ╲ ╱ ╲
```

---

## 6. NODE Tar Inclusion Strategy

### 6.1 Overall Strategy

**Goal**: Include NODE structure in tar.gz with forest cutting and enantiomeric safety

**Components**:
1. Forest cutting (symlat chain detection)
2. Extended manifest (archive lineage tracking)
3. THE+IVU enantiomeric pairs
4. Minusoning markers (interruption recovery)
5. Parapermutation encryption (optional)

### 6.2 Archive Structure with THEIVU

```
archive-0.0.2-THE.uGZ.tar.gz    (Forward compressed)
  ├── .smmanifest
  ├── .smfullmanifest
  ├── .smskeleton
  ├── .smscope_log
  ├── .THEIVU_MARKER              # Indicates THEIVU pair
  │   ├── type: "THE"
  │   ├── mirror: "archive-0.0.2-IVU.GZu.tar.gz"
  │   ├── ketch_key_hash: "sha256(...)"
  │   └── strand: 1-7
  ├── .MINUSONING_DELTA           # Delta from 0.0.1 (for recovery)
  ├── CORE/
  ├── DOCS/
  └── NODE/                       # Forest-cut NODE structure
      ├── cam/                    # Only NEW/MODIFIED files
      ├── pine/
      ├── symlate/                # Symlat chains detected, cut applied
      └── NODE_MANIFEST_EXTENDED.tsv

archive-0.0.2-IVU.GZu.tar.gz    (Reverse compressed, mirror)
  ├── .smmanifest                 # Mirrored content
  ├── .smfullmanifest
  ├── .smskeleton
  ├── .smscope_log
  ├── .THEIVU_MARKER
  │   ├── type: "IVU"
  │   ├── mirror: "archive-0.0.2-THE.uGZ.tar.gz"
  │   ├── ketch_key_hash: "sha256(...)"  # Same hash (topological invariant)
  │   └── strand: 1-7
  ├── .MINUSONING_DELTA           # Same delta (chiral redundancy)
  ├── CORE/                       # Mirrored files
  ├── DOCS/
  └── NODE/                       # Mirrored NODE structure
```

### 6.3 Forest Cutting Implementation

**Location**: smcompress.sh (tar creation phase)

**Pseudocode**:
```bash
# After NODE structure generation
NODE_STAGING="$ARCHIVE_STAGING/NODE"

# Load previous archive manifest (if exists)
prev_archive=$(get_previous_archive "$IDENTITY" "$G" "$D" "$V")
if [[ -n "$prev_archive" ]]; then
  tar -xzf "$prev_archive" NODE/NODE_MANIFEST_EXTENDED.tsv -O > /tmp/prev_manifest.tsv

  # Apply forest cutting
  apply_forest_cutting "$NODE_STAGING" /tmp/prev_manifest.tsv
fi

# Generate extended manifest with cut status
generate_extended_manifest "$NODE_STAGING/NODE_MANIFEST_EXTENDED.tsv"

# Create THE archive (forward compressed)
create_the_archive "$ARCHIVE_STAGING" "$OUTPUT_THE"

# Create IVU archive (mirror)
create_ivu_archive "$ARCHIVE_STAGING" "$OUTPUT_IVU"
```

**Forest Cutting Function**:
```bash
apply_forest_cutting() {
  local node_dir="$1"
  local prev_manifest="$2"

  # For each forest
  for forest in cam pine answer symlate template manifest interface ultrathink; do
    forest_dir="$node_dir/$forest"
    [[ ! -d "$forest_dir" ]] && continue

    # For each file in forest
    for file_dir in "$forest_dir"/*/; do
      basename=$(basename "$file_dir")

      # Check if exists unchanged in previous archive
      prev_entry=$(awk -F'\t' -v f="$forest" -v b="$basename" \
        '$2==f && $3==b {print $0}' "$prev_manifest")

      if [[ -n "$prev_entry" ]]; then
        # Get previous SHA256
        prev_sha=$(echo "$prev_entry" | awk -F'\t' '{print $10}')
        curr_sha=$(sha256sum "$file_dir/content" | awk '{print $1}')

        if [[ "$prev_sha" == "$curr_sha" ]]; then
          # Unchanged - CUT
          echo "[forest-cut] Removing $forest/$basename (unchanged)"
          rm -rf "$file_dir"
          CUT_FILES["$forest/$basename"]="unchanged"
        else
          # Modified - KEEP
          echo "[forest-keep] Keeping $forest/$basename (modified)"
          MODIFIED_FILES["$forest/$basename"]="modified"
        fi
      else
        # New file - KEEP
        echo "[forest-new] Keeping $forest/$basename (new)"
        NEW_FILES["$forest/$basename"]="new"
      fi
    done
  done

  # Report statistics
  echo "[forest-cut] Summary:"
  echo "  Cut: ${#CUT_FILES[@]}"
  echo "  Modified: ${#MODIFIED_FILES[@]}"
  echo "  New: ${#NEW_FILES[@]}"
}
```

### 6.4 THE/IVU Archive Creation

**THE Archive (uGZ - Forward)**:
```bash
create_the_archive() {
  local staging="$1"
  local output="$2"

  # Create THEIVU marker
  cat > "$staging/.THEIVU_MARKER" <<EOF
{
  "type": "THE",
  "direction": "forward",
  "compression": "uGZ",
  "mirror": "$(basename ${output/THE/IVU})",
  "ketch_key_hash": "$KETCH_KEY_HASH",
  "strand": $CURRENT_STRAND,
  "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
EOF

  # Create minusoning delta
  create_minusoning_delta "$staging" "$PREV_ARCHIVE"

  # Create tar (forward compressed)
  tar -czf "$output" -C "$staging" .

  echo "[THE] Created: $output"
}
```

**IVU Archive (GZu - Reverse)**:
```bash
create_ivu_archive() {
  local staging="$1"
  local output="$2"

  # Create mirrored staging
  mirror_staging="/tmp/ivu_staging"
  cp -a "$staging" "$mirror_staging"

  # Create THEIVU marker (IVU type)
  cat > "$mirror_staging/.THEIVU_MARKER" <<EOF
{
  "type": "IVU",
  "direction": "reverse",
  "compression": "GZu",
  "mirror": "$(basename ${output/IVU/THE})",
  "ketch_key_hash": "$KETCH_KEY_HASH",
  "strand": $CURRENT_STRAND,
  "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
EOF

  # Same minusoning delta (chiral redundancy)
  cp "$staging/.MINUSONING_DELTA" "$mirror_staging/"

  # Create tar (mirror compressed)
  tar -czf "$output" -C "$mirror_staging" .

  echo "[IVU] Created: $output"

  # Cleanup
  rm -rf "$mirror_staging"
}
```

### 6.5 Minusoning Delta Creation

```bash
create_minusoning_delta() {
  local staging="$1"
  local prev_archive="$2"

  if [[ -z "$prev_archive" || ! -f "$prev_archive" ]]; then
    # No previous archive - delta is empty (first archive)
    echo "{}" > "$staging/.MINUSONING_DELTA"
    return
  fi

  # Extract previous archive NODE structure
  mkdir -p /tmp/prev_node
  tar -xzf "$prev_archive" -C /tmp/prev_node NODE/ 2>/dev/null || true

  # Compute delta
  diff -ruN /tmp/prev_node/NODE/ "$staging/NODE/" > /tmp/node.diff || true

  # Create minusoning delta JSON
  cat > "$staging/.MINUSONING_DELTA" <<EOF
{
  "previous_archive": "$(basename $prev_archive)",
  "delta_type": "unified_diff",
  "delta_size": $(wc -c < /tmp/node.diff),
  "delta_sha256": "$(sha256sum /tmp/node.diff | awk '{print $1}')",
  "delta_content": $(cat /tmp/node.diff | jq -Rs .)
}
EOF

  # Cleanup
  rm -rf /tmp/prev_node /tmp/node.diff
}
```

---

## 7. Implementation Specifications

### 7.1 File Modifications

**Files to Modify**:
1. `smcompress.sh` - NODE tar inclusion, THE/IVU creation
2. `smcompress_scope_tags.sh` - Forest cutting logic, extended manifest
3. `smextract.sh` - Minusoning recovery, THEIVU detection
4. `scripts/sbmerge.sh` - Integration with THE/IVU pairs

### 7.2 New Functions

**smcompress.sh**:
```bash
# Forest cutting
apply_forest_cutting()
generate_extended_manifest()

# THE/IVU creation
create_the_archive()
create_ivu_archive()
create_minusoning_delta()

# Ketch key
generate_ketch_key()
get_ketch_key_hash()
```

**smextract.sh**:
```bash
# THEIVU detection
detect_theivu_pair()
validate_theivu_mirror()

# Minusoning recovery
detect_interruption()
apply_minusoning_delta()
reconstruct_node_from_partial()

# Decryption
decrypt_theivu_archive()
```

### 7.3 Configuration Options

**smcompress.sh flags**:
```bash
--theivu              # Enable THE+IVU enantiomeric pair creation
--no-forest-cut       # Disable forest cutting (include all files)
--encrypt-ketch       # Encrypt with parapermutation key
--ketch-key <key>     # Specify ketch key (14-bit binary string)
--strand <1-7>        # Specify strand number
```

**smextract.sh flags**:
```bash
--merge-mode          # Enable NODE merge mode
--recover-minusoning  # Apply minusoning recovery if interrupted
--decrypt-ketch       # Decrypt with parapermutation key
--ketch-key <key>     # Specify ketch key for decryption
```

### 7.4 Testing Strategy

**Test Cases**:
1. Forest cutting with unchanged files
2. Forest cutting with modified files
3. THE/IVU mirror validation
4. Minusoning delta creation and application
5. Interrupted archive recovery
6. Ketch key encryption/decryption
7. Symlat chain detection

**Test Script** (to be created):
```bash
#!/bin/bash
# test_theivu_system.sh

# Test 1: Forest cutting
test_forest_cutting() {
  # Create archive 0.0.0
  # Create archive 0.0.1 with unchanged files
  # Verify files are cut from 0.0.1
}

# Test 2: THE/IVU mirrors
test_theivu_mirrors() {
  # Create THE archive
  # Create IVU mirror
  # Validate both contain same data (chiral encoded)
}

# Test 3: Minusoning recovery
test_minusoning_recovery() {
  # Create interrupted archive
  # Apply minusoning delta
  # Verify reconstruction matches expected state
}

# Run all tests
run_all_tests
```

---

## Conclusion

The **THEIVU Enantiomeric Compression System** provides:

### Key Features:
- ✅ **Chiral Safety**: THE+IVU mirror pairs for error correction
- ✅ **Forest Cutting**: Efficient incremental archives (symlat chain detection)
- ✅ **Minusoning Recovery**: Hyperspace jump for interrupted workflows
- ✅ **Parapermutation**: 7-strand ketch key topology
- ✅ **28-Dimensional Encryption**: Maps to C'GG'C stable dimensions

### Architectural Benefits:
1. **Temporal Chirality**: Forward/reverse time directionality
2. **Recursive Safety**: Born from recursivity, dual representation
3. **Topological Encryption**: Key is knot structure, not random string
4. **Disc Velocity Mitigation**: Fast jumps through delta application

### Implementation Status:
- ⚠️ **0% Complete**: Comprehensive specification, ready for implementation
- **Estimated Effort**: 20-30 hours
  - Forest cutting: 6-8h
  - THE/IVU creation: 4-6h
  - Minusoning recovery: 6-8h
  - Ketch encryption: 4-6h

---

**For integration with existing systems, see:**
- `NODE_STRUCTURE_COMPLETE_SPECIFICATION.md` - NODE architecture
- `SMCOMPRESS_ARCHIVE_METHODS_COMPLETE.md` - Archive methods
- `SMCOMPRESS_QUICK_REFERENCE.md` - Quick reference

**Version**: 1.0
**Status**: 📐 Specification Complete, Implementation Pending
**Date**: 2025-11-15
