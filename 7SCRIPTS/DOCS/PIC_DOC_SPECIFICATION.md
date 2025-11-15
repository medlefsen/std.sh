# PIC Documentation Classification System - Technical Specification

**Version**: 1.0.0
**Date**: 2025-11-01
**Status**: Implementation Phase
**Author**: ROMiii-ALIOD Documentation Pipeline

---

## 1. System Overview

### 1.1 Purpose
The PIC (Precursor-Intermediary-Contemporary) system classifies documentation files into evolutionary tiers to support:
- **Version management** without traditional version control
- **Temporal navigation** of documentation evolution
- **Automated archival** based on relevance heuristics
- **Dual numbering** with Roman numerals (temporal) + PIC tiers (evolutionary)

### 1.2 Integration Point
- **Pipeline Stage**: Step 0.5 (between MANIFEST generation and markdown extraction)
- **Input**: `MANIFEST.json` (1464 markdown files from source)
- **Processing Scope**: Files already copied to `build_nav/docs/` by step0 (730 files)
- **Output**: `PIC_DOC_MANIFEST.json` + symlink structure

---

## 2. Classification Tiers

### 2.1 Tier Definitions

| Tier | Code | Meaning | Characteristics | Use Case |
|------|------|---------|-----------------|----------|
| **Precursor** | `pre` | Historical/Obsolete | Old, unreferenced, archived | Safe to archive/delete |
| **Intermediate** | `int` | Transitional/WIP | Work-in-progress, evolving | Active development |
| **Contemporary** | `con` | Current/Active | Recent, referenced, production | Primary documentation |

### 2.2 Classification Algorithm

**Scoring Formula**:
```
PIC_SCORE = AGE_FACTOR + CONTENT_FACTOR + PATH_FACTOR

where:
  AGE_FACTOR    ∈ {-3, 0, +3}  (based on file modification time)
  CONTENT_FACTOR ∈ {-3, 0, +3, FORCE_INT}  (keyword analysis)
  PATH_FACTOR   ∈ {-5, 0}      (directory path heuristics)
```

**Classification Rules**:
```
IF CONTENT_FACTOR == FORCE_INT:
    tier = "int"
ELSE IF PIC_SCORE <= -2:
    tier = "pre"
ELSE IF PIC_SCORE >= 2:
    tier = "con"
ELSE:
    tier = "int"
```

---

## 3. Heuristic Factors

### 3.1 Age Factor (Weight: 3 points)

**Implementation**:
```bash
age_days = (current_timestamp - file_mtime) / 86400

IF age_days > 180:
    AGE_FACTOR = -3    # Precursor signal
ELSE IF age_days < 30:
    AGE_FACTOR = +3    # Contemporary signal
ELSE:
    AGE_FACTOR = 0     # Neutral (30-180 days)
```

**Rationale**: Files older than 6 months are likely outdated; files newer than 1 month are likely current.

### 3.2 Content Factor (Weight: 3 points, can FORCE tier)

**Keyword Sets**:
```bash
PRECURSOR_KEYWORDS = [
    "deprecated", "obsolete", "archive", "old version", "historical",
    "superseded", "replaced", "legacy", "ancient", "outdated"
]

INTERMEDIATE_KEYWORDS = [
    "WIP", "work in progress", "draft", "progress", "session",
    "checkpoint", "summary", "completion", "intermediate", "transition",
    "partial", "ongoing", "development", "evolving"
]

CONTEMPORARY_KEYWORDS = [
    "CURRENT", "ACTIVE", "LATEST", "current", "active", "latest",
    "production", "stable", "release", "canonical", "authoritative",
    "definitive", "primary", "main"
]
```

**Implementation**:
```bash
# Read first 500 lines (headers typically contain classification hints)
content = head -n 500 "$file"

# Check in order (PRECURSOR → INTERMEDIATE → CONTEMPORARY)
IF grep -qi "$PRECURSOR_KEYWORDS" "$content":
    CONTENT_FACTOR = -3
ELSE IF grep -qi "$INTERMEDIATE_KEYWORDS" "$content":
    CONTENT_FACTOR = FORCE_INT    # Force "int" regardless of other factors
ELSE IF grep -qi "$CONTEMPORARY_KEYWORDS" "$content":
    CONTENT_FACTOR = +3
ELSE:
    CONTENT_FACTOR = 0
```

**Rationale**: Explicit keywords in documentation headers are strong signals of evolutionary state.

### 3.3 Path Factor (Weight: 5 points - strongest signal)

**Protected Paths**:
```bash
PRECURSOR_PATHS = [
    "ARCHIVE", "backup", "old", ".old", "deprecated"
]
```

**Implementation**:
```bash
IF file_path contains any($PRECURSOR_PATHS):
    PATH_FACTOR = -5    # Strong precursor signal
ELSE:
    PATH_FACTOR = 0
```

**Rationale**: Directory structure is the most reliable indicator (intentional organization).

### 3.4 Reference Factor (DISABLED - Performance)

**Original Design** (disabled due to performance):
```bash
# Count references across entire source tree
ref_count = grep -r -l "$(basename $file)" "$source_root" | wc -l

IF ref_count == 0:
    REF_FACTOR = -3    # No references = likely obsolete
ELSE IF ref_count >= 3:
    REF_FACTOR = +3    # Many references = actively used
ELSE:
    REF_FACTOR = 0     # 1-2 references = neutral
```

**Current Implementation** (performance optimization):
```bash
# Always return neutral to avoid expensive grep -r across 87GB source tree
pic_count_references() {
    echo "1"    # Neutral reference count
}
```

**Performance Data**:
- Original: 0.6s per file × 1464 files = ~15 minutes
- Optimized: Always returns instantly

---

## 4. File Processing Pipeline

### 4.1 Input Files

**MANIFEST.json Structure**:
```json
[
  {
    "filename": "STRAP.md",
    "extension": "md",
    "absolute_path": "/home/cam/4liod/addmail.3src/STRAP.md",
    "relative_path": "addmail.3src/STRAP.md",
    "size": 1234
  },
  ...
]
```

**Key Constraints**:
1. MANIFEST contains **1464 markdown files** from source
2. Step0 copies only files **< 10MB** to `build_nav/docs/`
3. Step0 **flattens directory structure** (no source paths preserved)
4. Step0 handles **duplicates** (same basename from different dirs)
5. Result: **~730 files** actually available for classification

### 4.2 Processing Strategy

**Problem**: Manifest has 1464 entries, but only ~730 unique files exist in build_nav/docs.

**Solution**: Two-phase processing
1. **Index Phase**: Build lookup table of all files in `build_nav/docs/` (ONE find operation)
2. **Classification Phase**: Iterate manifest, lookup files instantly, skip duplicates

**Lookup Table Implementation**:
```bash
# Phase 1: Build index (O(n) where n = 730)
declare -A file_lookup
while IFS= read -r filepath; do
    basename=$(basename "$filepath")
    # Store FIRST occurrence only (step0 behavior)
    if [[ -z "${file_lookup[$basename]:-}" ]]; then
        file_lookup[$basename]="$filepath"
    fi
done < <(find "$DOCSDIR" -name "*.md" -type f)

# Phase 2: Fast lookup (O(1) per lookup)
doc_file="${file_lookup[$fname]:-}"
```

**Deduplication Strategy**:
```bash
declare -A already_classified

for entry in manifest_entries; do
    fname=$(extract_filename "$entry")

    # Skip if already classified (duplicate basename in manifest)
    if [[ -n "${already_classified[$fname]:-}" ]]; then
        ((skipped++))
        continue
    fi

    # Mark as classified
    already_classified[$fname]="1"

    # Classify file...
done
```

### 4.3 Output Files

**PIC_DOC_MANIFEST.json Structure**:
```json
[
  {
    "filename": "CLAUDE.md",
    "relative_path": "CLAUDE.md",
    "absolute_path": "/home/cam/4liod/DOCS/build_nav/docs/CLAUDE.md",
    "pic_tier": "con",
    "pic_score": 3,
    "age_days": 15,
    "ref_count": 1,
    "content_signal": "con",
    "timestamp": "2025-11-01T22:30:00+00:00"
  },
  ...
]
```

**Symlink Structure**:
```
build_nav/links/pic/
├── pre/           # Precursor documents (symlinks)
│   ├── old_design.md -> ../../docs/old_design.md
│   └── archived_spec.md -> ../../docs/archived_spec.md
├── int/           # Intermediate documents (symlinks)
│   ├── draft_api.md -> ../../docs/draft_api.md
│   └── wip_migration.md -> ../../docs/wip_migration.md
└── con/           # Contemporary documents (symlinks)
    ├── CLAUDE.md -> ../../docs/CLAUDE.md
    └── README.md -> ../../docs/README.md
```

---

## 5. Performance Specifications

### 5.1 Target Performance

| Operation | Target | Measured | Status |
|-----------|--------|----------|--------|
| File indexing | < 1s | 0.5s | ✅ |
| Classification (730 files) | < 5s | ~2s | ✅ |
| Reference counting | < 10s | DISABLED | ⚠️ |
| Total step0.5 runtime | < 10s | ~2s | ✅ |

### 5.2 Scalability

- **Current**: 1464 manifest entries, 730 actual files
- **Expected Max**: 5000 manifest entries, 2000 actual files
- **Projected Runtime**: ~5 seconds (linear scaling)

---

## 6. Error Handling

### 6.1 Expected Conditions

| Condition | Handling | Impact |
|-----------|----------|--------|
| File not in build_nav/docs | Silent skip, increment `skipped` | Normal (734 files) |
| Duplicate basename in manifest | Skip, mark as processed | Normal (multiple sources) |
| File unreadable | Silent skip | Rare |
| Classification function fails | Use fallback tier "int" | Graceful degradation |
| JSON generation error | Log warning, continue | Report at end |

### 6.2 Validation

**Manifest Validation**:
```bash
# After generation, validate JSON structure
if jq empty "$PIC_MANIFEST" 2>/dev/null; then
    echo "✅ PIC manifest JSON is valid"
else
    echo "⚠️ Warning: PIC manifest JSON may be malformed"
    exit 1
fi
```

**Statistics Validation**:
```bash
# Ensure counts match
total_classified = pre_count + int_count + con_count
assert total_classified + skipped == total_manifest_entries
```

---

## 7. Integration with phase_doc.sh

### 7.1 Workflow Position

```
Step 0:  Copy docs to build_nav/docs (filter >10MB)
Step 1:  Generate MANIFEST.json (1464 markdown files)
──────────────────────────────────────────────────
Step 0.5: PIC Classification (NEW - OPTIONAL)     ← HERE
         Input:  MANIFEST.json
         Process: 730 files in build_nav/docs
         Output: PIC_DOC_MANIFEST.json
──────────────────────────────────────────────────
Step 2:  Extract markdown structure / Twin JSON
Step 3:  Create temporal symlinks (Roman numerals)
Step 3.5: Create PIC symlinks (NEW - OPTIONAL)    ← HERE
Step 4:  Build JSON tree
Step 5:  Build index.html
Step 6:  Validate
```

### 7.2 Flag Integration

**Usage**:
```bash
./phase_doc.sh build ../ --pic-classify
./phase_doc.sh build ../ --twin-json --pic-classify
./phase_doc.sh build ../ --depth 3 --pic-classify
```

**Implementation**:
```bash
# In phase_doc.sh
PIC_CLASSIFY="false"

case "$1" in
    --pic-classify)
        PIC_CLASSIFY="true"
        shift
        ;;
esac

# After step1
if [[ "$PIC_CLASSIFY" == "true" ]]; then
    step "Step 0.5: PIC Classification (Ultrathink)"
    bash "$ROOT/step0.5_pic_classify_docs.sh" "$OUT/MANIFEST.json" "$OUT" "$SOURCE"
fi

# After step3
if [[ "$PIC_CLASSIFY" == "true" ]]; then
    step "Step 3.5: PIC Symlinks"
    bash "$ROOT/step3.5_create_pic_symlinks.sh" "$OUT"
fi
```

---

## 8. Testing Strategy

### 8.1 Unit Tests

**Test Files**:
```bash
# Create test files with known characteristics
test_old.md       # age > 180 days, expect "pre"
test_wip.md       # contains "WIP", expect "int"
test_current.md   # age < 30 days, expect "con"
ARCHIVE/old.md    # in ARCHIVE/, expect "pre"
```

**Test Classification**:
```bash
# Test individual functions
source lib_pic_ultrathink.sh

assert pic_file_age_days "test_old.md" > 180
assert pic_analyze_content "test_wip.md" == "int"
assert pic_classify_file "test_current.md" == "con"
```

### 8.2 Integration Tests

**Full Pipeline Test**:
```bash
# Run step0.5 on test MANIFEST
bash step0.5_pic_classify_docs.sh test_MANIFEST.json test_build ../test_source

# Validate output
assert -f test_build/PIC_DOC_MANIFEST.json
assert jq length test_build/PIC_DOC_MANIFEST.json == expected_count
assert -d test_build/links/pic/{pre,int,con}
```

### 8.3 Performance Tests

**Benchmark**:
```bash
# Time full classification
time bash step0.5_pic_classify_docs.sh MANIFEST.json build_nav ../

# Should complete in < 10 seconds
```

---

## 9. Future Enhancements

### 9.1 Planned Features

1. **Reference Counting Optimization**
   - Pre-build reference index during step1
   - Store in `REFERENCE_INDEX.json`
   - Fast lookup during step0.5 classification

2. **Manual Override Support**
   - Read `.pic` sidecar files
   - Allow manual tier assignments
   - Syntax: `tier=con` in `.pic` file

3. **Machine Learning Classification**
   - Train on manually classified corpus
   - Use content embeddings for similarity
   - Hybrid: ML + heuristics

4. **Temporal Tracking**
   - Track tier transitions over time
   - Detect documents becoming obsolete
   - Auto-archive after X days in "pre"

### 9.2 Deferred Features

1. **Cross-reference Analysis** (too slow)
2. **Git History Integration** (assumes git repo)
3. **Content Similarity Clustering** (complex)

---

## 10. Debugging Guide

### 10.1 Common Issues

**Issue**: No files classified (all skipped)
```bash
# Verify files exist
ls -la build_nav/docs/*.md | wc -l    # Should be ~730

# Check MANIFEST
jq '.[] | select(.extension == "md") | .filename' MANIFEST.json | head -5

# Debug lookup table
bash -x step0.5_pic_classify_docs.sh ... 2>&1 | grep "file_lookup"
```

**Issue**: Script hangs/slow
```bash
# Identify bottleneck
time bash step0.5_pic_classify_docs.sh ...

# Check if reference counting is enabled (should be disabled)
grep "pic_count_references" lib_pic_ultrathink.sh
```

**Issue**: Invalid JSON output
```bash
# Validate JSON
jq empty PIC_DOC_MANIFEST.json

# Check for special characters in content
jq -r '.[] | .content_signal' PIC_DOC_MANIFEST.json | grep -E '[^a-z_]'
```

### 10.2 Verbose Mode

**Enable Debug Output**:
```bash
# In step0.5_pic_classify_docs.sh
set -x    # Trace all commands

# Or run manually
bash -x step0.5_pic_classify_docs.sh ... 2>&1 | tee debug.log
```

---

## 11. API Reference

### 11.1 lib_pic_ultrathink.sh

**Functions**:
```bash
pic_file_age_days "$file"
# Returns: age in days (integer)

pic_count_references "$file" "$search_root"
# Returns: reference count (always 1 - optimized)

pic_analyze_content "$file"
# Returns: "pre" | "int" | "con" | "neutral"

pic_classify_file "$file" "$build_dir" "$search_root"
# Returns: "pre" | "int" | "con"

pic_calculate_score "$file" "$build_dir" "$search_root"
# Returns: score (integer, -999 for forced int)
```

### 11.2 step0.5_pic_classify_docs.sh

**Usage**:
```bash
./step0.5_pic_classify_docs.sh MANIFEST.json build_dir/ source_dir/
```

**Arguments**:
- `$1`: Path to MANIFEST.json
- `$2`: Build directory (contains docs/)
- `$3`: Source directory root (for reference counting)

**Outputs**:
- `$2/PIC_DOC_MANIFEST.json` (classification results)
- Statistics to stdout

### 11.3 step3.5_create_pic_symlinks.sh

**Usage**:
```bash
./step3.5_create_pic_symlinks.sh build_dir/
```

**Arguments**:
- `$1`: Build directory (contains PIC_DOC_MANIFEST.json and docs/)

**Outputs**:
- `$1/links/pic/{pre,int,con}/` (symlink directories)

---

## 12. Glossary

| Term | Definition |
|------|------------|
| **PIC** | Precursor-Intermediary-Contemporary (evolutionary tiers) |
| **Ultrathink** | Heuristic-based automated classification |
| **Tier** | Evolutionary classification level (pre/int/con) |
| **Score** | Weighted sum of classification factors |
| **MANIFEST** | JSON catalog of all source files |
| **Sidecar file** | `.pic` file alongside document with metadata |
| **Lookup table** | Bash associative array for O(1) file lookups |
| **Deduplication** | Handling multiple manifest entries for same file |

---

**End of Specification**

Next Steps:
1. Review this specification for completeness
2. Identify implementation gaps in current code
3. Refactor step0.5_pic_classify_docs.sh to match spec exactly
4. Add debugging output as specified in §10
5. Run integration tests as specified in §8.2
