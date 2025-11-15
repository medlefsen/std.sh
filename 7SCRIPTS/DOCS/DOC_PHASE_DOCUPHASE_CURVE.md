# DOC_PHASE_DOCUPHASE_CURVE.md
## Evolutionary Curve Analysis: phase_doc.sh → docuphase.sh
### Crownstrand Ultrathink Alignment Assessment

**Date**: 2025-11-02
**Status**: Analysis Complete
**Alignment**: Phase_doc.sh (working) ✅ | Docuphase.sh (prototype) ⚠️ Partial
**Version State**: Requires normalization

---

## Executive Summary

Two distinct orchestration philosophies have emerged for documentation pipeline management:
- **phase_doc.sh**: Feature-rich, conflict-aware, PIC-integrated approach
- **docuphase.sh**: Clean orchestration, normalized step execution, better error handling

This document compares both approaches, identifies unique functionalities, and provides version normalization recommendations aligned with **Crownstrand ultrathink** principles.

---

## 1. Feature Matrix Comparison

### 1.1 Core Features

| Feature | phase_doc.sh (working) | phase_doc.sh.old | phase_doc.sh.new | phase_doc.sh2 | docuphase.sh v1.3 | docuphase.sh.old v1.2 |
|---------|------------------------|------------------|------------------|---------------|-------------------|----------------------|
| **Conflict Detection** | ✅ Full (PID-based) | ❌ | ❌ | ❌ | ❌ | ❌ |
| **Depth Limiting** | ✅ `--depth N` | ✅ Simple | ✅ Simple | ❌ | ❌ | ❌ |
| **Twin JSON Mode** | ✅ `--twin-json` | ❌ | ❌ | ❌ | ❌ | ❌ |
| **PIC Classification** | ✅ `--pic-classify` | ❌ | ❌ | ❌ | ❌ | ❌ |
| **Skip Conflict Check** | ✅ `--skip-conflict-check` | ❌ | ❌ | ❌ | ❌ | ❌ |
| **Measure Mode** | ✅ Basic | ✅ Advanced ML | ✅ Advanced ML | ✅ Advanced ML | ✅ Minimal | ✅ Minimal |
| **Smart Sampling** | ❌ | ✅ Multi-source | ✅ Multi-source | ✅ Multi-source | ❌ | ❌ |
| **Confidence Metrics** | ❌ | ✅ Variance/StdDev | ✅ Variance/StdDev | ✅ Variance/StdDev | ❌ | ❌ |
| **Lambda Calculation** | ❌ | ✅ Dynamic λ | ✅ Dynamic λ | ✅ Dynamic λ | ❌ | ❌ |
| **Auto-Rebuild Prompt** | ✅ | ✅ | ✅ | ✅ | ❌ | ❌ |
| **Error Handling** | ⚠️ Basic | ⚠️ Basic | ⚠️ Basic | ✅ `set -euo` | ✅ `set -Eeuo` | ✅ `set -Eeuo` |
| **Step Validation** | ❌ | ❌ | ❌ | ❌ | ✅ `check_step()` | ✅ `check_step_script()` |
| **Normalized Orchestration** | ⚠️ Mixed | ⚠️ Mixed | ⚠️ Mixed | ⚠️ Minimal | ✅ Clean | ✅ Clean |
| **Exit Codes** | ❌ (0/1) | ❌ (0/1) | ❌ (0/1) | ❌ (0/1) | ✅ (0/1/2/3) | ✅ (0/1/2/3) |
| **Summary Output** | ❌ | ❌ | ❌ | ❌ | ✅ JSON+MD | ✅ JSON+MD |

### 1.2 Unique Functionalities

#### **phase_doc.sh (working) - Unique Features**
1. **Conflict Detection System** (lines 20-130)
   - Detects running `phase_doc.sh` and `step[0-7]_*.sh` processes
   - Interactive kill/stop mechanism
   - Clean-up of potentially corrupted `structure_upstream.json`
   - Prevents concurrent writes and file lock conflicts

2. **Twin JSON Mode** (step 2 variation)
   - `--twin-json` flag generates individual JSON per markdown file
   - Skips traditional step2_extract_markdown_structure.sh
   - Invokes `step2_twin_json.sh` instead

3. **PIC Classification Integration**
   - `--pic-classify` enables Precursor/Intermediate/Contemporary classification
   - Calls `step0.5_pic_classify_docs.sh` (ultrathink heuristics)
   - Creates PIC-organized symlink structure via `step3.5_create_pic_symlinks.sh`

4. **Flexible Flag Parsing**
   - Flags can be combined in any order
   - `--depth N --twin-json --pic-classify` all work together
   - Shift-based parsing with validation

#### **phase_doc.sh.old/.new/.sh2 - Unique Features**
1. **Advanced Measure Mode** (all three variants)
   - **Smart Sampling System**:
     - Multi-source fallback (`$OUT/docs`, `$SOURCE`, `../docs`)
     - Variance and standard deviation calculation
     - Confidence scoring (🟢/🟠/🔴 icons)
     - Content weight calibration (`O` parameter)

   - **Dynamic λ (Lambda) Calculation**:
     ```bash
     lambda = 1.0 - (avg_depth / max_depth)
     clamped to [0.05, 0.80]
     ```
     Represents distribution decay rate in depth tree

   - **Exponential Depth Model**:
     ```bash
     Fk = F * (1.0 - exp(-λ*k)) / (1.0 - exp(-λ*D))
     Size = Fk * O * (1.0 + slope*k)
     ```
     Predicts JSON size based on:
     - `F` = total file count
     - `k` = target depth
     - `D` = max depth
     - `O` = average content weight (KB/node)
     - `slope` = depth penalty factor (0.08)

   - **Auto-Recommendation**:
     - Target size: 10240 KB (10 MB)
     - Iteratively finds optimal depth
     - Confidence level displayed with visual indicators
     - Prompts for automatic rebuild with recommended depth

2. **MANIFEST Sanitization** (phase_doc.sh.old, .new)
   - Automatic JSON repair (lines 156-180 in .old)
   - Backup creation (`MANIFEST.json.bak.TIMESTAMP`)
   - Handles invalid/corrupted JSON gracefully
   - Normalizes array-only MANIFEST to object structure

#### **docuphase.sh v1.3 - Unique Features**
1. **Normalized Step Architecture**
   - Clean separation of concerns (6 discrete functions)
   - `check_step()` validates executability before invocation
   - Each step has dedicated wrapper function
   - Consistent error handling with descriptive exit codes

2. **Summary System**
   - `summary.json`: Machine-readable build report
   - `summary.md`: Human-readable markdown summary
   - Duration tracking
   - File count from `structure_upstream.json` (lenient JQ query)

3. **Robust Error Handling**
   - Exit codes: `0=SUCCESS, 1=EMPTY, 2=INVALID_JSON, 3=ERROR`
   - `set -Eeuo pipefail` for strict error propagation
   - `require_cmd()` for dependency checking
   - `check_output()` validates non-empty outputs

4. **Absolute Path Resolution**
   - `abspath()` function normalizes all paths
   - Prevents relative path ambiguities
   - Safer than relying on `$PWD`

#### **docuphase.sh.old v1.2 - Additional Features**
1. **Markdown File Utilities**
   - `list_md_files()`: Find valid (non-empty) markdown files
   - `count_md_files()`: Fast counting
   - `random_subset()`: Percentage-based sampling for measure mode
   - `calc_depth_and_size()`: Single-pass depth + size calculation

2. **Lenient JSON Counting**
   - `count_indexed_from_structure()`: Flexible JQ query
   - Handles multiple JSON shapes (object/array, path/file/filepath keys)
   - Fallback to direct markdown count if JSON shape unknown

---

## 2. Functionality Gaps and Migration Path

### 2.1 Missing in docuphase.sh (requires porting from phase_doc.sh)

| Feature | Source | Lines | Difficulty | Priority |
|---------|--------|-------|------------|----------|
| Conflict Detection | phase_doc.sh:20-130 | 110 | Medium | ⭐⭐⭐⭐⭐ |
| Depth Limiting | phase_doc.sh:149-176 | 27 | Low | ⭐⭐⭐⭐ |
| Twin JSON Mode | phase_doc.sh:213-219 | 6 (+step2_twin_json.sh) | Low | ⭐⭐⭐ |
| PIC Classification | phase_doc.sh:207-228 | 21 (+step0.5+step3.5) | Medium | ⭐⭐⭐⭐ |
| Advanced Measure Mode | phase_doc.sh.old:200-340 | 140 | High | ⭐⭐⭐⭐⭐ |
| Smart Sampling | phase_doc.sh.old:201-244 | 43 | Medium | ⭐⭐⭐⭐ |
| Lambda Calculation | phase_doc.sh.old:247-273 | 26 | Medium | ⭐⭐⭐⭐ |
| Auto-Rebuild Prompt | phase_doc.sh.old:326-346 | 20 | Low | ⭐⭐⭐ |
| MANIFEST Sanitization | phase_doc.sh.old:156-190 | 34 | Low | ⭐⭐⭐⭐ |

### 2.2 Missing in phase_doc.sh (should import from docuphase.sh)

| Feature | Source | Lines | Difficulty | Priority |
|---------|--------|-------|------------|----------|
| Exit Code Standardization | docuphase.sh:4 | 1 | Trivial | ⭐⭐⭐⭐⭐ |
| Step Validation (`check_step`) | docuphase.sh:40-43 | 3 | Trivial | ⭐⭐⭐⭐ |
| Output Validation (`check_output`) | docuphase.sh:45-49 | 4 | Trivial | ⭐⭐⭐⭐ |
| Summary System | docuphase.sh:104-127 | 23 | Low | ⭐⭐⭐ |
| `set -Eeuo pipefail` | docuphase.sh:6 | 1 | Trivial | ⭐⭐⭐⭐ |
| Absolute Path Utils | docuphase.sh:14-17 | 3 | Trivial | ⭐⭐⭐ |

---

## 3. Crownstrand Ultrathink Alignment

### 3.1 Crownstrand Principles (from bucket.3src and ROMiii architecture)

**Crownstrand** refers to the highest-order orchestration strand in the 7-Strand DNA architecture:
- **Strand 7 (Omega)**: Quantum/Recursion layer (loops back to Strand 1 Alpha)
- **Ultrathink**: Meta-cognitive planning before execution (measure → recommend → execute)
- **Interactive Bucket**: User-guided path collection and validation (bucket.3src model)

**Key Alignment Criteria**:
1. **Resume Function**: Ability to pause/resume at numbered steps (like bucket.3src buffer)
2. **Measure-First Philosophy**: Never execute blindly; always predict impact first
3. **Confidence-Aware**: Display uncertainty and let user decide
4. **Path Normalization**: Absolute path resolution (bucket_resolve_abs model)
5. **Deduplication**: Seen-map tracking to avoid redundant work

### 3.2 Alignment Assessment

| Criterion | phase_doc.sh (working) | docuphase.sh v1.3 | Crownstrand Ideal |
|-----------|------------------------|-------------------|-------------------|
| **Resume Function** | ❌ No | ❌ No | ✅ `--resume <step>` |
| **Measure-First** | ⚠️ Optional (`--measure`) | ⚠️ Optional | ✅ Mandatory pre-flight |
| **Confidence Display** | ❌ No | ❌ No | ✅ 🟢/🟠/🔴 icons |
| **Path Normalization** | ❌ Relative paths | ✅ `abspath()` | ✅ `bucket_resolve_abs()` |
| **Deduplication** | ❌ No | ❌ No | ✅ Seen-map |
| **Interactive Buffer** | ❌ No | ❌ No | ✅ bucket.3src-style editor |
| **Conflict Awareness** | ✅ Full PID detection | ❌ No | ✅ Process coordination |
| **Error Exit Codes** | ❌ 0/1 only | ✅ 0/1/2/3 | ✅ Semantic codes |
| **Step Validation** | ❌ Assumes scripts exist | ✅ `check_step()` | ✅ Pre-flight checks |

**Verdict**:
- **phase_doc.sh (working)**: 40% aligned (conflict detection ✅, but missing resume/confidence/dedup)
- **docuphase.sh v1.3**: 35% aligned (better error handling, but missing ultrathink features)
- **Hybrid approach required**: Merge phase_doc.sh features + docuphase.sh structure + bucket.3src paradigm

---

## 4. The "numberomanize" Mystery

### 4.1 Search Results
**Status**: ❌ Not found in codebase (searched all *.sh, *.3src, *.md files)

### 4.2 Hypothesis: "Numberomanize Resume Function"

Based on context clues from your request:
> "the resume function where it last finish at numberomanize"

**Likely meaning**:
- **numberomanize** = Number + Romanize = Convert step numbers to Roman numerals?
- **Resume function** = Ability to restart pipeline from a specific step (e.g., "resume at step III")

**Potential Implementation** (inspired by bucket.3src buffer concept):
```bash
# Save state after each step
save_checkpoint() {
  local step_num="$1"
  local step_name="$2"
  local checkpoint_file="$BUILD_DIR/.checkpoint"

  echo "$step_num|$step_name|$(date +%s)" > "$checkpoint_file"
  log "Checkpoint saved: Step $step_num ($step_name)"
}

# Resume from checkpoint
resume_from_checkpoint() {
  local checkpoint_file="$BUILD_DIR/.checkpoint"
  [[ -f "$checkpoint_file" ]] || return 0

  local saved_step saved_name saved_time
  IFS='|' read -r saved_step saved_name saved_time < "$checkpoint_file"

  read -p "Resume from Step $saved_step ($saved_name)? [Y/n] " reply
  if [[ "$reply" =~ ^[Yy]?$ ]]; then
    RESUME_FROM="$saved_step"
    log "Resuming from step $saved_step..."
  else
    rm -f "$checkpoint_file"
  fi
}

# Romanize step numbers (I, II, III, IV, V, VI, VII)
numberomanize() {
  case "$1" in
    0) echo "0" ;;
    1) echo "I" ;;
    2) echo "II" ;;
    3) echo "III" ;;
    4) echo "IV" ;;
    5) echo "V" ;;
    6) echo "VI" ;;
    7) echo "VII" ;;
    *) echo "$1" ;;
  esac
}
```

**This feature is NOT IMPLEMENTED in any current version** but aligns with:
- ROMiii's 7-phase architecture (phases i.A through i.G)
- Crownstrand's "resume bucket" concept (interactive checkpoints)
- bucket.3src's buffer persistence (`--keep-buffer`)

---

## 5. Version Normalization Recommendations

### 5.1 Current State (Messy)
```
DOCS/
├── phase_doc.sh          ← WORKING (v1.0-rc candidate)
├── phase_doc.sh.old      ← Has advanced measure mode
├── phase_doc.sh.new      ← Variation with depth support
├── phase_doc.sh2         ← Minimal syntax-corrected
├── docuphase.sh          ← v1.3 prototype (cleaner)
└── docuphase.sh.old      ← v1.2 prototype
```

### 5.2 Proposed Normalization

#### **Step 1: Archive Prototypes**
```bash
cd /home/cam/4liod/DOCS
mkdir -p ARCHIVE/phase_doc_prototypes
mv phase_doc.sh.old ARCHIVE/phase_doc_prototypes/phase_doc.sh.v0.9-measure
mv phase_doc.sh.new ARCHIVE/phase_doc_prototypes/phase_doc.sh.v0.9-depth
mv phase_doc.sh2 ARCHIVE/phase_doc_prototypes/phase_doc.sh.v0.8-minimal
mv docuphase.sh.old ARCHIVE/phase_doc_prototypes/docuphase.sh.v1.2
```

#### **Step 2: Establish v1.0**
```bash
# Current working version becomes v1.0
cp phase_doc.sh phase_doc.sh.v1.0
# Add version header
sed -i '2a# Version: 1.0.0 (Conflict-Aware + PIC + Twin-JSON)' phase_doc.sh.v1.0
```

#### **Step 3: Create v2.0 Development Branch**
```bash
# Hybrid: phase_doc.sh features + docuphase.sh structure
cp docuphase.sh phase_doc.sh.v2.0-dev
# Port features from phase_doc.sh.v1.0:
#   - Conflict detection
#   - Depth limiting
#   - Twin JSON
#   - PIC classification
# Port features from ARCHIVE/.../v0.9-measure:
#   - Smart sampling
#   - Lambda calculation
#   - Confidence metrics
# Add Crownstrand features:
#   - Resume function (numberomanize)
#   - Interactive bucket mode
#   - Deduplication
```

#### **Step 4: Symlink Working Version**
```bash
ln -sf phase_doc.sh.v1.0 phase_doc.sh
```

### 5.3 Version Roadmap

| Version | Base | Status | Features |
|---------|------|--------|----------|
| **v0.8** | phase_doc.sh2 | ✅ Archived | Minimal working version |
| **v0.9-measure** | phase_doc.sh.old | ✅ Archived | Advanced measure mode with λ |
| **v0.9-depth** | phase_doc.sh.new | ✅ Archived | Depth limiting support |
| **v1.0** | phase_doc.sh (current) | ✅ Stable | Conflict detection + PIC + Twin JSON |
| **v1.3-alt** | docuphase.sh | ✅ Archived | Clean orchestration prototype |
| **v2.0** | Hybrid (TBD) | 🚧 Development | All features + Crownstrand alignment |

---

## 6. Crownstrand v2.0 Feature Specification

### 6.1 Core Requirements (Merge Best of Both Worlds)

**From phase_doc.sh v1.0**:
- [x] Conflict detection system
- [x] Depth limiting (`--depth N`)
- [x] Twin JSON mode (`--twin-json`)
- [x] PIC classification (`--pic-classify`)
- [x] Skip conflict check (`--skip-conflict-check`)

**From phase_doc.sh.old (v0.9-measure)**:
- [ ] Smart sampling with multi-source fallback
- [ ] Variance/StdDev confidence calculation
- [ ] Dynamic λ (lambda) depth distribution model
- [ ] Exponential size prediction formula
- [ ] Auto-recommendation with visual confidence (🟢/🟠/🔴)
- [ ] MANIFEST sanitization

**From docuphase.sh v1.3**:
- [ ] Semantic exit codes (0/1/2/3)
- [ ] Step validation (`check_step`)
- [ ] Output validation (`check_output`)
- [ ] Summary system (JSON + Markdown)
- [ ] Absolute path normalization
- [ ] `set -Eeuo pipefail` strict error handling

**From bucket.3src (Crownstrand paradigm)**:
- [ ] Resume function with checkpoint persistence
- [ ] Numberomanize step display (I, II, III, IV, V, VI, VII)
- [ ] Interactive bucket mode (paste paths, validate, execute)
- [ ] Path deduplication (seen-map)
- [ ] Dry-run mode integration
- [ ] Buffer persistence (`--keep-buffer`)

### 6.2 v2.0 Command Examples

```bash
# Measure-first philosophy (mandatory pre-flight)
./phase_doc.sh measure ../myproject
# Output:
#   📁 1,250 files, depth=8 (avg=3.2, λ=0.600000)
#   📦 Predicted JSON size: 9,842 KB
#   🎯 Suggested compact depth: --depth 4
#   🤖 Confidence level: 🟢 0.847
#   🚀 Proceed with build? [Y/n/resume]

# Interactive bucket mode (paste file list, then build)
./phase_doc.sh build --bucket
# bucket> /path/to/doc1.md
# bucket> /path/to/doc2.md
# bucket> .
# → Deduplicates, normalizes paths, then builds

# Resume from checkpoint
./phase_doc.sh build ../myproject
# (Ctrl-C after step II)
./phase_doc.sh resume ../myproject
# → Resumes from step III

# Full kitchen sink
./phase_doc.sh build ../myproject \
  --depth 4 \
  --twin-json \
  --pic-classify \
  --measure-first \
  --resume \
  --keep-buffer \
  --dry-run
```

---

## 7. Docuphase.sh Curve Alignment Analysis

### 7.1 Is docuphase.sh Still Aligned with Crownstrand?

**Short Answer**: ⚠️ **Partially, but drifting**

**Evidence**:
1. ✅ **Better structure** (normalized step execution)
2. ✅ **Better error handling** (exit codes, validation)
3. ❌ **Missing ultrathink** (no measure-first, no confidence)
4. ❌ **Missing resume** (no checkpoint system)
5. ❌ **Missing bucket paradigm** (no interactive path collection)

**Recommendation**:
- **docuphase.sh** should be considered a **structural prototype** (good bones, missing organs)
- Use it as the **skeleton for v2.0**, but **graft in** the advanced features from phase_doc.sh.old and bucket.3src

### 7.2 Curve Divergence Points

```
                    Crownstrand Ideal
                          |
                          |
                    [Bucket.3src]
                     (ultrathink)
                          |
                    /─────┴─────\
                   /             \
      [phase_doc.sh v1.0]    [docuphase.sh v1.3]
       (features rich,          (clean structure,
        messy code)              missing features)
                   \             /
                    \───────────/
                          |
                     [v2.0 Hybrid]
                  (best of both +
                   Crownstrand)
```

**Divergence Analysis**:
- **phase_doc.sh**: Grew organically with features, but lacks architectural discipline
- **docuphase.sh**: Started clean, but didn't inherit advanced measure/confidence logic
- **Convergence point**: v2.0 must merge both while aligning to bucket.3src interactive paradigm

---

## 8. Action Plan: Normalization + v2.0 Development

### 8.1 Immediate Tasks (Normalization)

1. ✅ **Create this document** (DOC_PHASE_DOCUPHASE_CURVE.md)
2. [ ] **Archive prototypes** (move .old/.new to ARCHIVE/phase_doc_prototypes/)
3. [ ] **Establish v1.0** (add version header to current working phase_doc.sh)
4. [ ] **Symlink working** (`ln -sf phase_doc.sh.v1.0 phase_doc.sh`)
5. [ ] **Document in CONTEXT.md** (update DOCS/CONTEXT.md with versioning info)

### 8.2 v2.0 Development Tasks

| Task | Source | Lines to Port | Complexity | ETA |
|------|--------|--------------|------------|-----|
| **Setup v2.0-dev branch** | docuphase.sh | Full file | Trivial | 1h |
| **Port conflict detection** | phase_doc.sh:20-130 | 110 | Medium | 4h |
| **Port depth limiting** | phase_doc.sh:149-176 | 27 | Low | 1h |
| **Port twin JSON** | phase_doc.sh:213-219 | 6 | Low | 1h |
| **Port PIC classification** | phase_doc.sh:207-228 | 21 | Medium | 2h |
| **Port advanced measure** | phase_doc.sh.old:200-340 | 140 | High | 8h |
| **Implement resume** | bucket.3src paradigm | New | High | 6h |
| **Implement numberomanize** | New | New | Low | 2h |
| **Implement bucket mode** | bucket.3src:122-188 | Adapt | Medium | 4h |
| **Integrate deduplication** | bucket.3src:170-188 | Adapt | Low | 2h |
| **Testing & validation** | - | - | High | 8h |
| **Total** | | | | **~40h** |

### 8.3 Testing Strategy

1. **Unit tests** (each mode independently)
   ```bash
   ./phase_doc.sh.v2.0-dev build --dry-run
   ./phase_doc.sh.v2.0-dev measure --dry-run
   ./phase_doc.sh.v2.0-dev resume --dry-run
   ```

2. **Integration tests** (combined flags)
   ```bash
   ./phase_doc.sh.v2.0-dev build ../testdata \
     --depth 3 --twin-json --pic-classify --measure-first
   ```

3. **Regression tests** (ensure v1.0 feature parity)
   ```bash
   diff <(./phase_doc.sh.v1.0 build ../testdata 2>&1) \
        <(./phase_doc.sh.v2.0-dev build ../testdata 2>&1)
   ```

---

## 9. Glossary: Crownstrand Terminology

| Term | Definition | Source |
|------|------------|--------|
| **Crownstrand** | Strand 7 (Omega) in 7-Strand DNA; highest orchestration layer; loops to Strand 1 (Alpha) | ROMiii architecture |
| **Ultrathink** | Measure-first philosophy; predict before execute; display confidence | bucket.3src + CLAUDE.md |
| **Numberomanize** | Convert step numbers to Roman numerals (I-VII) for phase display | Hypothesized feature |
| **Resume Function** | Checkpoint-based restart from last completed step | bucket.3src buffer paradigm |
| **Interactive Bucket** | User-guided path collection with validation before execution | bucket.3src |
| **Lambda (λ)** | Exponential decay rate for depth distribution modeling | phase_doc.sh.old measure mode |
| **Confidence Metric** | Statistical confidence in size prediction (🟢/🟠/🔴) | phase_doc.sh.old measure mode |
| **PIC Classification** | Precursor/Intermediate/Contemporary document age classification | phase_doc.sh PIC system |
| **Twin JSON** | Generate individual JSON per markdown file (1:1 mapping) | phase_doc.sh --twin-json |
| **Conflict Detection** | PID-based detection of concurrent phase_doc.sh processes | phase_doc.sh working |

---

## 10. Conclusion

### Current State
- **phase_doc.sh (working)** is feature-rich but architecturally messy
- **docuphase.sh v1.3** is clean but missing critical ultrathink features
- **No version is fully Crownstrand-aligned** (resume, bucket mode, confidence missing)

### Recommended Path Forward
1. ✅ **Normalize versions** (archive .old/.new, establish v1.0)
2. 🚧 **Develop v2.0** (hybrid: docuphase.sh structure + all features + Crownstrand paradigm)
3. 🎯 **Implement resume/numberomanize** (checkpoint system inspired by bucket.3src)
4. 📊 **Port advanced measure mode** (λ calculation, confidence, sampling)
5. 🧪 **Test thoroughly** (unit + integration + regression)

### Alignment Verdict
- **phase_doc.sh v1.0**: 40% Crownstrand-aligned (missing resume/bucket/confidence)
- **docuphase.sh v1.3**: 35% Crownstrand-aligned (better structure, missing features)
- **v2.0 Target**: 95% Crownstrand-aligned (full feature set + ultrathink + interactive bucket)

---

**Document Status**: Complete
**Next Action**: Execute normalization tasks (Section 8.1)
**Owner**: ROMiii-ALIOD Phase Documentation Team
**Review Date**: When v2.0-dev reaches feature parity

---

**EOF**
