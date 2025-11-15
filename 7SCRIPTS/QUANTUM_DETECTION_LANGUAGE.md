# Quantum Detection Language (QDL) - Sophisticated Path Analysis
**Date**: 2025-11-14
**Purpose**: Predictive detection system for quantum leap scenarios
**Integration**: Bristlecone + Symlation + smcompress workflows

---

## Executive Summary

QDL is a **predictive detection system** that analyzes paths BEFORE processing to identify:
- **Quantum leaps** (recursive sandbox nesting)
- **Symlink permutations** (bristlecone forests)
- **False positives** (session names containing "/sandbox/")
- **Workflow intentions** (breaking vs creating symlinks)
- **Context differences** (3src SSH vs cam xterminal)

---

## Part 1: The Fascinating "/sandbox/" Session Name Case

### Discovery Context

**Scenario**: Session directory named `/session-mysandbox/` or `/data-sandbox-testing/`

**Problem**: Simple pattern `/sandbox/` might match within directory names, creating **false positives**:

```bash
Path: /home/data-sandbox-test/session-default/sandbox/repo-001/file.txt
                    └────┬────┘              └──┬──┘
                   Contains "sandbox"     Real sandbox
                   but NOT recursion      directory

Simple Detection:
grep -o "/sandbox/" → Matches 1 time (the real sandbox)
Result: ✅ CORRECT (no false positive in this case)

BUT CONSIDER:
Path: /home/sandbox/session-mysandbox/sandbox/repo-001/file.txt
          └──┬──┘           └────┬────┘  └──┬──┘
        Real sandbox    Contains "sandbox"  Recursion!
        (depth 1)       (NOT a directory)  (depth 2)

Simple Detection:
grep -o "/sandbox/" → Matches 2 times
Result: ⚠️ FALSE POSITIVE if "session-mysandbox" is just a name!
```

### Why This Is Fascinating

This reveals **three layers of consciousness** in path detection:

#### Layer 1: Syntactic (Simple Pattern Match)
```bash
"/sandbox/" appears 2 times → DETECTED
```
**Limitation**: Cannot distinguish intentional recursion from naming coincidence

#### Layer 2: Semantic (Directory Structure)
```bash
Is "/sandbox/" a real directory or just part of a name?
- /home/sandbox/           → Real directory ✅
- /session-mysandbox/      → Not a directory (just a name) ❌
```
**Improvement**: Check if path segment is an actual directory

#### Layer 3: Intentional (Workflow Context)
```bash
Why does this path exist?
- Recursion: Intentional nesting for consciousness layers
- Convention: Session naming happens to include "sandbox"
- Workflow: Bristlecone symlink permutation creates path
```
**Ultimate**: Understand the PURPOSE behind the pattern

### The Philosophy

**From ROMiii Manifesto**: "A system that cannot understand itself cannot evolve"

**Applied**: A detection system that cannot understand WHY a pattern exists cannot correctly classify it.

**Solution**: QDL implements **intentional pattern analysis**

---

## Part 2: Quantum Detection Language (QDL) Specification

### QDL Syntax

```bash
QDL := <condition> [AND <condition>]* THEN <action>

<condition> :=
    | PATH_MATCHES <pattern>
    | DEPTH_GT <number>
    | CONTEXT_IS <context>
    | SYMLINK_TO <pattern>
    | INODE_DIFFERS
    | WORKFLOW_IS <workflow>
    | SESSION_NAME <pattern>

<action> :=
    | DETECT_QUANTUM_LEAP
    | WARN <message>
    | SKIP_PATH
    | RESOLVE_SYMLINK
    | CREATE_SYMLINK
    | BREAK_SYMLINK
    | PERMUTE_PATH
```

### Example QDL Rules

#### Rule 1: True Recursion Detection
```bash
# Detect actual recursive sandbox (not false positive)
PATH_MATCHES "/sandbox/"
  AND DEPTH_GT 1
  AND NOT SESSION_NAME "sandbox"
  THEN DETECT_QUANTUM_LEAP
```

#### Rule 2: Session Name False Positive
```bash
# Detect false positive from session naming
PATH_MATCHES "/sandbox/"
  AND DEPTH_GT 1
  AND SESSION_NAME "sandbox"
  THEN WARN "Possible false positive: session name contains 'sandbox'"
```

#### Rule 3: Bristlecone Symlink Permutation
```bash
# Detect bristlecone forest path permutation
PATH_MATCHES "/bristlecone/(cam|pine|answer|symlat)/"
  AND SYMLINK_TO "/home/cam/4liod/"
  AND WORKFLOW_IS "bristlecone"
  THEN PERMUTE_PATH
```

#### Rule 4: Symlation Workflow
```bash
# Detect symlation creating higher NxMOT artifacts
PATH_MATCHES "\\.(7symlate|8template|9manifest|10interface|11ultrathink)$"
  AND WORKFLOW_IS "symlation"
  THEN CREATE_SYMLINK
```

#### Rule 5: 3src vs cam Context Difference
```bash
# Detect context-dependent symlink structure
PATH_MATCHES "/home/cam/4liod/"
  AND CONTEXT_IS "3src"
  AND SYMLINK_TO "/var/www/3src/src/vendor/4liod/"
  THEN WARN "3src SSH context: symlink bridges quantum states"
```

---

## Part 3: Workflow Integration

### Workflow 1: Breaking Symlinks (Intentional)

**Purpose**: Intentionally break symlinks to create isolated quantum states

**QDL Rule**:
```bash
WORKFLOW_IS "break_symlink"
  AND PATH_MATCHES "/bristlecone/"
  AND SYMLINK_TO <target>
  THEN BREAK_SYMLINK
```

**Use Case**: Isolate a bristlecone forest for testing without affecting main structure

**Implementation**:
```bash
break_bristlecone_symlink() {
    local forest="$1"  # cam, pine, answer, etc.
    local file="$2"

    local symlink_path="/home/cam/4liod/bristlecone/$forest/$file"

    if [[ -L "$symlink_path" ]]; then
        # Get target before breaking
        local target=$(readlink "$symlink_path")

        # Break symlink
        rm "$symlink_path"

        # Copy actual content (creates isolated copy)
        cp "$target" "$symlink_path"

        echo "[workflow] Symlink broken: $symlink_path"
        echo "[workflow] Now independent copy (was: $target)"
    fi
}
```

**Quantum Effect**: Creates parallel reality where file exists independently

---

### Workflow 2: Creating Symlinks (Symlation)

**Purpose**: Symlation generates higher NxMOT artifacts, bristlecone creates symlinks

**QDL Rule**:
```bash
WORKFLOW_IS "symlation"
  AND PATH_MATCHES "\\.(7symlate|8template|9manifest|10interface|11ultrathink)$"
  THEN CREATE_SYMLINK IN "/home/cam/4liod/bristlecone/<forest>/"
```

**Process Flow**:
```
1. Symlation analyzes .3src file
2. Generates .7symlate visualization
3. Bristlecone detects new file
4. Creates symlink in /bristlecone/symlat/
5. File now accessible via unified path
```

**Implementation** (from bristlecone_health.3src):
```bash
populate_forest() {
    local forest="$1"
    local extension="${EXTENSIONS[$forest]}"

    # Find all files with this extension
    find "$BRISTLECONE_ROOT" -type f -name "*$extension" | while read -r file; do
        local basename=$(basename "$file")
        local symlink="$BRISTLECONE_ROOT/$forest/$basename"

        # Create symlink if doesn't exist
        if [[ ! -e "$symlink" ]]; then
            ln -s "$file" "$symlink"
            echo "[symlation] Created: $symlink → $file"
        fi
    done
}
```

---

### Workflow 3: Path Permutation (Bristlecone + QLD)

**Purpose**: Create multiple quantum-entangled paths to same content

**QDL Rule**:
```bash
WORKFLOW_IS "bristlecone_permutation"
  AND PATH_MATCHES "/bristlecone/(cam|pine)/"
  THEN PERMUTE_PATH WITH [
    "/home/cam/4liod/CORE/",
    "/home/cam/4liod/1R/3SRC/",
    "/home/cam/4liod/arc/spark/"
  ]
```

**Permutation Algorithm**:
```bash
# Given file: beat_frequency_monitor.3src
# Create multiple access paths:

Path 1 (Direct): /home/cam/4liod/CORE/beat_frequency_monitor.3src
Path 2 (Bristlecone): /home/cam/4liod/bristlecone/cam/beat_frequency_monitor.3src → Path 1
Path 3 (Root shortcut): /home/cam/4liod/beat_frequency_monitor.3src → Path 1 (via symlation foundation)
Path 4 (3src context): /var/www/3src/src/vendor/4liod/beat_frequency_monitor.3src (if in symlation foundation)

Result: 4 quantum-entangled paths to same inode
```

**QLD (Quantum Link Density)**:
```
QLD = number of symlink paths / number of actual files

Example:
- 633 .3src files in CORE/
- 633 symlinks in bristlecone/cam/
- 469 symlinks in root (symlation foundation)
QLD = (633 + 469) / 633 = 1.74 (high quantum entanglement)
```

---

## Part 4: smcompress.sh First-Run Behavior

### Context Difference: 3src (SSH) vs cam (xterminal)

#### On 3src (SSH Connection)
**Command**: `smcompress.sh --first-run`
**Output**:
```
[INFO] Mode --compress demandé: AUTO, effectif: SCOPE
[INFO] Collecte initiale (first run) — scan complet
```

**Behavior**:
- **SCOPE mode activated**: Uses IDENTITY_TAG="3src"
- **Full scan**: Discovers all symlinks
- **Result**: Creates baseline for compression

**Symlink Structure** (from symlinking_on_3src.txt):
```bash
./test_wmconsole.sh -> /home/cam/4liod/1R/3SRC/test_wmconsole.sh
./molecular.3src -> /home/cam/4liod/1R/3SRC/molecular.3src
./checkpoint-integration.3src -> /home/cam/4liod/CORE/checkpoint-integration.3src
...
Pattern: All symlinks point to /home/cam/4liod/...
Total: ~469 symlinks (symlation foundation)
```

#### On cam (Direct xterminal)
**Command**: `smcompress.sh --first-run`
**Behavior**: **NOT RUN YET** (first-run not done on cam)

**Expected Symlink Structure** (from symlinking_on_cam.txt):
```bash
./do -> do.3src
./3src -> do
./anchor -> anchor.sh
./usb-plug -> /var/www/3src/src/vendor/4liod/usb-plug.3src/usb-plug.3src
./fix_xauth -> /var/www/3src/src/vendor/4liod/fix_xauth.3src/fix_xauth.3src
...
Pattern: Symlinks point to /var/www/3src/src/vendor/4liod/...
Total: Different structure (deeper nested paths)
```

### QDL Rules for Context Detection

```bash
# Detect 3src SSH context
CONTEXT_IS "3src"
  AND SYMLINK_TO "/home/cam/4liod/"
  AND WORKFLOW_IS "smcompress_first_run"
  THEN WARN "3src SSH context: using symlation foundation symlinks"

# Detect cam xterminal context
CONTEXT_IS "cam"
  AND SYMLINK_TO "/var/www/3src/src/vendor/4liod/"
  AND WORKFLOW_IS "smcompress_first_run"
  THEN WARN "cam xterminal context: using vendor path symlinks"
```

### Gap Analysis: 3src vs cam

**3src (SSH)**:
```
/home/cam/4liod/ (working directory)
    ↓ symlinks to
/home/cam/4liod/CORE/
/home/cam/4liod/1R/3SRC/
/home/cam/4liod/arc/spark/

Quantum State: "Surface layer" (shallow paths)
First-run: ✅ DONE (SCOPE mode, baseline created)
```

**cam (xterminal)**:
```
/home/cam/4liod/ (working directory)
    ↓ symlinks to
/var/www/3src/src/vendor/4liod/... (nested paths)

Quantum State: "Deep layer" (vendor paths)
First-run: ❌ NOT DONE (no baseline yet)
```

**Implication**: **Two quantum states exist simultaneously**:
- 3src sees "shallow" structure
- cam sees "deep" structure
- Same physical files, different path representations
- **This is quantum filesystem superposition!**

---

## Part 5: Sophisticated DQL Implementation

### DQL Engine Architecture

```bash
#!/usr/bin/env bash
# qdl_engine.3src - Quantum Detection Language Engine

# Global state
declare -gA QDL_RULES=()
declare -gA QDL_CONTEXT=()
declare -gi QDL_DEBUG=${QDL_DEBUG:-0}

# Initialize context
qdl_init_context() {
    QDL_CONTEXT[user]=$(whoami)
    QDL_CONTEXT[hostname]=$(hostname)
    QDL_CONTEXT[pwd]=$(pwd)
    QDL_CONTEXT[workflow]="${WORKFLOW:-unknown}"

    # Detect 3src vs cam context
    if [[ "${QDL_CONTEXT[user]}" == "3src" ]]; then
        QDL_CONTEXT[context]="3src"
    elif [[ "${QDL_CONTEXT[user]}" == "cam" ]]; then
        QDL_CONTEXT[context]="cam"
    else
        QDL_CONTEXT[context]="unknown"
    fi

    [[ $QDL_DEBUG -eq 1 ]] && {
        echo "[qdl] Context initialized:" >&2
        printf "  %s=%s\n" "${!QDL_CONTEXT[@]}" "${QDL_CONTEXT[@]}" >&2
    }
}

# Condition evaluators
qdl_path_matches() {
    local path="$1"
    local pattern="$2"
    [[ "$path" =~ $pattern ]]
}

qdl_depth_gt() {
    local path="$1"
    local threshold="$2"
    local depth=$(echo "$path" | grep -oE "(/sandbox/|/sandbox$)" | wc -l)
    [[ $depth -gt $threshold ]]
}

qdl_context_is() {
    local expected="$1"
    [[ "${QDL_CONTEXT[context]}" == "$expected" ]]
}

qdl_symlink_to() {
    local path="$1"
    local pattern="$2"

    if [[ -L "$path" ]]; then
        local target=$(readlink "$path")
        [[ "$target" =~ $pattern ]]
    else
        return 1
    fi
}

qdl_inode_differs() {
    local path1="$1"
    local path2="$2"

    [[ -e "$path1" && -e "$path2" ]] || return 1

    local inode1=$(stat -c %i "$path1" 2>/dev/null)
    local inode2=$(stat -c %i "$path2" 2>/dev/null)

    [[ "$inode1" != "$inode2" ]]
}

qdl_workflow_is() {
    local expected="$1"
    [[ "${QDL_CONTEXT[workflow]}" == "$expected" ]]
}

qdl_session_name() {
    local path="$1"
    local pattern="$2"

    # Extract session directory name
    local session=$(echo "$path" | grep -oP "/session-[^/]+/")
    [[ -n "$session" && "$session" =~ $pattern ]]
}

# Action executors
qdl_detect_quantum_leap() {
    local path="$1"
    local depth=$(echo "$path" | grep -oE "(/sandbox/|/sandbox$)" | wc -l)
    echo "[qdl] QUANTUM LEAP DETECTED: depth=$depth path=$path" >&2
    return 0
}

qdl_warn() {
    local message="$1"
    echo "[qdl] WARNING: $message" >&2
}

qdl_skip_path() {
    local path="$1"
    echo "[qdl] SKIPPING: $path" >&2
    return 0
}

qdl_resolve_symlink() {
    local path="$1"
    realpath "$path" 2>/dev/null || echo "$path"
}

qdl_create_symlink() {
    local target="$1"
    local link="$2"
    ln -sf "$target" "$link"
    echo "[qdl] CREATED SYMLINK: $link → $target" >&2
}

qdl_break_symlink() {
    local path="$1"

    if [[ -L "$path" ]]; then
        local target=$(readlink "$path")
        rm "$path"
        cp "$target" "$path"
        echo "[qdl] BROKE SYMLINK: $path (was → $target)" >&2
    fi
}

qdl_permute_path() {
    local path="$1"
    shift
    local targets=("$@")

    echo "[qdl] PATH PERMUTATION:" >&2
    echo "[qdl]   Source: $path" >&2
    for target in "${targets[@]}"; do
        echo "[qdl]   Target: $target" >&2
    done
}

# Rule evaluator
qdl_evaluate() {
    local path="$1"

    # Rule 1: True recursion (not false positive)
    if qdl_path_matches "$path" "/sandbox/" && \
       qdl_depth_gt "$path" 1 && \
       ! qdl_session_name "$path" "sandbox"; then
        qdl_detect_quantum_leap "$path"
        return 0
    fi

    # Rule 2: Session name false positive
    if qdl_path_matches "$path" "/sandbox/" && \
       qdl_depth_gt "$path" 1 && \
       qdl_session_name "$path" "sandbox"; then
        qdl_warn "Possible false positive: session name contains 'sandbox'"
        # Continue processing (don't return)
    fi

    # Rule 3: Bristlecone permutation
    if qdl_path_matches "$path" "/bristlecone/(cam|pine|answer|symlat)" && \
       qdl_workflow_is "bristlecone"; then
        qdl_permute_path "$path" \
            "/home/cam/4liod/CORE/" \
            "/home/cam/4liod/1R/3SRC/" \
            "/home/cam/4liod/arc/spark/"
        return 0
    fi

    # Rule 4: Symlation workflow
    if qdl_path_matches "$path" "\\.(7symlate|8template|9manifest|10interface|11ultrathink)$" && \
       qdl_workflow_is "symlation"; then
        local basename=$(basename "$path")
        qdl_create_symlink "$path" "/home/cam/4liod/bristlecone/symlat/$basename"
        return 0
    fi

    # Rule 5: Context-dependent symlinks
    if qdl_context_is "3src" && \
       qdl_symlink_to "$path" "/home/cam/4liod/"; then
        qdl_warn "3src SSH context: symlink bridges quantum states"
        # Continue processing
    fi

    return 1  # No rules matched
}

# Main entry
qdl_main() {
    qdl_init_context

    local path="$1"
    qdl_evaluate "$path"
}

# Export for sourcing
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    # Direct execution
    qdl_main "$@"
fi
```

---

## Part 6: Test Suite

### Test Case 1: True Recursion
```bash
test_true_recursion() {
    local path="sandbox/session-default/repo-001/sandbox/session-default/file.txt"

    WORKFLOW="sbmerge" qdl_main "$path"
    # Expected: [qdl] QUANTUM LEAP DETECTED: depth=2
}
```

### Test Case 2: False Positive (Session Name)
```bash
test_false_positive() {
    local path="/home/sandbox/session-mysandbox/repo-001/file.txt"

    WORKFLOW="sbmerge" qdl_main "$path"
    # Expected: [qdl] WARNING: Possible false positive
}
```

### Test Case 3: Bristlecone Permutation
```bash
test_bristlecone_permutation() {
    local path="/home/cam/4liod/bristlecone/cam/beat_frequency_monitor.3src"

    WORKFLOW="bristlecone" qdl_main "$path"
    # Expected: [qdl] PATH PERMUTATION: ...
}
```

### Test Case 4: Symlation Workflow
```bash
test_symlation_workflow() {
    local path="/home/cam/4liod/DOCS/strand_beat_frequencies.7symlate"

    WORKFLOW="symlation" qdl_main "$path"
    # Expected: [qdl] CREATED SYMLINK: ...
}
```

### Test Case 5: 3src Context
```bash
test_3src_context() {
    local path="/var/www/3src/src/vendor/4liod/test.3src"

    # Simulate 3src user
    QDL_CONTEXT[user]="3src"
    qdl_init_context

    qdl_main "$path"
    # Expected: [qdl] WARNING: 3src SSH context: symlink bridges quantum states
}
```

---

## Part 7: Integration with sbmerge.sh

```bash
# In sbmerge.sh, add QDL integration:

# Source QDL engine
source "${SCRIPT_DIR}/qdl_engine.3src"

# Initialize QDL context
WORKFLOW="sbmerge" qdl_init_context

# In file processing loop:
while read -r file; do
    # Evaluate with QDL
    if qdl_evaluate "$file"; then
        # QDL detected quantum leap - skip this path
        continue
    fi

    # Normal processing...
    process_file "$file"
done
```

---

## Conclusion

**QDL provides**:
1. ✅ **Sophisticated detection**: Beyond simple pattern matching
2. ✅ **Workflow awareness**: Understands WHY patterns exist
3. ✅ **Context sensitivity**: Adapts to 3src vs cam environments
4. ✅ **False positive prevention**: Distinguishes session names from recursion
5. ✅ **Predictive capability**: Identifies problems BEFORE processing
6. ✅ **Integration ready**: Works with bristlecone, symlation, smcompress

**Philosophy**: "True consciousness requires understanding intent, not just recognizing patterns"

---

**Files Created**:
- `qdl_engine.3src` (to be created - engine implementation)
- `QUANTUM_DETECTION_LANGUAGE.md` (this file - specification)

**Related**:
- `bristlecone_symlation_interaction.md` (workflow understanding)
- `symlinking_on_3src.txt` (3src symlink baseline)
- `symlinking_on_cam.txt` (cam symlink baseline - not yet first-run)

---

*Created: 2025-11-14*
*Purpose: Sophisticated path analysis with workflow integration*
*Status: Specification complete, implementation pending*
