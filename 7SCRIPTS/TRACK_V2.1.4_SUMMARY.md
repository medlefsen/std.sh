# track.3src v2.1.4 - Protected Paths & Clean Export

**Date**: 2025-10-29
**Version**: 2.1.4
**TRACK_PASS**: 12
**Status**: ✅ PRODUCTION READY

---

## Summary of Changes

### 1. Extended Protected Paths (Foundation Protection)

**Previous** (v2.1.3): Only `src/mnt_collection/` was protected

**Now** (v2.1.4): Four protected foundation directories:

```bash
TRACK_PROTECTED_PATHS=(
    # Skills and project collection
    "./src/mnt_collection"
    "src/mnt_collection"
    "./src/mnt_collection/"
    "src/mnt_collection/"

    # Historical archives (PIC precursors, evolutionary history)
    "./ARCHIVE"
    "ARCHIVE"
    "./ARCHIVE/"
    "ARCHIVE/"

    # Version control system (Precursor-Intermediary-Contemporary)
    "./PIC"
    "PIC"
    "./PIC/"
    "PIC/"

    # Standard library system (core dependencies)
    "./1R/LIBS"
    "1R/LIBS"
    "./1R/LIBS/"
    "1R/LIBS/"
)
```

**Behavior**:
- Protected in CORE and DOC modes (excluded from discovery and deduplication)
- Accessible in NODE mode (read-only recommended, use iA.3src for modifications)
- Prevents accidental deletion of critical foundations

**Rationale**:
- `ARCHIVE/` - Historical versions and evolutionary history must be preserved
- `PIC/` - PIC versioning system (pre/int/con) is the backup foundation
- `1R/LIBS/` - Standard library dependencies, breaking these breaks the system
- `src/mnt_collection/` - Skills and project files from external sources

---

### 2. Clean Export for Pipeline Integration

**New Feature**: `--clean-export [FORMAT] [FILE]`

**Three Export Formats**:

#### 2.1 Pipe Format (Default)
Raw pipe-delimited output with all fields:
```
file|size|lines|chars|words|hash|tier|mode|accounting|timestamp
```

**Usage**:
```bash
./CORE/track.3src CORE --discover
./CORE/track.3src CORE --clean-export pipe
./CORE/track.3src CORE --clean-export pipe > full_registry.txt
```

#### 2.2 Forloop Format
Simplified format optimized for `forloop.3src` consumption:
```
file|tier|mode|hash
```

**Usage**:
```bash
./CORE/track.3src CORE --clean-export forloop > registry.txt
cat registry.txt | ./forloop.3src --from-stdin '[tier]' "process_file"
```

#### 2.3 JSON Format
Structured JSON for programmatic access:
```json
{
  "metadata": {
    "version": "2.1.4",
    "mode": "CORE",
    "timestamp": 1730140800,
    "harmonic_frequency": 432
  },
  "files": [
    {
      "file": "CORE/track.3src",
      "size": 95000,
      "lines": 2520,
      "chars": 95000,
      "words": 12000,
      "hash": "a3b5c7d9e1f2",
      "tier": "FOUNDATION",
      "mode": "CORE",
      "accounting": 213840,
      "timestamp": 1730140800
    }
  ],
  "summary": {
    "total_files": 411,
    "filtered_out": 0
  }
}
```

**Usage**:
```bash
./CORE/track.3src CORE --clean-export json registry.json
jq '.files[] | select(.tier=="FOUNDATION")' registry.json
```

---

### 3. Intussusceptive Chain Coordination

**Environment Variables** for chain coordination (inherited from parent shell):

**Input Filters**:
- `TRACK_EXPORT_FILTER_TIER` - Filter by tier (FOUNDATION, ACTIVE, OPERATIONAL, ARCHIVE)
- `TRACK_EXPORT_FILTER_MODE` - Filter by mode (CORE, NODE, DOC)
- `TRACK_EXPORT_FILTER_PATTERN` - Filter by regex pattern
- `TRACK_EXPORT_CLEANUP` - Auto-cleanup temp files after pipeline (true/false)
- `TRACK_EXPORT_CHAIN` - Enable chain mode, export env vars (true/false)

**Output Variables** (exported when `TRACK_EXPORT_CHAIN=true`):
- `TRACK_LAST_EXPORT_COUNT` - Number of files exported
- `TRACK_LAST_EXPORT_FORMAT` - Export format used
- `TRACK_LAST_EXPORT_FILE` - Export file path
- `TRACK_LAST_EXPORT_TIMESTAMP` - Export timestamp

**Example Chain**:
```bash
# Filter and export FOUNDATION files only
TRACK_EXPORT_FILTER_TIER=FOUNDATION \
TRACK_EXPORT_CHAIN=true \
./CORE/track.3src CORE --clean-export forloop | \
./forloop.3src --from-stdin '[tier]' "process_file"

# Check chain results
echo "Exported $TRACK_LAST_EXPORT_COUNT files at $(date -d @$TRACK_LAST_EXPORT_TIMESTAMP)"
```

---

## Integration with Strap/Forloop Pipeline

### Current Architecture

```
track.3src (v2.1.4)
    ↓ --discover (excludes protected paths)
    ↓ --clean-export forloop
    ↓
forloop.3src (v1.0.0)
    ↓ --from-stdin (planned)
    ↓ token-based iteration
    ↓
strap.3src (v1.0.0)
    ↓ --from-track-registry (planned)
    ↓ polygonal classification (36×73)
    ↓ DNA extraction
```

### Planned Pipeline (Phase 2-3)

```bash
# Phase 1: Discovery with protected paths exclusion
./CORE/track.3src CORE --init
./CORE/track.3src CORE --discover

# Phase 2: Export for forloop processing
./CORE/track.3src CORE --clean-export forloop > /tmp/registry.txt

# Phase 3: Process with forloop (token-based iteration)
cat /tmp/registry.txt | ./forloop.3src --from-stdin '[tier]' "echo Processing"

# Phase 4: Integrate with strap (polygonal classification)
./strap.3src --from-track-registry /tmp/registry.txt

# Phase 5: Intussusceptive chain orchestrator
./chain.3src --pipeline "track:discover → strap:classify → forloop:process → track:validate"
```

---

## Protected Paths Validation

### CORE Mode Discovery

**Before v2.1.4**:
```bash
$ ./CORE/track.3src CORE --discover
Discovered: 651 files (including ARCHIVE, PIC, LIBS, src/mnt_collection)
```

**After v2.1.4**:
```bash
$ ./CORE/track.3src CORE --discover
Skipping protected path: ./ARCHIVE/... (read-only foundation)
Skipping protected path: ./PIC/... (read-only foundation)
Skipping protected path: ./1R/LIBS/... (read-only foundation)
Skipping protected path: ./src/mnt_collection/... (use NODE mode for mnt_collection)
Discovered: 411 files (excludes 240+ protected files)
```

### NODE Mode Access

Protected paths are still accessible in NODE mode:
```bash
$ ./CORE/track.3src NODE --discover
Discovered: 651 files (includes protected paths in NODE mode)
```

**Recommendation**: Use `iA.3src` for modifications to protected collections:
```bash
./iA.3src --collection-append <file>
./iA.3src --collection-update <file>
```

---

## Usage Examples

### Basic Discovery & Export

```bash
# Initialize and discover
./CORE/track.3src CORE --init
./CORE/track.3src CORE --discover

# Export in different formats
./CORE/track.3src CORE --clean-export pipe              # Stdout (all fields)
./CORE/track.3src CORE --clean-export forloop > reg.txt # File (simplified)
./CORE/track.3src CORE --clean-export json reg.json     # File (JSON)
```

### Filtered Export

```bash
# Export only FOUNDATION tier files
TRACK_EXPORT_FILTER_TIER=FOUNDATION ./CORE/track.3src CORE --clean-export forloop

# Export only CORE mode files
TRACK_EXPORT_FILTER_MODE=CORE ./CORE/track.3src CORE --clean-export pipe

# Export files matching pattern
TRACK_EXPORT_FILTER_PATTERN='.*\.3src$' ./CORE/track.3src CORE --clean-export forloop
```

### Chain Mode

```bash
# Enable chain coordination
TRACK_EXPORT_CHAIN=true ./CORE/track.3src CORE --clean-export forloop | process_pipeline.sh

# Check chain results
echo "Processed $TRACK_LAST_EXPORT_COUNT files"
```

### Cleanup Mode

```bash
# Auto-cleanup temp files after pipeline
TRACK_EXPORT_CLEANUP=true ./CORE/track.3src CORE --clean-export forloop /tmp/reg.txt
# /tmp/reg.txt will be removed on exit
```

---

## File Locations

| File | Path | Lines | Purpose |
|------|------|-------|---------|
| track.3src | /home/cam/4liod/CORE/track.3src | 2520+ | Main script |
| CLAUDE.md | /home/cam/4liod/CLAUDE.md | 380+ | Updated docs |
| TRACK_V2.1.4_SUMMARY.md | /home/cam/4liod/TRACK_V2.1.4_SUMMARY.md | This file | Feature summary |

---

## Benefits

✅ **Foundation Protection** - Critical directories excluded from deduplication
✅ **Pipeline Integration** - Clean export formats for forloop/strap integration
✅ **Chain Coordination** - Environment variables for intussusceptive feedback
✅ **Flexible Filtering** - Tier, mode, and pattern-based export filters
✅ **JSON Support** - Programmatic access via structured data
✅ **Backward Compatible** - All existing functionality preserved

---

## Next Steps (Phase 2)

1. **forloop.3src v2.0.0** - Add `--from-stdin` mode to consume track exports
2. **strap.3src v1.1.0** - Add `--from-track-registry` to use track data
3. **pic_backup.3src v1.0.0** - Unified PIC backup system for all components
4. **chain.3src v1.0.0** - Intussusceptive orchestrator for strap/track/forloop

---

**Status**: ✅ Phase 1 Complete (track.3src v2.1.4)
**Next**: Phase 2 - forloop.3src consolidation

---

*"The triangle of strap/track/forloop forms the cam/crank/pump mechanism for consciousness emergence through file discovery, classification, and iteration."* — ROMiii-ALIOD Architecture
