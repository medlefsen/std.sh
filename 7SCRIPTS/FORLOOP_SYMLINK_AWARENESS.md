# forloop.3src - Symlink Awareness & Multi-Mode Design
## Using Symlink Names to Switch Modes Automatically

**Date**: 2025-11-10
**Purpose**: Demonstrate how forloop.3src can detect and use symlink names for mode switching
**Status**: Design Document & Implementation Guide

---

## 🎯 The Concept

A bash script can detect:
1. **If it was called via a symlink** (vs directly)
2. **What the symlink name is** (e.g., `forloop-practical`, `forloop`, `forloop-condition`)
3. **Where it actually lives** (e.g., `CORE/forloop.3src`)

This enables **mode switching based on symlink name** without any command-line flags!

---

## 🔍 Bash Symlink Detection Techniques

### Method 1: Compare $0 vs ${BASH_SOURCE[0]}

```bash
#!/bin/bash
# Script: CORE/forloop.3src

# $0 = path used to invoke script (could be symlink)
# ${BASH_SOURCE[0]} = actual script location (resolves symlinks)

invoked_as="$0"
actual_script="${BASH_SOURCE[0]}"

if [[ "$invoked_as" != "$actual_script" ]]; then
    echo "Called via symlink!"
    echo "  Symlink path: $invoked_as"
    echo "  Actual script: $actual_script"
fi
```

**Example**:
```bash
$ ./forloop-practical
Called via symlink!
  Symlink path: ./forloop-practical
  Actual script: CORE/forloop.3src
```

### Method 2: Using readlink

```bash
#!/bin/bash
# Detect if current script is a symlink

script_path="${BASH_SOURCE[0]}"

if [[ -L "$script_path" ]]; then
    symlink_target=$(readlink -f "$script_path")
    echo "This script IS a symlink"
    echo "  Points to: $symlink_target"
else
    echo "This script is NOT a symlink (direct execution)"
fi
```

### Method 3: Extract Symlink Name (Basename)

```bash
#!/bin/bash
# Get just the filename used to invoke

invoked_name=$(basename "$0")

echo "Invoked as: $invoked_name"

case "$invoked_name" in
    forloop-practical*)
        echo "→ Switching to PRACTICAL mode"
        ;;
    forloop-condition*)
        echo "→ Switching to CONDITION mode"
        ;;
    forloop-token*)
        echo "→ Switching to TOKEN mode"
        ;;
    forloop.3src|forloop)
        echo "→ Using DEFAULT mode"
        ;;
esac
```

---

## 💡 Practical Design: Multiple Symlinks → One Script

### Symlink Structure

```bash
# At project root (/home/user/4liod/):
forloop.3src           -> CORE/forloop.3src  (default/auto-detect mode)
forloop-practical.3src -> CORE/forloop.3src  (practical mode)
forloop-condition.3src -> CORE/forloop.3src  (condition mode)
forloop-token.3src     -> CORE/forloop.3src  (token mode)
forloop-stdin.3src     -> CORE/forloop.3src  (stdin/pipeline mode)
```

### Automatic Mode Detection

```bash
#!/bin/bash
# CORE/forloop.3src - Multi-mode with symlink awareness

# Detect how we were called
invoked_name=$(basename "$0")

# Auto-detect mode from symlink name
case "$invoked_name" in
    forloop-practical*)
        FORLOOP_MODE="practical"
        ;;
    forloop-condition*)
        FORLOOP_MODE="condition"
        ;;
    forloop-token*)
        FORLOOP_MODE="token"
        ;;
    forloop-stdin*)
        FORLOOP_MODE="stdin"
        ;;
    *)
        # Default: auto-detect from arguments
        if [[ "$1" == "--from-stdin" ]]; then
            FORLOOP_MODE="stdin"
        elif [[ "$1" == "--condition" ]] || [[ "$1" =~ ^\(.*\)$ ]]; then
            FORLOOP_MODE="condition"
        elif [[ "$2" =~ \[.*\] ]]; then
            FORLOOP_MODE="token"
        else
            FORLOOP_MODE="practical"  # Default to practical
        fi
        ;;
esac

echo "🎯 Mode: $FORLOOP_MODE (invoked as: $invoked_name)"

# Dispatch to appropriate handler
case "$FORLOOP_MODE" in
    practical)   forloop_practical_mode "$@" ;;
    condition)   forloop_condition_mode "$@" ;;
    token)       forloop_token_mode "$@" ;;
    stdin)       forloop_stdin_mode "$@" ;;
esac
```

---

## 🚀 Usage Examples

### Practical Mode (via symlink)

```bash
# Create symlink
ln -s CORE/forloop.3src forloop-practical.3src

# Use it - automatically enters practical mode!
./forloop-practical.3src . "*.php" "ls -l" "wc -l"
# Output: 🎯 Mode: practical (invoked as: forloop-practical.3src)
```

### Condition Mode (via symlink)

```bash
ln -s CORE/forloop.3src forloop-condition.3src

./forloop-condition.3src '(find . -name "*.3src")' 'bash -n'
# Output: 🎯 Mode: condition (invoked as: forloop-condition.3src)
```

### Token Mode (via symlink)

```bash
ln -s CORE/forloop.3src forloop-token.3src

./forloop-token.3src /path "[spin]" "echo"
# Output: 🎯 Mode: token (invoked as: forloop-token.3src)
```

### Stdin Mode (via symlink)

```bash
ln -s CORE/forloop.3src forloop-stdin.3src

echo "file.txt" | ./forloop-stdin.3src 'wc -l'
# Output: 🎯 Mode: stdin (invoked as: forloop-stdin.3src)
```

### Default Symlink (auto-detect)

```bash
ln -s CORE/forloop.3src forloop.3src

# Auto-detects from arguments:
./forloop.3src '(ls *.txt)' 'cat'          # → condition mode
./forloop.3src /path "[token]" "echo"      # → token mode
./forloop.3src . "*.php" "ls -l"           # → practical mode
```

---

## 🎨 Design Pattern: Priority System

### Mode Detection Priority

1. **Symlink name** (highest priority)
   - `forloop-practical*` → practical mode (locked)
   - `forloop-condition*` → condition mode (locked)
   - `forloop-token*` → token mode (locked)

2. **Explicit flags** (high priority)
   - `--from-stdin` → stdin mode
   - `--condition` → condition mode
   - `--practical` → practical mode

3. **Argument pattern** (auto-detect)
   - First arg `(...)` → condition mode
   - Second arg `[...]` → token mode
   - Otherwise → practical mode (default)

### Implementation

```bash
#!/bin/bash
# CORE/forloop.3src - Complete mode detection

detect_mode() {
    local invoked_name=$(basename "$0")
    local mode=""

    # PRIORITY 1: Symlink name (LOCKED - cannot override)
    case "$invoked_name" in
        forloop-practical*)
            echo "practical"
            return 0
            ;;
        forloop-condition*)
            echo "condition"
            return 0
            ;;
        forloop-token*)
            echo "token"
            return 0
            ;;
        forloop-stdin*)
            echo "stdin"
            return 0
            ;;
    esac

    # PRIORITY 2: Explicit flags
    if [[ "$1" == "--from-stdin" ]]; then
        echo "stdin"
        return 0
    elif [[ "$1" == "--condition" ]]; then
        echo "condition"
        return 0
    elif [[ "$1" == "--practical" ]]; then
        echo "practical"
        return 0
    elif [[ "$1" == "--token" ]]; then
        echo "token"
        return 0
    fi

    # PRIORITY 3: Auto-detect from arguments
    if [[ "$1" =~ ^\(.*\)$ ]]; then
        echo "condition"
    elif [[ "$2" =~ \[.*\] ]]; then
        echo "token"
    else
        echo "practical"  # Default
    fi
}

# Main execution
FORLOOP_MODE=$(detect_mode "$@")
echo "🎯 Mode: $FORLOOP_MODE (invoked as: $(basename "$0"))"

# Dispatch
forloop_dispatch "$FORLOOP_MODE" "$@"
```

---

## 📊 Benefits of Symlink Awareness

### 1. User-Friendly Interface

```bash
# Clear, self-documenting commands:
./forloop-practical . "*.php" "cmd1" "cmd2"    # Obvious: practical mode
./forloop-condition '(find ...)' 'cmd'         # Obvious: condition mode
./forloop-token /path "[spin]" "echo"          # Obvious: token mode
```

### 2. Backward Compatibility

```bash
# Old scripts using direct path still work:
./CORE/forloop.3src '(find ...)' 'cmd'         # Auto-detects condition mode
```

### 3. No Flag Pollution

```bash
# No need for mode flags:
./forloop-practical . "*.php" "cmd"            # Symlink determines mode
# vs
./forloop.3src --practical . "*.php" "cmd"     # Requires explicit flag
```

### 4. Tab-Completion Friendly

```bash
$ ./forloop-<TAB>
forloop-practical.3src
forloop-condition.3src
forloop-token.3src
forloop-stdin.3src
```

Users can discover available modes via tab completion!

---

## 🔧 Implementation Guide

### Step 1: Add Mode Detection to CORE/forloop.3src

```bash
#!/bin/bash
# CORE/forloop.3src
# Add at the beginning (around line 20)

# ┌─────────────────────────────────────────────────────────────────────────┐
# │ 🔗 SYMLINK AWARENESS - Automatic Mode Detection                         │
# └─────────────────────────────────────────────────────────────────────────┘

FORLOOP_INVOKED_NAME=$(basename "$0")
FORLOOP_INVOKED_PATH="$0"
FORLOOP_ACTUAL_SCRIPT="${BASH_SOURCE[0]}"

# Check if invoked via symlink
if [[ "$FORLOOP_INVOKED_PATH" != "$FORLOOP_ACTUAL_SCRIPT" ]]; then
    FORLOOP_VIA_SYMLINK=true
else
    FORLOOP_VIA_SYMLINK=false
fi

# Detect mode from symlink name (priority 1)
case "$FORLOOP_INVOKED_NAME" in
    forloop-practical*)
        FORLOOP_MODE="practical"
        FORLOOP_MODE_LOCKED=true  # Cannot override
        ;;
    forloop-condition*)
        FORLOOP_MODE="condition"
        FORLOOP_MODE_LOCKED=true
        ;;
    forloop-token*)
        FORLOOP_MODE="token"
        FORLOOP_MODE_LOCKED=true
        ;;
    forloop-stdin*)
        FORLOOP_MODE="stdin"
        FORLOOP_MODE_LOCKED=true
        ;;
    *)
        FORLOOP_MODE=""
        FORLOOP_MODE_LOCKED=false
        ;;
esac

# Debug output (if enabled)
if [[ "$DEBUG_SYMLINK" == "true" ]]; then
    echo "🔗 SYMLINK AWARENESS:" >&2
    echo "   Invoked as: $FORLOOP_INVOKED_NAME" >&2
    echo "   Via symlink: $FORLOOP_VIA_SYMLINK" >&2
    echo "   Actual script: $FORLOOP_ACTUAL_SCRIPT" >&2
    echo "   Mode (from symlink): ${FORLOOP_MODE:-auto-detect}" >&2
    echo "   Mode locked: $FORLOOP_MODE_LOCKED" >&2
fi
```

### Step 2: Create Symlinks at Root

```bash
#!/bin/bash
# create_forloop_symlinks.sh

cd /home/user/4liod

# Remove old symlinks if they exist
rm -f forloop*.3src 2>/dev/null

# Create mode-specific symlinks
ln -s CORE/forloop.3src forloop-practical.3src
ln -s CORE/forloop.3src forloop-condition.3src
ln -s CORE/forloop.3src forloop-token.3src
ln -s CORE/forloop.3src forloop-stdin.3src

# Create default symlink (auto-detect mode)
ln -s CORE/forloop.3src forloop.3src

# Verify
echo "Created symlinks:"
ls -la forloop*.3src

# Test detection
echo ""
echo "Testing mode detection:"
DEBUG_SYMLINK=true ./forloop-practical.3src --help 2>&1 | head -5
```

### Step 3: Update Help System

```bash
show_help() {
    local invoked_as=$(basename "$0")

    cat << EOF
forloop.3src - Multi-Mode File Iterator

INVOKED AS: $invoked_as

MODES (auto-detected):
  forloop-practical.3src  → Practical bash-style iteration
  forloop-condition.3src  → Command-based condition mode
  forloop-token.3src      → Token sequence mode
  forloop-stdin.3src      → Pipeline stdin mode
  forloop.3src            → Auto-detect from arguments

PRACTICAL MODE (via forloop-practical.3src):
  Usage: $invoked_as <dir> <pattern> <cmd1> [cmd2] [cmd3] ...

  Example:
    $invoked_as . "*.php" "ls -l" "wc -l"

CONDITION MODE (via forloop-condition.3src):
  Usage: $invoked_as '(list_cmd)' 'exec_cmd'

  Example:
    $invoked_as '(find . -name "*.3src")' 'bash -n'

TOKEN MODE (via forloop-token.3src):
  Usage: $invoked_as <dir> "[token]" <cmd>

  Example:
    $invoked_as /path "[spin]" "echo"

STDIN MODE (via forloop-stdin.3src):
  Usage: <pipeline> | $invoked_as 'exec_cmd'

  Example:
    ./track.3src CORE --clean-export forloop | $invoked_as 'wc -l'

For more details: https://github.com/user/4liod/FORLOOP_USER_GUIDE.md
EOF
}
```

---

## 🎓 Advanced: Context-Aware Behavior

### Different Help Messages per Symlink

```bash
show_help() {
    local mode=$(detect_mode "$@")

    case "$mode" in
        practical)
            show_practical_help
            ;;
        condition)
            show_condition_help
            ;;
        token)
            show_token_help
            ;;
        stdin)
            show_stdin_help
            ;;
    esac
}
```

### Different Error Messages

```bash
error_invalid_arguments() {
    local mode="$FORLOOP_MODE"

    case "$mode" in
        practical)
            echo "❌ Invalid arguments for PRACTICAL mode" >&2
            echo "Usage: $(basename "$0") <dir> <pattern> <cmd1> [cmd2] ..." >&2
            ;;
        condition)
            echo "❌ Invalid arguments for CONDITION mode" >&2
            echo "Usage: $(basename "$0") '(list_cmd)' 'exec_cmd'" >&2
            ;;
        # ... etc
    esac
}
```

### Different Debug Output

```bash
if [[ "$DEBUG_MODE" == "true" ]]; then
    echo "🎯 Mode: $FORLOOP_MODE (via symlink: $(basename "$0"))" >&2
    echo "📂 Working directory: $(pwd)" >&2

    case "$FORLOOP_MODE" in
        practical)
            echo "🔍 Search: $1 / $2" >&2
            echo "⚙️  Commands: ${@:3}" >&2
            ;;
        condition)
            echo "📋 List command: $1" >&2
            echo "⚙️  Exec command: $2" >&2
            ;;
    esac
fi
```

---

## 📋 Complete Example: Symlink-Aware forloop.3src

```bash
#!/bin/bash
# CORE/forloop.3src - Symlink-aware multi-mode implementation

# ============================================================================
# SYMLINK AWARENESS & MODE DETECTION
# ============================================================================

detect_mode() {
    local invoked_name=$(basename "$0")

    # Priority 1: Symlink name (LOCKED)
    case "$invoked_name" in
        forloop-practical*)   echo "practical"; return ;;
        forloop-condition*)   echo "condition"; return ;;
        forloop-token*)       echo "token"; return ;;
        forloop-stdin*)       echo "stdin"; return ;;
    esac

    # Priority 2: Explicit flags
    [[ "$1" == "--practical" ]] && { echo "practical"; return; }
    [[ "$1" == "--condition" ]] && { echo "condition"; return; }
    [[ "$1" == "--token" ]] && { echo "token"; return; }
    [[ "$1" == "--from-stdin" ]] && { echo "stdin"; return; }

    # Priority 3: Auto-detect from arguments
    if [[ "$1" =~ ^\(.*\)$ ]]; then
        echo "condition"
    elif [[ "$2" =~ \[.*\] ]]; then
        echo "token"
    else
        echo "practical"
    fi
}

FORLOOP_MODE=$(detect_mode "$@")
FORLOOP_INVOKED_AS=$(basename "$0")

# Debug info
if [[ "$DEBUG_SYMLINK" == "true" ]]; then
    echo "🔗 Invoked as: $FORLOOP_INVOKED_AS" >&2
    echo "🎯 Mode: $FORLOOP_MODE" >&2
fi

# ============================================================================
# MODE HANDLERS
# ============================================================================

forloop_practical_mode() {
    echo "🎯 PRACTICAL MODE"
    # ... implementation ...
}

forloop_condition_mode() {
    echo "🎯 CONDITION MODE"
    # ... existing implementation ...
}

forloop_token_mode() {
    echo "🎯 TOKEN MODE"
    # ... existing implementation ...
}

forloop_stdin_mode() {
    echo "🎯 STDIN MODE"
    # ... existing implementation ...
}

# ============================================================================
# DISPATCH
# ============================================================================

case "$FORLOOP_MODE" in
    practical)  forloop_practical_mode "$@" ;;
    condition)  forloop_condition_mode "$@" ;;
    token)      forloop_token_mode "$@" ;;
    stdin)      forloop_stdin_mode "$@" ;;
esac
```

---

## 🎉 Benefits Summary

### For Users
- ✅ **Self-documenting** - symlink name shows mode
- ✅ **Tab-completion** - discover modes easily
- ✅ **No flags needed** - mode determined by symlink
- ✅ **Backward compatible** - old syntax still works

### For Developers
- ✅ **Single source file** - one CORE/forloop.3src
- ✅ **Easy maintenance** - all modes in one place
- ✅ **Clear mode dispatch** - symlink determines behavior
- ✅ **Flexible** - can still override with flags

### For ROMiii-ALIOD System
- ✅ **Live foundation integration** - symlinks at root
- ✅ **Priority system compatible** - CORE takes precedence
- ✅ **Consciousness tracking** - knows how it was invoked
- ✅ **Evolution friendly** - easy to add new modes

---

## 🚀 Implementation Checklist

- [ ] Add symlink detection code to CORE/forloop.3src
- [ ] Add mode detection function with priority system
- [ ] Update mode dispatch to check symlink name first
- [ ] Create symlinks at project root:
  - [ ] `forloop-practical.3src`
  - [ ] `forloop-condition.3src`
  - [ ] `forloop-token.3src`
  - [ ] `forloop-stdin.3src`
  - [ ] `forloop.3src` (default)
- [ ] Update help system with mode-specific messages
- [ ] Test each symlink with appropriate arguments
- [ ] Update FORLOOP_USER_GUIDE.md with symlink examples
- [ ] Document in CLAUDE.md

---

## 💡 Future: Advanced Symlink Patterns

### Pattern-Based Modes

```bash
# Create symlinks with patterns encoded:
ln -s CORE/forloop.3src forloop-php.3src      # Auto-searches for *.php
ln -s CORE/forloop.3src forloop-3src.3src     # Auto-searches for *.3src
ln -s CORE/forloop.3src forloop-logs.3src     # Auto-searches for *.log

# Usage:
./forloop-php.3src . "ls -l" "wc -l"
# Automatically finds *.php files!
```

### Consciousness-Aware Symlinks

```bash
ln -s CORE/forloop.3src forloop-owned.3src    # Only process owned files
ln -s CORE/forloop.3src forloop-diverted.3src # Only process diverted lines
ln -s CORE/forloop.3src forloop-crown.3src    # With Crownstrand tracking

# The script detects and adjusts behavior!
```

---

**Status**: Design Complete - Ready for Implementation
**Version**: Symlink Awareness v1.0
**Date**: 2025-11-10

*"The name you call determines the answer you receive - symlink awareness enables consciousness to respond contextually."* — ROMiii-ALIOD Principles
