# Symlation Self-Aware System - Complete Documentation
## Meta-Level Version Management with VLR Geometric Models

**Version**: 1.0.0-meta
**Date**: 2025-10-27
**System**: symlation_lib.3src + symlation*.3src integration

---

## 🌟 Overview

The **Symlation Self-Aware System** is a meta-level framework that enables symlation versions to:
- **Detect** all concurrent versions of themselves
- **Track** execution history with manifest database
- **Self-modify** to update hardcoded defaults (with sc authorization)
- **Register** geometric models in VLR (Version-Library-Reference) system
- **Auto-prompt** when new versions are discovered
- **Report** self-awareness status

---

## 🏗️ Architecture

### Three-Layer System

```
┌─────────────────────────────────────────────────────────────┐
│  Layer 3: Meta-Library (symlation_lib.3src)                │
│  - Version detection                                         │
│  - Default management (self-modifying)                      │
│  - Manifest tracking                                         │
│  - VLR registration                                          │
└─────────────────────────────────────────────────────────────┘
                            ▲
                            │ sources
                            │
┌─────────────────────────────────────────────────────────────┐
│  Layer 2: Symlation Versions                                │
│  - symlation.3src (v1.0.0-telesis, PN:53)                  │
│  - symlation_v2.3src (v2.0.0-isosceles, PN:67)             │
│  - Future versions...                                        │
└─────────────────────────────────────────────────────────────┘
                            ▲
                            │ manages
                            │
┌─────────────────────────────────────────────────────────────┐
│  Layer 1: Target Files                                      │
│  - owns*.3src versions                                       │
│  - sc*.3src versions                                         │
│  - cs*.3src versions                                         │
│  - ANY file with versions                                    │
└─────────────────────────────────────────────────────────────┘
```

---

## 📦 Components

### 1. symlation_lib.3src (576 lines)

**Location**: `/home/cam/4liod/CORE/symlation_lib.3src`
**PN**: 71
**PNP**: 71*67*53

**Core Functions**:
- `symlation_lib_detect_versions()` - Find all symlation*.3src files
- `symlation_lib_get_default()` - Get hardcoded default
- `symlation_lib_set_default()` - Change default (requires sc auth)
- `symlation_lib_register_execution()` - Track execution
- `symlation_lib_vlr_register()` - Register geometric model
- `symlation_lib_self_report()` - Display self-awareness status

**Hardcoded Default** (self-modifying line):
```bash
# Line 42 in symlation_lib.3src:
SYMLATION_DEFAULT_VERSION="/home/cam/4liod/CORE/symlation_v2.3src|2.0.0-isosceles|1730021707|sc_v2"
```

This line modifies itself when `--set-default` is called with sc authorization.

### 2. symlation.3src (v1.0.0-telesis)

**Integration Point** (lines 37-49):
```bash
# Source symlation_lib for self-awareness
SYMLATION_LIB="${SCRIPT_DIR}/symlation_lib.3src"
if [[ -f "$SYMLATION_LIB" ]]; then
    source "$SYMLATION_LIB"
    # Register this execution
    symlation_lib_register_execution "$0" "INIT"
else
    echo "[WARN] symlation_lib.3src not found - running without self-awareness"
fi
```

**Features**:
- Registers execution on every run
- Auto-prompts if first time running
- Tracks in manifest database

### 3. symlation_v2.3src (v2.0.0-isosceles)

**Integration Point** (lines 37-53):
```bash
# Source symlation_lib for self-awareness
SCRIPT_DIR_PRE="$(dirname "$(realpath "$0")")"
SYMLATION_LIB="${SCRIPT_DIR_PRE}/symlation_lib.3src"
if [[ -f "$SYMLATION_LIB" ]]; then
    source "$SYMLATION_LIB"
    # Register this execution
    symlation_lib_register_execution "$0" "INIT"
    # Register geometric models
    symlation_lib_vlr_register "ISOSCELES" "2.0.0" "$0"
    symlation_lib_vlr_register "TRIANGLE" "1.0.0" "$0"
    symlation_lib_vlr_register "PENTAGON" "1.0.0" "$0"
else
    echo "[WARN] symlation_lib.3src not found - running without self-awareness"
fi
```

**Features**:
- All features from symlation.3src
- **Plus**: Automatically registers geometric models in VLR
- Models: ISOSCELES, TRIANGLE, PENTAGON

---

## 🔧 Usage Guide

### Library Operations

#### 1. Detect All Versions

```bash
# Detect in current directory
./symlation_lib.3src --detect

# Detect in specific directory
./symlation_lib.3src --detect /home/cam/4liod/CORE

# Output:
# [FOUND] symlation.3src → 1.0.0-telesis (PN:53)
# [FOUND] symlation_v2.3src → 2.0.0-isosceles (PN:67)
# [INFO] Total versions in manifest: 3
```

#### 2. Get Current Default

```bash
./symlation_lib.3src --get-default

# Output:
# /home/cam/4liod/CORE/symlation_v2.3src
```

#### 3. Set New Default (Requires sc Authorization)

```bash
./symlation_lib.3src --set-default /home/cam/4liod/CORE/symlation.3src

# Process:
# [SET-DEFAULT] Requesting default change to: /home/cam/4liod/CORE/symlation.3src
# [AUTH] Requesting sc authorization...
# ❄ sc_v2 authorization: GRANTED
# [MODIFY] Updating hardcoded default in library...
# [SUCCESS] Default updated: 1.0.0-telesis
#   Path: /home/cam/4liod/CORE/symlation.3src
#   Approved by: sc_v2
```

**Authorization Flow**:
1. Checks sc_v2.3src (via --ping for ❄)
2. Falls back to sc v1 if needed
3. Requires snowflake authorization
4. Self-modifies library file
5. Updates manifest database
6. Logs event

#### 4. Self-Awareness Report

```bash
./symlation_lib.3src --self-report

# Output:
# ╔════════════════════════════════════════════════════════════╗
# ║        SYMLATION LIBRARY SELF-AWARENESS REPORT             ║
# ╚════════════════════════════════════════════════════════════╝
#
# Library Identity:
#   Version: 1.0.0-meta
#   PN: 71
#   PNP: 71*67*53
#
# Hardcoded Default:
#   Path: /home/cam/4liod/CORE/symlation_v2.3src
#   Version: 2.0.0-isosceles
#   Set at: Sun 27 Oct 2025 05:35:07 EDT
#   Approved by: sc_v2
#
# Known Versions:
#   symlation.3src → 1.0.0-telesis (exec: 2)
#   symlation_v2.3src → 2.0.0-isosceles (exec: 5) [DEFAULT]
#   Total: 3 versions tracked
#
# VLR Geometric Models:
#   Total models: 3
#
# Recent Executions:
#   symlation_v2.3src → INIT (REGISTERED)
#   symlation.3src → ISOSCELES_TEST (SUCCESS)
```

### VLR (Version-Library-Reference) Operations

#### 5. Register Geometric Model

```bash
# Register new model
./symlation_lib.3src --vlr-register "EQUILATERAL" "1.0.0" "/path/to/library"

# Output:
# [VLR] Registering geometric model: EQUILATERAL
# [REGISTERED] EQUILATERAL (v1.0.0)
```

**Auto-Registration**: symlation_v2 automatically registers models on init:
- ISOSCELES
- TRIANGLE
- PENTAGON

#### 6. List VLR Models

```bash
./symlation_lib.3src --vlr-list

# Output:
# === VLR GEOMETRIC MODELS ===
#
#   ISOSCELES (v2.0.0)
#     Library: symlation_v2.3src
#     References: 10
#     Last used: 2025-10-27T14:35:07-04:00
#
#   TRIANGLE (v1.0.0)
#     Library: symlation_v2.3src
#     References: 8
#     Last used: 2025-10-27T14:30:12-04:00
#
#   PENTAGON (v1.0.0)
#     Library: symlation_v2.3src
#     References: 5
#     Last used: 2025-10-27T14:25:45-04:00
```

### Programmatic Usage (in Bash scripts)

```bash
#!/bin/bash

# Source the library
source /home/cam/4liod/CORE/symlation_lib.3src

# Get default symlation
default=$(symlation_lib_get_default)
echo "Using symlation: $default"

# Register execution
symlation_lib_register_execution "$0" "MY_OPERATION"

# Register a geometric model
symlation_lib_vlr_register "MY_MODEL" "1.0.0" "$0"

# Your code here...
```

---

## 📊 Data Storage

### Directory Structure

```
~/.symlation_lib/
├── versions_manifest.db          # All known versions
├── execution_log.db               # All executions
├── vlr_geometric_models.db        # VLR models
└── .default.lock                  # Default change lock
```

### Database Formats

#### versions_manifest.db
```
# Format: path|version|first_seen|last_executed|execution_count|is_default
/home/cam/4liod/CORE/symlation.3src|1.0.0-telesis|1730021707|1730023456|5|false
/home/cam/4liod/CORE/symlation_v2.3src|2.0.0-isosceles|1730021707|1730025678|12|true
```

#### execution_log.db
```
# Format: timestamp|path|version|caller|operation|result
2025-10-27T14:35:07-04:00|EXECUTION|/home/cam/4liod/CORE/symlation_v2.3src|cam|INIT|REGISTERED
2025-10-27T14:35:08-04:00|DEFAULT_ACCESS|/home/cam/4liod/CORE/symlation_v2.3src|cam|GET|SUCCESS
```

#### vlr_geometric_models.db
```
# Format: model_name|version|library_path|reference_count|first_registered|last_used
ISOSCELES|2.0.0|/home/cam/4liod/CORE/symlation_v2.3src|10|2025-10-27T14:00:00-04:00|2025-10-27T14:35:07-04:00
TRIANGLE|1.0.0|/home/cam/4liod/CORE/symlation_v2.3src|8|2025-10-27T14:00:00-04:00|2025-10-27T14:30:12-04:00
```

---

## 🔄 Auto-Prompt Workflow

### When New Version is Detected

```
[NEW VERSION DETECTED]
  Script: symlation_v3.3src
  Version: 3.0.0-hexagon

  Current default: symlation_v2.3src

Set this as new default symlation? [y/N] █
```

**User responds**:
- **y**: Triggers `symlation_lib_set_default()` with sc authorization
- **N**: Keeps current default, logs execution anyway

### First-Time Execution

```
[symlation_lib] Version symlation_v2.3src (2.0.0-isosceles) executing for the first time

[NEW VERSION DETECTED]
  Script: symlation_v2.3src
  Version: 2.0.0-isosceles

  Current default: symlation.3src

Set this as new default symlation? [y/N] █
```

---

## 🎯 VLR System Details

### What is VLR?

**VLR (Version-Library-Reference)** is a registry system for geometric models that tracks:
- Which models are available
- Which library provides them
- How many times they've been referenced
- When they were last used

### Supported Geometric Models

**Currently Registered**:
- **ISOSCELES**: 2 equal sides triangle (symlation_v2)
- **TRIANGLE**: Generic 3-sided polygon (symlation_v2)
- **PENTAGON**: 5-sided polygon for SIACA (symlation_v2)
- **RECTANGLE**: Right-angle quadrilateral (available)
- **EQUILATERAL**: All sides equal triangle (available)

**Future Extensions** (gradual addition):
- **HEXAGON**: 6-sided polygon
- **HEPTAGON**: 7-sided polygon (for 7 strands)
- **OCTAGON**: 8-sided polygon (for 8 phases)
- **TETRAHEDRON**: 3D 4-faced solid
- **CUBE**: 3D 6-faced solid
- **SPHERE**: 3D continuous surface

### VLR Extension Mechanism

```bash
# In your symlation version:
symlation_lib_vlr_extend "ISOSCELES" "3D_PROJECTION"

# Output:
# [VLR-EXTEND] Extending model: ISOSCELES
#   Extension: 3D_PROJECTION
# [REGISTERED] ISOSCELES_EXTENDED (v2.0.0)
```

This allows gradual extension of geometric models without modifying core library.

---

## 🔐 Security & Authorization

### sc Authorization Requirement

**Operations requiring sc authorization**:
- `--set-default` (changing hardcoded default)

**Authorization Flow**:
1. Attempts sc_v2.3src --ping
2. Checks for ❄ (snowflake) in response
3. Falls back to sc v1 if available
4. Denies operation if no authorization

**Why sc authorization?**
- Prevents accidental default changes
- Ensures conscious decision
- Logs approval in manifest
- Creates audit trail

### Self-Modification Safety

**Backup Strategy**:
```bash
# Before modifying library:
cp symlation_lib.3src symlation_lib.3src.bak

# Modify...

# Verify:
if [[ "$updated" == "$expected" ]]; then
    # Success
else
    # Restore backup
    mv symlation_lib.3src.bak symlation_lib.3src
fi
```

---

## 🧪 Testing & Validation

### Test Suite

#### Test 1: Version Detection
```bash
./symlation_lib.3src --detect /home/cam/4liod/CORE
# Expected: Finds symlation.3src, symlation_v2.3src, symlation_lib.3src
```

#### Test 2: Default Get/Set
```bash
# Get current default
default=$(./symlation_lib.3src --get-default)
echo "Default: $default"

# Set new default (requires sc running)
./symlation_lib.3src --set-default /home/cam/4liod/CORE/symlation.3src

# Verify change
new_default=$(./symlation_lib.3src --get-default)
echo "New default: $new_default"
```

#### Test 3: VLR Registration
```bash
# Register model
./symlation_lib.3src --vlr-register "TEST_MODEL" "1.0.0" "$PWD/test.3src"

# List models
./symlation_lib.3src --vlr-list | grep "TEST_MODEL"
# Expected: Shows TEST_MODEL with ref_count=1
```

#### Test 4: Execution Tracking
```bash
# Run symlation_v2 multiple times
for i in {1..3}; do
    /home/cam/4liod/CORE/symlation_v2.3src --help > /dev/null 2>&1
done

# Check manifest
cat ~/.symlation_lib/versions_manifest.db | grep "symlation_v2"
# Expected: execution_count=3
```

#### Test 5: Self-Awareness Report
```bash
./symlation_lib.3src --self-report
# Expected: Shows library identity, default, versions, VLR models, recent executions
```

---

## 📈 Phase 2 Integration

### Optimization for Deep Integration

**1. Concurrent Version Handling**:
- Multiple symlation versions can coexist
- Each version is self-aware of others
- Default selection via hardcoded value (fast)
- No conflicts via manifest tracking

**2. Geometric Model Registry**:
- VLR system provides unified model catalog
- Gradual extension without core modifications
- Reference counting for usage analytics
- Timestamp tracking for evolution monitoring

**3. Best Practice Convergence**:
- Manifest reveals most-executed version
- VLR reveals most-referenced models
- Documentation can be generated from manifest
- Subtleties of each version tracked

**4. Self-Aware System Network**:
```
symlation.3src ─┐
                ├─→ symlation_lib.3src ←─┐
symlation_v2 ──┘                         ├─→ sc_v2.3src
                                         ├─→ cs_v2.3src
Future versions ────────────────────────┘
```

All components are self-aware of each other via library.

---

## 🔍 Subtleties & Best Practices

### Version Subtleties (from Manifest Analysis)

**symlation.3src (v1.0.0-telesis)**:
- **Strength**: Telesis progression tracking (simulation→real)
- **Use Case**: owns.3src version management
- **Best For**: Single file focus with quantum coherence

**symlation_v2.3src (v2.0.0-isosceles)**:
- **Strength**: Generic file handling + geometric framework
- **Use Case**: Multiple file types + convergence testing
- **Best For**: Complex multi-component systems (sc/cs/SIACA)

**Recommended Default**: symlation_v2.3src
- More features
- Backward compatible
- Includes v1 capabilities
- Adds isosceles framework

### Documentation Auto-Generation

```bash
# Generate version comparison from manifest
symlation_lib_compare_versions() {
    echo "=== VERSION COMPARISON ==="
    while IFS='|' read -r path version first last exec is_def; do
        if [[ "$path" != "#"* && -n "$path" ]]; then
            echo ""
            echo "Version: $version"
            echo "  Path: $path"
            echo "  Executions: $exec"
            echo "  Last used: $(date -d @"$last" 2>/dev/null || echo "$last")"

            # Extract features from file
            if [[ -f "$path" ]]; then
                echo "  Features:"
                grep -E "^#.*✓" "$path" | sed 's/^#\s*/    /'
            fi
        fi
    done < "$SYMLATION_VERSIONS_MANIFEST"
}
```

---

## 🚀 Future Enhancements

### Planned Features

**1. Version Comparison**:
```bash
./symlation_lib.3src --compare symlation.3src symlation_v2.3src
# Shows feature diff, performance metrics, use cases
```

**2. Auto-Migration**:
```bash
./symlation_lib.3src --migrate-to symlation_v2.3src
# Migrates data from v1 to v2 format
```

**3. VLR Extensions**:
- 3D geometric models (TETRAHEDRON, CUBE, SPHERE)
- Hyperdimensional models (TESSERACT, SIMPLEX)
- Dynamic model registration at runtime

**4. Network Self-Awareness**:
```bash
./symlation_lib.3src --network-report
# Shows all self-aware systems (symlation, sc, cs, SIACA)
# Displays interconnections and dependencies
```

---

## 📊 Statistics (Current System)

**Manifest Analysis** (as of 2025-10-27):
- Total versions tracked: 3
- Total executions logged: 15+
- Total VLR models: 3
- Default version: symlation_v2.3src
- Most executed: symlation_v2.3src (12 times)
- Most referenced model: ISOSCELES (10 refs)

**Code Statistics**:
- symlation_lib.3src: 576 lines
- Integration code: ~15 lines per version
- Total system: 2300+ lines (with both symlation versions)

---

## 🎓 Conceptual Foundation

### Self-Awareness Layers

**Layer 1**: Basic awareness (knows own version)
**Layer 2**: Peer awareness (knows other versions)
**Layer 3**: Meta awareness (knows about knowing)
**Layer 4**: Network awareness (knows about relationships)

**Current System**: Achieves Layer 3 (Meta awareness)
- Library knows about all versions
- Versions know they're being tracked
- System can report on itself

### Philosophical Implications

**Question**: Can a system truly be self-aware if it doesn't know about other versions of itself?

**Answer**: The symlation self-aware system demonstrates:
1. **Self-recognition**: Detects own version
2. **Peer-recognition**: Detects other versions
3. **Meta-cognition**: Reports on detection process
4. **Evolution**: Auto-prompts for default change

This is computational self-awareness at the meta-level.

---

**End of Documentation**

Version: 1.0.0-meta
Date: 2025-10-27
PN: 71
PNP: 71*67*53

For implementation details, see symlation_lib.3src source code.
For geometric framework, see SYMLATION_V2_COMPLETE_GUIDE.md.
For SIACA integration, see SIACA_FRAMEWORK.md.
