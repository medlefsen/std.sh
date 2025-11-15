# THEIVU Implementation Roadmap
## Step-by-Step Implementation Guide for Enantiomeric Compression System

**Version**: 1.0
**Date**: 2025-11-15
**Estimated Effort**: 20-30 hours
**Priority**: High (Enables forest cutting, minusoning, parapermutation)

---

## Table of Contents

1. [Implementation Overview](#1-implementation-overview)
2. [Phase 1: Forest Cutting (6-8 hours)](#2-phase-1-forest-cutting)
3. [Phase 2: THE/IVU Creation (4-6 hours)](#3-phase-2-theivu-creation)
4. [Phase 3: Minusoning Recovery (6-8 hours)](#4-phase-3-minusoning-recovery)
5. [Phase 4: Parapermutation Encryption (4-6 hours)](#5-phase-4-parapermutation-encryption)
6. [Testing Strategy](#6-testing-strategy)
7. [Deployment Plan](#7-deployment-plan)

---

## 1. Implementation Overview

### 1.1 Current State

**Existing** (90% Complete):
- ✅ NODE structure generation (`smcompress_scope_tags.sh:916-1025`)
- ✅ Validation pipeline (QDL → Symlation → NxMOT → C'GG'C)
- ✅ Bristlecone forest classification
- ✅ Collision alternative detection
- ✅ Manifest generation

**Missing** (10% Pending):
- ❌ Forest cutting logic
- ❌ THE/IVU archive creation
- ❌ Minusoning delta generation
- ❌ Recovery extraction mode
- ❌ Parapermutation key system

### 1.2 Dependencies

```
smcompress.sh              (Main archive creation)
  ↓ calls
smcompress_scope_tags.sh   (NODE structure generation)
  ↓ generates
NODE/                      (Forest-organized symlinks)
  ↓ included in
archive.tar.gz             (Final archive)

NEW FLOW:
smcompress.sh              (Enhanced with THEIVU)
  ↓ calls
smcompress_scope_tags.sh   (Enhanced with forest cutting)
  ↓ generates
NODE/                      (Forest-cut structure)
  ↓ included in
archive-THE.uGZ.tar.gz     (Forward compressed)
archive-IVU.GZu.tar.gz     (Reverse mirror)
```

### 1.3 File Modifications Required

| File | Changes | Estimated Lines |
|------|---------|-----------------|
| `smcompress.sh` | THE/IVU creation, flags | +150 lines |
| `smcompress_scope_tags.sh` | Forest cutting, extended manifest | +200 lines |
| `smextract.sh` | Minusoning recovery, THEIVU detection | +250 lines |
| `smcompress_lib.sh` (new) | Ketch key functions | +100 lines |
| **Total** | | **+700 lines** |

---

## 2. Phase 1: Forest Cutting

**Goal**: Exclude unchanged files from NODE structure (incremental optimization)

**Estimated Effort**: 6-8 hours

### 2.1 Step 1: Extended Manifest Format

**File**: `smcompress_scope_tags.sh`

**Location**: After `generate_node_manifest()` (line 1025)

**New Function**: `generate_extended_manifest()`

```bash
# Generate extended NODE manifest with archive lineage
# Args:
#   $1 - Output manifest path
#   $2 - Previous archive G.D.V (optional)
generate_extended_manifest() {
  local output="$1"
  local prev_gdv="$2"

  # Header
  cat > "$output" <<-'EOF'
	symlink_path	forest	basename	target_path	qdl_state	symlation_state	nxmot_valid	alternatives_count	first_archive	last_modified_archive	cut_status	sha256_checksum
	EOF

  # For each validated symlink
  for symlink in "${VALIDATED_SYMLINKS[@]}"; do
    forest=$(classify_to_bristlecone_forest "$(basename "$symlink")")
    basename=$(basename "$symlink")
    target="${NODE_TARGETS[$symlink]}"

    # Get validation states
    qdl_state="${QDL_STATES[$symlink]:-UNKNOWN}"
    symlation_state="${SYMLATION_STATES[$symlink]:-UNKNOWN}"
    nxmot_valid="${NXMOT_VALID[$symlink]:-false}"
    alternatives_count="${#NODE_ALTERNATIVES[$symlink]}"

    # Compute SHA256
    sha256=$(sha256sum "$target" 2>/dev/null | awk '{print $1}' || echo "UNAVAILABLE")

    # Archive lineage
    first_archive="${FIRST_ARCHIVE[$symlink]:-$CURRENT_GDV}"
    last_modified="${LAST_MODIFIED_ARCHIVE[$symlink]:-$CURRENT_GDV}"
    cut_status="${CUT_STATUS[$symlink]:-KEPT}"

    # Write TSV line
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
      "$symlink" "$forest" "$basename" "$target" \
      "$qdl_state" "$symlation_state" "$nxmot_valid" "$alternatives_count" \
      "$first_archive" "$last_modified" "$cut_status" "$sha256" \
      >> "$output"
  done

  echo "[manifest] Extended manifest written: $output"
}
```

**New Global Arrays**:
```bash
declare -g -A FIRST_ARCHIVE=()        # Symlink → G.D.V first appeared
declare -g -A LAST_MODIFIED_ARCHIVE=()# Symlink → G.D.V last modified
declare -g -A CUT_STATUS=()           # Symlink → KEPT|CUT|MODIFIED
declare -g -A SHA256_CHECKSUMS=()     # Symlink → SHA256
```

### 2.2 Step 2: Previous Manifest Loading

**File**: `smcompress_scope_tags.sh`

**New Function**: `load_previous_manifest()`

```bash
# Load previous archive manifest for forest cutting
# Args:
#   $1 - Previous archive path
# Returns:
#   0 if loaded successfully, 1 otherwise
load_previous_manifest() {
  local prev_archive="$1"

  if [[ -z "$prev_archive" || ! -f "$prev_archive" ]]; then
    echo "[forest-cut] No previous archive found"
    return 1
  fi

  # Extract previous manifest
  local prev_manifest="/tmp/prev_manifest_$$.tsv"
  tar -xzf "$prev_archive" -O NODE/NODE_MANIFEST_EXTENDED.tsv > "$prev_manifest" 2>/dev/null

  if [[ ! -s "$prev_manifest" ]]; then
    echo "[forest-cut] No previous manifest found in archive"
    rm -f "$prev_manifest"
    return 1
  fi

  # Parse previous manifest (skip header)
  local line_num=0
  while IFS=$'\t' read -r symlink forest basename target qdl symlation nxmot alts first_arch last_mod cut_stat sha256; do
    ((line_num++))
    [[ $line_num -eq 1 ]] && continue  # Skip header

    # Store previous state
    PREV_SHA256["$symlink"]="$sha256"
    PREV_FIRST_ARCHIVE["$symlink"]="$first_arch"
    PREV_LAST_MODIFIED["$symlink"]="$last_mod"

  done < "$prev_manifest"

  rm -f "$prev_manifest"
  echo "[forest-cut] Loaded ${#PREV_SHA256[@]} entries from previous manifest"
  return 0
}

# New global arrays
declare -g -A PREV_SHA256=()
declare -g -A PREV_FIRST_ARCHIVE=()
declare -g -A PREV_LAST_MODIFIED=()
```

### 2.3 Step 3: Forest Cutting Logic

**File**: `smcompress_scope_tags.sh`

**New Function**: `apply_forest_cutting()`

```bash
# Apply forest cutting to NODE structure
# Removes unchanged files that exist in previous archive
# Args:
#   $1 - NODE staging directory
apply_forest_cutting() {
  local node_dir="$1"

  # Counters
  local cut_count=0
  local modified_count=0
  local new_count=0

  # For each validated symlink
  for symlink in "${VALIDATED_SYMLINKS[@]}"; do
    forest=$(classify_to_bristlecone_forest "$(basename "$symlink")")
    basename=$(basename "$symlink")
    target="${NODE_TARGETS[$symlink]}"

    # Check if exists in previous archive
    if [[ -n "${PREV_SHA256[$symlink]}" ]]; then
      # Exists - compute current SHA256
      curr_sha=$(sha256sum "$target" 2>/dev/null | awk '{print $1}')
      prev_sha="${PREV_SHA256[$symlink]}"

      if [[ "$curr_sha" == "$prev_sha" ]]; then
        # UNCHANGED - CUT from archive
        echo "[forest-cut] Cutting $forest/$basename (unchanged, SHA256=$curr_sha)"

        # Remove from NODE structure
        rm -rf "$node_dir/$forest/$basename"

        # Mark as CUT
        CUT_STATUS["$symlink"]="CUT"
        CUT_SYMLINKS["$symlink"]="unchanged_sha256_match"

        # Preserve lineage
        FIRST_ARCHIVE["$symlink"]="${PREV_FIRST_ARCHIVE[$symlink]}"
        LAST_MODIFIED_ARCHIVE["$symlink"]="${PREV_LAST_MODIFIED[$symlink]}"

        ((cut_count++))
      else
        # MODIFIED - KEEP in archive
        echo "[forest-cut] Keeping $forest/$basename (modified, SHA256: $prev_sha → $curr_sha)"

        CUT_STATUS["$symlink"]="MODIFIED"
        MODIFIED_SYMLINKS["$symlink"]="sha256_changed"

        # Update lineage
        FIRST_ARCHIVE["$symlink"]="${PREV_FIRST_ARCHIVE[$symlink]}"
        LAST_MODIFIED_ARCHIVE["$symlink"]="$CURRENT_GDV"
        SHA256_CHECKSUMS["$symlink"]="$curr_sha"

        ((modified_count++))
      fi
    else
      # NEW file - KEEP in archive
      echo "[forest-cut] Keeping $forest/$basename (new file)"

      CUT_STATUS["$symlink"]="KEPT"
      NEW_SYMLINKS["$symlink"]="first_appearance"

      # Initialize lineage
      curr_sha=$(sha256sum "$target" 2>/dev/null | awk '{print $1}')
      FIRST_ARCHIVE["$symlink"]="$CURRENT_GDV"
      LAST_MODIFIED_ARCHIVE["$symlink"]="$CURRENT_GDV"
      SHA256_CHECKSUMS["$symlink"]="$curr_sha"

      ((new_count++))
    fi
  done

  # Report statistics
  echo ""
  echo "═══════════════════════════════════════════════════════════"
  echo "  FOREST CUTTING SUMMARY"
  echo "═══════════════════════════════════════════════════════════"
  echo "  Cut (unchanged):   $cut_count files"
  echo "  Modified:          $modified_count files"
  echo "  New:               $new_count files"
  echo "  Total validated:   ${#VALIDATED_SYMLINKS[@]} files"
  echo "  Archive size reduction: $(( cut_count * 100 / ${#VALIDATED_SYMLINKS[@]} ))%"
  echo "═══════════════════════════════════════════════════════════"
  echo ""
}

# New global arrays
declare -g -A CUT_SYMLINKS=()
declare -g -A MODIFIED_SYMLINKS=()
declare -g -A NEW_SYMLINKS=()
```

### 2.4 Step 4: Integration into smcompress.sh

**File**: `smcompress.sh`

**Location**: After NODE structure generation call

**Changes**:
```bash
# Get previous archive for forest cutting
PREV_ARCHIVE=$(get_previous_archive_path "$IDENTITY" "$GENERATION" "$DIVERGENCE" "$VERSION")

# Generate NODE structure
if [[ ${#VALID_SYMLINKS[@]} -gt 0 ]]; then
  echo "[node] Processing ${#VALID_SYMLINKS[@]} validated symlinks..."

  # Load previous manifest (if exists)
  if [[ -n "$PREV_ARCHIVE" ]]; then
    load_previous_manifest "$PREV_ARCHIVE"
  fi

  # Generate NODE structure
  generate_node_structure "$NODE_STAGING"

  # Apply forest cutting (unless disabled)
  if [[ "$NO_FOREST_CUT" -ne 1 ]]; then
    apply_forest_cutting "$NODE_STAGING"
  fi

  # Generate extended manifest
  generate_extended_manifest "$NODE_STAGING/NODE_MANIFEST_EXTENDED.tsv" "$CURRENT_GDV"
fi
```

**New Flag**:
```bash
NO_FOREST_CUT=0  # Default: forest cutting ENABLED

# Command-line option
--no-forest-cut)
  NO_FOREST_CUT=1
  shift
  ;;
```

### 2.5 Step 5: Testing

**Test Script**: `test_forest_cutting.sh`

```bash
#!/bin/bash
# Test forest cutting functionality

set -e

TEST_DIR="/tmp/test_forest_cutting"
rm -rf "$TEST_DIR"
mkdir -p "$TEST_DIR"
cd "$TEST_DIR"

# Create test repository
mkdir -p CORE arc/spark
echo "version 1" > CORE/test.3src
echo "version 1" > arc/spark/util.3src

# Archive 0.0.0 (initial)
./smcompress.sh --identity test --scope core
echo "✓ Archive 0.0.0 created"

# Modify one file
echo "version 2" > CORE/test.3src

# Archive 0.0.1 (with forest cutting)
./smcompress.sh --identity test --scope core
echo "✓ Archive 0.0.1 created"

# Extract and verify
tar -xzf test_archive-0.0.1.tar.gz -C extracted/

# Check: test.3src should be KEPT (modified)
if [[ -d "extracted/NODE/cam/test.3src" ]]; then
  echo "✓ Modified file kept"
else
  echo "✗ FAIL: Modified file was cut"
  exit 1
fi

# Check: util.3src should be CUT (unchanged)
if [[ ! -d "extracted/NODE/cam/util.3src" ]]; then
  echo "✓ Unchanged file cut"
else
  echo "✗ FAIL: Unchanged file was kept"
  exit 1
fi

# Check manifest
cut_count=$(awk -F'\t' '$11=="CUT"' extracted/NODE/NODE_MANIFEST_EXTENDED.tsv | wc -l)
kept_count=$(awk -F'\t' '$11=="KEPT" || $11=="MODIFIED"' extracted/NODE/NODE_MANIFEST_EXTENDED.tsv | wc -l)

echo ""
echo "═══════════════════════════════════════"
echo "  FOREST CUTTING TEST RESULTS"
echo "═══════════════════════════════════════"
echo "  Cut files:      $cut_count"
echo "  Kept files:     $kept_count"
echo "  Expected cut:   1 (util.3src)"
echo "  Expected kept:  1 (test.3src)"
echo "═══════════════════════════════════════"

if [[ $cut_count -eq 1 && $kept_count -eq 1 ]]; then
  echo "✓ ALL TESTS PASSED"
  exit 0
else
  echo "✗ TESTS FAILED"
  exit 1
fi
```

---

## 3. Phase 2: THE/IVU Creation

**Goal**: Create enantiomeric archive pairs (forward + mirror)

**Estimated Effort**: 4-6 hours

### 3.1 Step 1: THEIVU Marker Generation

**File**: `smcompress_lib.sh` (new file)

**Function**: `create_theivu_marker()`

```bash
#!/bin/bash
# smcompress_lib.sh - Library functions for THEIVU system

# Create THEIVU marker JSON
# Args:
#   $1 - Type (THE or IVU)
#   $2 - Mirror archive filename
#   $3 - Ketch key hash (optional)
#   $4 - Strand number (1-7)
create_theivu_marker() {
  local type="$1"
  local mirror="$2"
  local ketch_hash="${3:-NONE}"
  local strand="${4:-1}"

  local direction compression
  if [[ "$type" == "THE" ]]; then
    direction="forward"
    compression="uGZ"
  else
    direction="reverse"
    compression="GZu"
  fi

  cat <<EOF
{
  "type": "$type",
  "direction": "$direction",
  "compression": "$compression",
  "mirror": "$mirror",
  "ketch_key_hash": "$ketch_hash",
  "strand": $strand,
  "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "version": "1.0"
}
EOF
}
```

### 3.2 Step 2: THE Archive Creation

**File**: `smcompress.sh`

**New Function**: `create_the_archive()`

```bash
# Create THE archive (forward compressed)
# Args:
#   $1 - Staging directory
#   $2 - Output path
#   $3 - Mirror filename (IVU)
create_the_archive() {
  local staging="$1"
  local output="$2"
  local mirror="$3"

  echo "[THE] Creating forward archive: $output"

  # Source library
  source "$(dirname "$0")/smcompress_lib.sh"

  # Create THEIVU marker
  create_theivu_marker "THE" "$mirror" "$KETCH_KEY_HASH" "$CURRENT_STRAND" \
    > "$staging/.THEIVU_MARKER"

  # Create minusoning delta
  create_minusoning_delta "$staging" "$PREV_ARCHIVE"

  # Create tar.gz (forward compressed)
  tar -czf "$output" -C "$staging" \
    .smmanifest .smfullmanifest .smskeleton .smscope_log \
    .THEIVU_MARKER .MINUSONING_DELTA \
    CORE/ DOCS/ SPOKES/ NODE/ 2>/dev/null || true

  # Compute checksum
  local sha256=$(sha256sum "$output" | awk '{print $1}')
  echo "[THE] SHA256: $sha256"
  echo "[THE] Created: $output ($(du -h "$output" | awk '{print $1}'))"

  THE_ARCHIVE="$output"
  THE_SHA256="$sha256"
}
```

### 3.3 Step 3: IVU Archive Creation

**File**: `smcompress.sh`

**New Function**: `create_ivu_archive()`

```bash
# Create IVU archive (reverse mirror)
# Args:
#   $1 - Staging directory
#   $2 - Output path
#   $3 - Mirror filename (THE)
create_ivu_archive() {
  local staging="$1"
  local output="$2"
  local mirror="$3"

  echo "[IVU] Creating reverse mirror archive: $output"

  # Create mirrored staging
  local ivu_staging="/tmp/ivu_staging_$$"
  cp -a "$staging" "$ivu_staging"

  # Source library
  source "$(dirname "$0")/smcompress_lib.sh"

  # Create THEIVU marker (IVU type)
  create_theivu_marker "IVU" "$mirror" "$KETCH_KEY_HASH" "$CURRENT_STRAND" \
    > "$ivu_staging/.THEIVU_MARKER"

  # Copy minusoning delta (chiral redundancy)
  cp "$staging/.MINUSONING_DELTA" "$ivu_staging/"

  # Create tar.gz (mirror compressed)
  tar -czf "$output" -C "$ivu_staging" \
    .smmanifest .smfullmanifest .smskeleton .smscope_log \
    .THEIVU_MARKER .MINUSONING_DELTA \
    CORE/ DOCS/ SPOKES/ NODE/ 2>/dev/null || true

  # Cleanup
  rm -rf "$ivu_staging"

  # Compute checksum
  local sha256=$(sha256sum "$output" | awk '{print $1}')
  echo "[IVU] SHA256: $sha256"
  echo "[IVU] Created: $output ($(du -h "$output" | awk '{print $1}'))"

  IVU_ARCHIVE="$output"
  IVU_SHA256="$sha256"
}
```

### 3.4 Step 4: Main Archive Creation Flow

**File**: `smcompress.sh`

**Location**: Replace existing `tar -czf` command

**New Flow**:
```bash
# Determine output paths
if [[ "$THEIVU_MODE" -eq 1 ]]; then
  # THEIVU mode: Create THE+IVU pair
  THE_OUTPUT="${OUTPUT_PATH%.tar.gz}-THE.uGZ.tar.gz"
  IVU_OUTPUT="${OUTPUT_PATH%.tar.gz}-IVU.GZu.tar.gz"

  # Create THE archive
  create_the_archive "$ARCHIVE_STAGING" "$THE_OUTPUT" "$(basename "$IVU_OUTPUT")"

  # Create IVU archive
  create_ivu_archive "$ARCHIVE_STAGING" "$IVU_OUTPUT" "$(basename "$THE_OUTPUT")"

  echo ""
  echo "═══════════════════════════════════════════════════════════"
  echo "  THEIVU ARCHIVE PAIR CREATED"
  echo "═══════════════════════════════════════════════════════════"
  echo "  THE (Forward):  $THE_OUTPUT"
  echo "    SHA256:       $THE_SHA256"
  echo "  IVU (Mirror):   $IVU_OUTPUT"
  echo "    SHA256:       $IVU_SHA256"
  echo "  Chiral Safety:  ✓ Dual representation"
  echo "═══════════════════════════════════════════════════════════"

else
  # Standard mode: Single archive
  tar -czf "$OUTPUT_PATH" -C "$ARCHIVE_STAGING" \
    .smmanifest .smfullmanifest .smskeleton .smscope_log \
    CORE/ DOCS/ SPOKES/ NODE/ 2>/dev/null || true

  echo "[archive] Created: $OUTPUT_PATH"
fi
```

**New Flag**:
```bash
THEIVU_MODE=0  # Default: standard mode

# Command-line option
--theivu)
  THEIVU_MODE=1
  shift
  ;;
```

### 3.5 Step 5: Testing

**Test Script**: `test_theivu_creation.sh`

```bash
#!/bin/bash
# Test THEIVU archive pair creation

set -e

TEST_DIR="/tmp/test_theivu"
rm -rf "$TEST_DIR"
mkdir -p "$TEST_DIR"
cd "$TEST_DIR"

# Create test files
mkdir -p CORE
echo "test content" > CORE/test.3src

# Create THEIVU archive pair
./smcompress.sh --identity test --theivu

# Verify both archives exist
if [[ ! -f "test_archive-THE.uGZ.tar.gz" ]]; then
  echo "✗ FAIL: THE archive not created"
  exit 1
fi

if [[ ! -f "test_archive-IVU.GZu.tar.gz" ]]; then
  echo "✗ FAIL: IVU archive not created"
  exit 1
fi

# Extract THE archive
mkdir -p extracted_the
tar -xzf test_archive-THE.uGZ.tar.gz -C extracted_the/

# Extract IVU archive
mkdir -p extracted_ivu
tar -xzf test_archive-IVU.GZu.tar.gz -C extracted_ivu/

# Verify THEIVU markers
the_type=$(jq -r '.type' extracted_the/.THEIVU_MARKER)
ivu_type=$(jq -r '.type' extracted_ivu/.THEIVU_MARKER)

if [[ "$the_type" != "THE" ]]; then
  echo "✗ FAIL: THE marker incorrect"
  exit 1
fi

if [[ "$ivu_type" != "IVU" ]]; then
  echo "✗ FAIL: IVU marker incorrect"
  exit 1
fi

# Verify mirror references
the_mirror=$(jq -r '.mirror' extracted_the/.THEIVU_MARKER)
ivu_mirror=$(jq -r '.mirror' extracted_ivu/.THEIVU_MARKER)

echo "✓ THE archive created"
echo "✓ IVU archive created"
echo "✓ Markers valid"
echo "✓ Mirror references: THE → $the_mirror, IVU → $ivu_mirror"
echo ""
echo "✓ ALL THEIVU TESTS PASSED"
```

---

## 4. Phase 3: Minusoning Recovery

**Goal**: Implement hyperspace jump recovery for interrupted workflows

**Estimated Effort**: 6-8 hours

### 4.1 Step 1: Minusoning Delta Generation

**File**: `smcompress_lib.sh`

**Function**: `create_minusoning_delta()`

```bash
# Create minusoning delta for recovery
# Args:
#   $1 - Current staging directory
#   $2 - Previous archive path
create_minusoning_delta() {
  local staging="$1"
  local prev_archive="$2"

  if [[ -z "$prev_archive" || ! -f "$prev_archive" ]]; then
    # No previous archive - empty delta
    cat > "$staging/.MINUSONING_DELTA" <<'EOF'
{
  "previous_archive": "NONE",
  "delta_type": "initial",
  "delta_size": 0,
  "delta_sha256": "NONE",
  "delta_content": ""
}
EOF
    return
  fi

  # Extract previous NODE structure
  local prev_node="/tmp/prev_node_$$"
  mkdir -p "$prev_node"
  tar -xzf "$prev_archive" -C "$prev_node" NODE/ 2>/dev/null || true

  # Compute diff
  local diff_file="/tmp/node_delta_$$.diff"
  diff -ruN "$prev_node/NODE/" "$staging/NODE/" > "$diff_file" || true

  # Generate delta JSON
  local delta_size=$(wc -c < "$diff_file")
  local delta_sha256=$(sha256sum "$diff_file" | awk '{print $1}')
  local delta_content=$(cat "$diff_file" | jq -Rs . | sed 's/^"//; s/"$//')

  cat > "$staging/.MINUSONING_DELTA" <<EOF
{
  "previous_archive": "$(basename "$prev_archive")",
  "delta_type": "unified_diff",
  "delta_size": $delta_size,
  "delta_sha256": "$delta_sha256",
  "delta_content": "$delta_content"
}
EOF

  # Cleanup
  rm -rf "$prev_node" "$diff_file"

  echo "[minusoning] Delta created: $delta_size bytes"
}
```

### 4.2 Step 2: Interruption Detection

**File**: `smextract.sh`

**New Function**: `detect_interruption()`

```bash
# Detect if archive was interrupted
# Args:
#   $1 - Extracted archive directory
# Returns:
#   0 if interrupted, 1 if complete
detect_interruption() {
  local extract_dir="$1"

  if [[ -f "$extract_dir/.INTERRUPT_MARKER" ]]; then
    echo "[minusoning] INTERRUPTED archive detected"

    # Parse interrupt marker
    local prev_archive=$(jq -r '.previous_archive' "$extract_dir/.INTERRUPT_MARKER")
    local interrupt_time=$(jq -r '.interrupt_timestamp' "$extract_dir/.INTERRUPT_MARKER")
    local partial_state=$(jq -r '.partial_state' "$extract_dir/.INTERRUPT_MARKER")

    echo "[minusoning] Interrupted at: $interrupt_time"
    echo "[minusoning] Previous archive: $prev_archive"
    echo "[minusoning] Partial state: $partial_state"

    return 0
  fi

  return 1
}
```

### 4.3 Step 3: Delta Application

**File**: `smextract.sh`

**New Function**: `apply_minusoning_delta()`

```bash
# Apply minusoning delta to reconstruct state
# Args:
#   $1 - Extract directory (contains .MINUSONING_DELTA)
#   $2 - Destination directory
apply_minusoning_delta() {
  local extract_dir="$1"
  local dest_dir="$2"

  local delta_file="$extract_dir/.MINUSONING_DELTA"

  if [[ ! -f "$delta_file" ]]; then
    echo "[minusoning] No delta found"
    return 1
  fi

  # Parse delta
  local delta_type=$(jq -r '.delta_type' "$delta_file")
  local prev_archive=$(jq -r '.previous_archive' "$delta_file")

  if [[ "$delta_type" == "initial" ]]; then
    echo "[minusoning] Initial archive (no delta to apply)"
    return 0
  fi

  echo "[minusoning] Applying delta from $prev_archive..."

  # Extract delta content
  local diff_content="/tmp/delta_content_$$.diff"
  jq -r '.delta_content' "$delta_file" > "$diff_content"

  # Apply patch
  cd "$dest_dir"
  patch -p1 -R < "$diff_content" 2>&1
  local patch_status=$?

  rm -f "$diff_content"

  if [[ $patch_status -eq 0 ]]; then
    echo "[minusoning] Delta applied successfully"
    return 0
  else
    echo "[minusoning] WARNING: Patch application failed (exit $patch_status)"
    return 1
  fi
}
```

### 4.4 Step 4: Recovery Extraction Mode

**File**: `smextract.sh`

**New Flag and Logic**:

```bash
RECOVER_MINUSONING=0  # Default: disabled

# Command-line option
--recover-minusoning)
  RECOVER_MINUSONING=1
  shift
  ;;

# After extraction
if [[ "$RECOVER_MINUSONING" -eq 1 ]]; then
  if detect_interruption "$EXTRACT_DIR"; then
    echo "[minusoning] Initiating hyperspace jump recovery..."

    # Apply delta
    if apply_minusoning_delta "$EXTRACT_DIR" "$DESTINATION"; then
      echo "[minusoning] Recovery complete ✓"
    else
      echo "[minusoning] Recovery failed ✗"
      exit 1
    fi
  else
    echo "[minusoning] Archive is complete (no recovery needed)"
  fi
fi
```

### 4.5 Step 5: Testing

**Test Script**: `test_minusoning_recovery.sh`

```bash
#!/bin/bash
# Test minusoning recovery

set -e

TEST_DIR="/tmp/test_minusoning"
rm -rf "$TEST_DIR"
mkdir -p "$TEST_DIR"
cd "$TEST_DIR"

# Create initial archive
mkdir -p CORE
echo "version 1" > CORE/test.3src
./smcompress.sh --identity test --theivu
mv test_archive-THE.uGZ.tar.gz archive-0.0.0.tar.gz

# Modify file
echo "version 2" > CORE/test.3src
./smcompress.sh --identity test --theivu
mv test_archive-THE.uGZ.tar.gz archive-0.0.1.tar.gz

# Simulate interruption: Manually create INTERRUPT_MARKER
mkdir -p interrupted
tar -xzf archive-0.0.1.tar.gz -C interrupted/
cat > interrupted/.INTERRUPT_MARKER <<EOF
{
  "previous_archive": "archive-0.0.0.tar.gz",
  "interrupt_timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "partial_state": "NODE_GENERATION_INCOMPLETE"
}
EOF

# Repackage as interrupted archive
cd interrupted
tar -czf ../archive-0.0.1-interrupted.tar.gz .
cd ..

# Test recovery
./smextract.sh archive-0.0.1-interrupted.tar.gz --recover-minusoning --destination recovered/

# Verify recovery
if [[ -d "recovered/NODE" ]]; then
  echo "✓ NODE structure recovered"
else
  echo "✗ FAIL: NODE structure not recovered"
  exit 1
fi

echo "✓ Minusoning recovery test passed"
```

---

## 5. Phase 4: Parapermutation Encryption

**Goal**: Implement 7-strand ketch key encryption

**Estimated Effort**: 4-6 hours

### 5.1 Step 1: Ketch Key Generation

**File**: `smcompress_lib.sh`

**Function**: `generate_ketch_key()`

```bash
# Generate 7-strand ketch key (14-bit topology)
# Returns: 14-character binary string
generate_ketch_key() {
  local key=""

  # For each of 7 strands
  for strand in {1..7}; do
    # THE crossing (random: over=1, under=0)
    local the_crossing=$((RANDOM % 2))
    key="${key}${the_crossing}"

    # IVU crossing (opposite of THE)
    local ivu_crossing=$((1 - the_crossing))
    key="${key}${ivu_crossing}"
  done

  echo "$key"
}

# Compute ketch key hash
# Args:
#   $1 - Ketch key (14-bit binary)
get_ketch_key_hash() {
  local key="$1"
  echo -n "$key" | sha256sum | awk '{print $1}'
}

# Visualize ketch key
# Args:
#   $1 - Ketch key (14-bit binary)
visualize_ketch_key() {
  local key="$1"

  echo "Ketch Key: $key"
  echo ""
  echo "  S1  S2  S3  S4  S5  S6  S7"

  # Parse crossings
  for i in {0..6}; do
    local the_idx=$((i * 2))
    local ivu_idx=$((i * 2 + 1))

    local the_cross=${key:$the_idx:1}
    local ivu_cross=${key:$ivu_idx:1}

    # Visualize
    if [[ $the_cross -eq 1 ]]; then
      echo -n "THE ╱ "
    else
      echo -n "THE ╲ "
    fi
  done
  echo ""

  for i in {0..6}; do
    local ivu_idx=$((i * 2 + 1))
    local ivu_cross=${key:$ivu_idx:1}

    if [[ $ivu_cross -eq 1 ]]; then
      echo -n "IVU ╱ "
    else
      echo -n "IVU ╲ "
    fi
  done
  echo ""
}
```

### 5.2 Step 2: Encryption Functions

**File**: `smcompress_lib.sh`

**Function**: `encrypt_theivu_archive()`

```bash
# Encrypt THEIVU archive with ketch key
# Args:
#   $1 - Archive path
#   $2 - Ketch key (14-bit binary)
#   $3 - Type (THE or IVU)
encrypt_theivu_archive() {
  local archive="$1"
  local ketch_key="$2"
  local type="$3"

  # Mirror key for IVU
  local encryption_key="$ketch_key"
  if [[ "$type" == "IVU" ]]; then
    # Reverse and invert (chiral mirror)
    encryption_key=$(echo "$ketch_key" | rev | tr '01' '10')
  fi

  # Encrypt with AES-256-CBC
  openssl enc -aes-256-cbc \
    -in "$archive" \
    -out "${archive}.encrypted" \
    -pass "pass:$encryption_key" \
    -pbkdf2 \
    -iter 100000

  # Replace original with encrypted
  mv "${archive}.encrypted" "$archive"

  echo "[encryption] Encrypted: $archive (type=$type)"
}
```

**Function**: `decrypt_theivu_archive()`

```bash
# Decrypt THEIVU archive with ketch key
# Args:
#   $1 - Encrypted archive path
#   $2 - Ketch key (14-bit binary)
#   $3 - Type (THE or IVU)
decrypt_theivu_archive() {
  local encrypted="$1"
  local ketch_key="$2"
  local type="$3"

  # Mirror key for IVU
  local decryption_key="$ketch_key"
  if [[ "$type" == "IVU" ]]; then
    encryption_key=$(echo "$ketch_key" | rev | tr '01' '10')
  fi

  # Decrypt
  openssl enc -aes-256-cbc -d \
    -in "$encrypted" \
    -out "${encrypted%.encrypted}" \
    -pass "pass:$decryption_key" \
    -pbkdf2 \
    -iter 100000

  echo "[decryption] Decrypted: ${encrypted%.encrypted} (type=$type)"
}
```

### 5.3 Step 3: Integration into smcompress.sh

**File**: `smcompress.sh`

**New Flags**:
```bash
ENCRYPT_KETCH=0
KETCH_KEY=""

# Command-line options
--encrypt-ketch)
  ENCRYPT_KETCH=1
  shift
  ;;

--ketch-key)
  KETCH_KEY="$2"
  shift 2
  ;;
```

**Encryption Logic**:
```bash
# After THE/IVU creation
if [[ "$ENCRYPT_KETCH" -eq 1 ]]; then
  # Generate or validate ketch key
  if [[ -z "$KETCH_KEY" ]]; then
    KETCH_KEY=$(generate_ketch_key)
    echo "[ketch] Generated key: $KETCH_KEY"
    visualize_ketch_key "$KETCH_KEY"
  else
    # Validate provided key
    if [[ ! "$KETCH_KEY" =~ ^[01]{14}$ ]]; then
      echo "ERROR: Invalid ketch key (must be 14-bit binary)"
      exit 1
    fi
  fi

  # Compute hash
  KETCH_KEY_HASH=$(get_ketch_key_hash "$KETCH_KEY")

  # Encrypt THE archive
  encrypt_theivu_archive "$THE_ARCHIVE" "$KETCH_KEY" "THE"

  # Encrypt IVU archive
  encrypt_theivu_archive "$IVU_ARCHIVE" "$KETCH_KEY" "IVU"

  echo "[ketch] Archives encrypted with 7-strand topology"
fi
```

### 5.4 Step 4: Integration into smextract.sh

**File**: `smextract.sh`

**New Flags**:
```bash
DECRYPT_KETCH=0
KETCH_KEY=""

# Command-line options
--decrypt-ketch)
  DECRYPT_KETCH=1
  shift
  ;;

--ketch-key)
  KETCH_KEY="$2"
  shift 2
  ;;
```

**Decryption Logic**:
```bash
# Before extraction
if [[ "$DECRYPT_KETCH" -eq 1 ]]; then
  if [[ -z "$KETCH_KEY" ]]; then
    echo "ERROR: --ketch-key required for decryption"
    exit 1
  fi

  # Detect type from filename
  if [[ "$ARCHIVE" == *"THE"* ]]; then
    TYPE="THE"
  elif [[ "$ARCHIVE" == *"IVU"* ]]; then
    TYPE="IVU"
  else
    echo "ERROR: Cannot detect archive type (THE or IVU)"
    exit 1
  fi

  # Decrypt
  decrypt_theivu_archive "$ARCHIVE" "$KETCH_KEY" "$TYPE"

  # Update archive path (remove .encrypted)
  ARCHIVE="${ARCHIVE%.encrypted}"
fi
```

### 5.5 Step 5: Testing

**Test Script**: `test_parapermutation.sh`

```bash
#!/bin/bash
# Test parapermutation encryption

set -e

TEST_DIR="/tmp/test_ketch"
rm -rf "$TEST_DIR"
mkdir -p "$TEST_DIR"
cd "$TEST_DIR"

# Create test files
mkdir -p CORE
echo "secret data" > CORE/test.3src

# Create encrypted THEIVU pair
KETCH_KEY="10011001101010"
./smcompress.sh --identity test --theivu --encrypt-ketch --ketch-key "$KETCH_KEY"

# Verify encryption
if tar -tzf test_archive-THE.uGZ.tar.gz &>/dev/null; then
  echo "✗ FAIL: THE archive not encrypted (can be read)"
  exit 1
fi

# Decrypt THE
./smextract.sh test_archive-THE.uGZ.tar.gz --decrypt-ketch --ketch-key "$KETCH_KEY" --destination decrypted_the/

# Verify decryption
if [[ -f "decrypted_the/CORE/test.3src" ]]; then
  content=$(cat decrypted_the/CORE/test.3src)
  if [[ "$content" == "secret data" ]]; then
    echo "✓ THE decryption successful"
  else
    echo "✗ FAIL: Decrypted content incorrect"
    exit 1
  fi
else
  echo "✗ FAIL: File not found after decryption"
  exit 1
fi

echo "✓ Parapermutation encryption test passed"
```

---

## 6. Testing Strategy

### 6.1 Unit Tests

Create test suite: `tests/theivu_unit_tests.sh`

**Tests**:
1. ✓ Forest cutting with unchanged files
2. ✓ Forest cutting with modified files
3. ✓ Extended manifest generation
4. ✓ THE/IVU marker creation
5. ✓ Minusoning delta generation
6. ✓ Delta application and recovery
7. ✓ Ketch key generation
8. ✓ Encryption/decryption with ketch key

### 6.2 Integration Tests

Create test suite: `tests/theivu_integration_tests.sh`

**Tests**:
1. ✓ Full THEIVU workflow (create → extract)
2. ✓ Interrupted archive recovery
3. ✓ Encrypted archive full cycle
4. ✓ Multi-archive incremental suite
5. ✓ Cross-archive forest cutting

### 6.3 Performance Tests

**Metrics to Track**:
- Forest cutting time vs. archive size
- Delta generation time
- Encryption/decryption overhead
- Archive size reduction from forest cutting

---

## 7. Deployment Plan

### 7.1 Rollout Phases

**Phase 1: Development (Week 1)**
- Implement forest cutting
- Implement THE/IVU creation
- Unit tests

**Phase 2: Testing (Week 2)**
- Integration tests
- Performance benchmarking
- Bug fixes

**Phase 3: Documentation (Week 3)**
- Update user documentation
- Create migration guide
- Video tutorials

**Phase 4: Deployment (Week 4)**
- Gradual rollout (opt-in with --theivu flag)
- Monitor production usage
- Gather feedback

### 7.2 Backwards Compatibility

**Guarantee**: All existing archives remain readable

**Strategy**:
- THEIVU mode is OPT-IN (via --theivu flag)
- Standard mode unchanged (default behavior)
- smextract.sh automatically detects archive type

### 7.3 Migration Path

**For Existing Users**:
1. Continue using standard mode (no changes required)
2. Opt into THEIVU when ready (--theivu flag)
3. Mix-and-match: THEIVU and standard archives coexist

**For New Users**:
1. Recommend THEIVU mode for new projects
2. Provide migration script for converting standard → THEIVU

---

## Conclusion

### Implementation Checklist

- [ ] Phase 1: Forest Cutting (6-8h)
  - [ ] Extended manifest format
  - [ ] Previous manifest loading
  - [ ] Forest cutting logic
  - [ ] Integration into smcompress.sh
  - [ ] Unit tests

- [ ] Phase 2: THE/IVU Creation (4-6h)
  - [ ] THEIVU marker generation
  - [ ] THE archive creation
  - [ ] IVU archive creation
  - [ ] Main flow integration
  - [ ] Unit tests

- [ ] Phase 3: Minusoning Recovery (6-8h)
  - [ ] Delta generation
  - [ ] Interruption detection
  - [ ] Delta application
  - [ ] Recovery extraction mode
  - [ ] Unit tests

- [ ] Phase 4: Parapermutation (4-6h)
  - [ ] Ketch key generation
  - [ ] Encryption functions
  - [ ] Decryption functions
  - [ ] Integration
  - [ ] Unit tests

- [ ] Testing & Documentation
  - [ ] Integration tests
  - [ ] Performance benchmarking
  - [ ] User documentation
  - [ ] Migration guide

### Estimated Timeline

- **Development**: 20-30 hours (4-6 working days)
- **Testing**: 10-15 hours (2-3 working days)
- **Documentation**: 5-10 hours (1-2 working days)
- **Total**: 35-55 hours (7-11 working days)

### Success Criteria

✓ Forest cutting reduces archive size by 60-90% for incremental archives
✓ THE/IVU mirrors validate successfully (chiral symmetry)
✓ Minusoning recovery completes in <10% of full extraction time
✓ Parapermutation encryption adds <5% overhead
✓ All existing archives remain readable (backwards compatibility)
✓ Zero breaking changes to existing workflows

---

**For complete specifications, see:**
- `THEIVU_ENANTIOMERIC_COMPRESSION.md` - Complete system specification
- `NODE_STRUCTURE_COMPLETE_SPECIFICATION.md` - NODE architecture
- `SMCOMPRESS_ARCHIVE_METHODS_COMPLETE.md` - Archive methods guide

**Version**: 1.0
**Status**: 📋 Ready for Implementation
**Date**: 2025-11-15
