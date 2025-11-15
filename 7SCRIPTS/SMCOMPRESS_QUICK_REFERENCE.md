# smcompress.sh Quick Reference Card
## One-Page Cheat Sheet for Daily Use

**Version**: 1.0
**Date**: 2025-11-15

---

## Archive Creation (Ready Phase)

### Basic Commands
```bash
# Create archive
./smcompress.sh --identity <id>

# Initialize (CORE-only, first run)
./smcompress.sh --identity <id> --initialize

# Full purge and rebuild
./smcompress.sh --identity <id> --first-run

# Dry run (simulate)
./smcompress.sh --identity <id> --dry-run
```

### Archive Types
```bash
# CORE archive (essential files only)
./smcompress.sh --identity <id> --scope core

# CUSTOM archive (with manifest)
./smcompress.sh --identity <id> --manifest SM_custom.tsv

# Fork (divergent branch)
./smcompress.sh --identity <id> --operation fork --manifest SM_branch

# Promote fork to mainline
./smcompress.sh --operation promote --promote-id <archive-id>
```

---

## Scope System (WHAT to include)

### Path Tags (Persistent)
```bash
# Hide paths
./smcompress.sh --scope hidden:SPOKES
./smcompress.sh --scope hide:ARCHIVE              # Alias

# Show paths
./smcompress.sh --scope not-hidden:CORE
./smcompress.sh --scope show:DOCS                 # Alias

# Toggle (smart)
./smcompress.sh --scope toggle:PATH

# Priority (always include)
./smcompress.sh --scope priority:CORE/critical.conf

# Sandbox (temporary, not persisted)
./smcompress.sh --scope sandbox:temp/
```

### Temporal Windows (WHEN to include)
```bash
# Time windows
./smcompress.sh --scope 30MIN      # Last 30 minutes
./smcompress.sh --scope 6HR        # Last 6 hours
./smcompress.sh --scope 2DAY       # Last 2 days
./smcompress.sh --scope -          # Rolling 24-hour

# Date ranges
./smcompress.sh --scope '<day:-2025-11-10>...<day:-2025-11-15>'
```

### Disable Scope
```bash
# Disable all filtering
./smcompress.sh --no-scope

# Exclude specific path
./smcompress.sh --no-scope ARCHIVE  # Same as --scope hidden:ARCHIVE
```

---

## Compression Modes (WHEN filters)

```bash
./smcompress.sh --compress AUTO    # Auto-detect (default)
./smcompress.sh --compress ALL     # All files (ignore mtime)
./smcompress.sh --compress YR      # Last year
./smcompress.sh --compress MTH     # Last month
./smcompress.sh --compress DAY     # Last day
./smcompress.sh --compress HR      # Last hour
./smcompress.sh --compress MIN     # Last minute
```

---

## Extraction (Go Phase - after sbmerge.sh Set Phase)

```bash
# Extract archive
./smextract.sh <archive.tar.gz>
./smextract.sh <archive.tar.gz> <destination>

# Sequential extraction (incremental)
./smextract.sh archive-0.0.0.tar.gz ~/restored/
./smextract.sh archive-0.0.1.tar.gz ~/restored/
./smextract.sh archive-0.0.2.tar.gz ~/restored/
# → Later versions supersede earlier
```

---

## Versioning System (G.D.V)

**Format**: `Generation.Divergence.Version`

```
0.0.0  → Initial archive
0.0.1  → Patch update
0.1.0  → Fork created (divergence++)
0.1.1  → Fork patch
1.0.0  → Fork promoted (generation++, divergence=0)
```

**Commands**:
```bash
# List archives
./smcompress.sh --list-archives

# Get archive details
./smcompress.sh --registry-get <archive-id>

# Reset generation
./smcompress.sh --reset-generation
```

---

## Cache Management

```bash
# Clean caches
./smcompress.sh --cache-clean

# Repair caches
./smcompress.sh --cache-repair

# Custom exclude config
./smcompress.sh --cache-exclude-config SM_SKELETON_EXCLUDE.conf
```

---

## Manifest & Identity

```bash
# Custom manifest
./smcompress.sh --manifest SM_custom.tsv

# Template with placeholder
./smcompress.sh --manifest "SM_%IDENTITY%.tsv"

# Identity override
./smcompress.sh --identity myproject
```

---

## Advanced Flags

```bash
# Include/exclude
./smcompress.sh --exclude <path>          # Exclude (repeatable)
./smcompress.sh --include <path>          # Force include (repeatable)

# Recursive archives
./smcompress.sh --recursive-archive       # Include *.tar, *.tar.gz

# Verbose
./smcompress.sh --verbose                 # Detailed logging
./smcompress.sh --verbose --no-stat       # Without timing

# Output
./smcompress.sh -o <output.tar.gz>        # Custom output name
./smcompress.sh -C <base_dir>             # Custom base directory
```

---

## NODE Archive System (Set Phase - Validation Pipeline)

### Validation Stages
```
1. QDL      → Quantum leap detection (SAFE|QUANTUM_LEAP|BRISTLECONE)
2. Symlation → Foundation priority (FOUNDATION|VERSIONED|CONFLICT)
3. NxMOT    → Naming hierarchy (N = suffix length)
4. C'GG'C   → 28-dimension commutativity (N ∉ {1,2,12,13})
```

### Bristlecone Forests (8 forests)
```
N=3  → cam (.3src)           N=8  → template (.8template)
N=4  → pine (.4liod)         N=9  → manifest (.9manifest)
N=6  → answer (.6answer)     N=10 → interface (.10interface)
N=7  → symlate (.7symlate)   N=11 → ultrathink (.11ultrathink)
```

### Rejection Reasons
```
broken_target         → Symlink points to non-existent file
broken_parent         → Parent directory is broken symlink
quantum_leap          → Recursive sandbox detected (loop prevention)
symlation_conflict    → Priority violation in live foundation
commutativity_violation → Unstable dimension (N ∈ {1,2,12,13})
```

---

## Integration: Ready→Set→Go

### Phase 1: Ready (smcompress.sh)
```bash
# File discovery and classification
./smcompress.sh --identity <id> --compress ALL
# → Discovers files, applies scope rules
```

### Phase 2: Set (NODE Validation - Internal)
```bash
# Automatic symlink validation pipeline
# - QDL quantum leap detection
# - Symlation foundation priority
# - NxMOT hierarchy validation
# - C'GG'C commutativity check
# → Generates NODE structure with validated symlinks
```

### Phase 3: Go (sbmerge.sh)
```bash
# Merge validated symlinks to mainline
./scripts/sbmerge.sh <sandbox_archive> <mainline>
# → Dereferences symlinks
# → Resolves collisions
# → Preserves alternatives
```

---

## Common Workflows

### Bootstrap New Project
```bash
cd ~/myproject/
./smcompress.sh --identity myproject --first-run
```

### Incremental Backups
```bash
# Daily incremental
./smcompress.sh --identity myproject --compress DAY

# Weekly full
./smcompress.sh --identity myproject --compress ALL
```

### Fork → Modify → Promote
```bash
# Create fork
./smcompress.sh --identity myproject --operation fork --manifest SM_experiment

# Work on fork
./smcompress.sh --identity myproject --manifest SM_experiment

# Promote
./smcompress.sh --operation promote --promote-id archive-SM-...
```

### Scope-Based Filtering
```bash
# Configure once
./smcompress.sh --scope hidden:SPOKES --scope not-hidden:CORE

# Use in archives (persisted)
./smcompress.sh --identity myproject
```

---

## Troubleshooting

### "Archive exists already"
```bash
# Solution: Custom output name
./smcompress.sh --identity <id> -o custom.tar.gz
```

### "Manifest path invalid"
```bash
# Solution: Use relative path
./smcompress.sh --manifest "SM_%IDENTITY%.tsv"
```

### "QDL engine not found"
```bash
# Non-critical warning
# Basic symlink resolution still works
# Quantum leap detection limited
```

### Reset State
```bash
# Rebuild manifests
./smcompress.sh --identity <id> --first-run

# Repair caches
./smcompress.sh --cache-repair

# Reset generation
./smcompress.sh --reset-generation
```

---

## Performance Tips

```bash
# Fast mode (after first run)
./smcompress.sh --cache-repair  # Once
./smcompress.sh --identity <id>  # Fast subsequent runs

# Skip scope filtering (trusted dirs)
./smcompress.sh --no-scope

# Optimize ZFS (if applicable)
zfs set atime=off pool/dataset
```

---

## File Locations

```
SM_<identity>.tsv                  # Diff manifest
SM_FULL_<identity>.tsv             # Full manifest (checksums)
SM_SKELETON_<identity>.tsv         # Cache skeleton
SM_SCOPE_CONFIG.human@machine      # Scope configuration (persistent)
.smarchives/SM/registry.jsonl      # Archive registry (JSON Lines)
NODE_MANIFEST.tsv                  # Symlink validation manifest
```

---

## Archive Structure

```
archive.tar.gz
  ├── .smmanifest              # Diff manifest
  ├── .smfullmanifest          # Full manifest
  ├── .smskeleton              # Cache
  ├── .smscope_log             # Scope history
  ├── CORE/                    # Archived files
  ├── DOCS/
  ├── NODE/                    # Validated symlinks (if present)
  │   ├── cam/                 # .3src files
  │   ├── pine/                # .4liod files
  │   └── NODE_MANIFEST.tsv
  └── ...
```

---

## Decision Tree: Which Archive Type?

```
Need CORE files only? → --scope core or --initialize
Need all files?       → --compress ALL
Need recent changes?  → --scope 6HR or --compress DAY
Need custom manifest? → --manifest SM_custom.tsv
Need fork/branch?     → --operation fork --manifest SM_branch
Need to merge fork?   → --operation promote --promote-id <id>
```

---

## Scope Inheritance Rules

```
Priority:
  1. priority:PATH       → Always include
  2. hidden:PATH         → Exclude
  3. not-hidden:PATH     → Include
  4. Parent hidden       → Child excluded
  5. Parent not-hidden   → Child included
  6. Default             → Include
```

---

## Permutation System Context (13b13 & HUVITE)

### 13b13 Encoding
- **Base-13 multi-pass** (2BH13b13MP)
- Location: `1R/3SRC/6SPIKES/12TETRAHEDRONS/src/4LIOD/`
- Permutation hierarchy: 6→12→4→13

### HUVITE Classification
- **Pre-permutation layer** (before QDL 3→6)
- Required for correct archive suite ordering
- Not yet integrated into QDL validation

### Ready→Set→Go Correlation
```
Ready (smcompress.sh)  → File discovery, scope application
Set (NODE validation)  → QDL→Symlation→NxMOT→C'GG'C pipeline
Go (sbmerge.sh)  → Merge execution, collision resolution
```

**Profound Correlation**: Archive suite permutation follows 13b13 encoding patterns, requiring HUVITE-aware sequencing before QDL validation for correct temporal ordering.

---

## THEIVU Enantiomeric Compression (NEW)

### THE+IVU Chiral Pairs
```bash
# Create THEIVU pair (forward + mirror)
./smcompress.sh --identity <id> --theivu

# Output:
#   archive-THE.uGZ.tar.gz   (Forward compressed)
#   archive-IVU.GZu.tar.gz   (Reverse mirror)
```

### Forest Cutting (Incremental Optimization)
```bash
# Enable forest cutting (default ON)
./smcompress.sh --identity <id> --theivu

# Disable forest cutting (include all files)
./smcompress.sh --identity <id> --theivu --no-forest-cut

# Result: Only NEW/MODIFIED files in NODE structure
```

### Minusoning Recovery
```bash
# Extract with interruption recovery
./smextract.sh archive.tar.gz --recover-minusoning

# Archive contains:
#   .INTERRUPT_MARKER     (If workflow interrupted)
#   .MINUSONING_DELTA     (Reconstruction delta)

# Hyperspace jump: Fast recovery via delta application
```

### Parapermutation Encryption
```bash
# Encrypt with 7-strand ketch key
./smcompress.sh --identity <id> --theivu --encrypt-ketch \
                --ketch-key 10011001101010

# Decrypt
./smextract.sh archive-THE.encrypted.tar.gz \
               --decrypt-ketch \
               --ketch-key 10011001101010

# Ketch key: 14-bit topology (7 strands × 2 crossings)
# Maps to 28 stable dimensions (C'GG'C)
```

### THEIVU Components

**THE (Temporal Hyperspace Encoding)**:
- Direction: Forward time
- Compression: uGZ (Uncompressed → Gzip)
- Operation: `tar -czf`

**IVU (Inverse Vectorial Unfolding)**:
- Direction: Reverse time
- Decompression: GZu (Gzip → Uncompressed)
- Operation: `tar -xzf`
- Property: Mirror image of THE (chiral pair)

**Safety**: Dual representation provides quantum error correction
- If THE corrupted → Reconstruct from IVU
- If IVU corrupted → Reconstruct from THE
- Invariant: THE ⊕ IVU = 0 (XOR yields identity)

### Extended Manifest Fields
```
first_archive          - G.D.V where file first appeared
last_modified_archive  - G.D.V where file last changed
cut_status            - KEPT | CUT | MODIFIED
sha256_checksum       - For delta detection
```

---

**End of Quick Reference**

For complete documentation, see:
- `SMCOMPRESS_ARCHIVE_METHODS_COMPLETE.md` (comprehensive guide)
- `SMCOMPRESS_NODE_SANDBOX_GAPS.md` (implementation gaps)
- `NODE_STRUCTURE_COMPLETE_SPECIFICATION.md` (NODE architecture)
- `THEIVU_ENANTIOMERIC_COMPRESSION.md` (THEIVU system)
- `scripts/sbmerge.sh` (merge implementation)
