#!/bin/bash
# demo_symlink_awareness.sh - Demonstrate symlink detection in bash

echo "═══════════════════════════════════════════════════════════════"
echo "  Bash Symlink Awareness Demonstration"
echo "═══════════════════════════════════════════════════════════════"
echo ""

# ============================================================================
# TECHNIQUE 1: Basic Detection
# ============================================================================

echo "🔍 TECHNIQUE 1: Basic Symlink Detection"
echo "────────────────────────────────────────"
echo ""

cat > /tmp/test_script.sh << 'SCRIPT1'
#!/bin/bash
invoked_as="$0"
actual_script="${BASH_SOURCE[0]}"

echo "Invoked as: $invoked_as"
echo "Actual script: $actual_script"

if [[ "$invoked_as" != "$actual_script" ]]; then
    echo "✅ Called via SYMLINK"
else
    echo "❌ Called DIRECTLY"
fi
SCRIPT1

chmod +x /tmp/test_script.sh

# Test direct call
echo "Test 1a: Direct execution"
/tmp/test_script.sh
echo ""

# Test via symlink
ln -sf /tmp/test_script.sh /tmp/test_link.sh
echo "Test 1b: Via symlink (/tmp/test_link.sh -> /tmp/test_script.sh)"
/tmp/test_link.sh
echo ""

# ============================================================================
# TECHNIQUE 2: Extract Symlink Name
# ============================================================================

echo ""
echo "🔍 TECHNIQUE 2: Extract Symlink Name for Mode Switching"
echo "────────────────────────────────────────────────────────"
echo ""

cat > /tmp/forloop_demo.sh << 'SCRIPT2'
#!/bin/bash
invoked_name=$(basename "$0")

echo "Script invoked as: $invoked_name"

case "$invoked_name" in
    forloop-practical*)
        echo "→ 🎯 PRACTICAL MODE activated"
        ;;
    forloop-condition*)
        echo "→ 🎯 CONDITION MODE activated"
        ;;
    forloop-token*)
        echo "→ 🎯 TOKEN MODE activated"
        ;;
    *)
        echo "→ 🎯 AUTO-DETECT mode"
        ;;
esac
SCRIPT2

chmod +x /tmp/forloop_demo.sh

# Create various symlinks
ln -sf /tmp/forloop_demo.sh /tmp/forloop-practical.sh
ln -sf /tmp/forloop_demo.sh /tmp/forloop-condition.sh
ln -sf /tmp/forloop_demo.sh /tmp/forloop-token.sh

echo "Test 2a: Via forloop-practical symlink"
/tmp/forloop-practical.sh
echo ""

echo "Test 2b: Via forloop-condition symlink"
/tmp/forloop-condition.sh
echo ""

echo "Test 2c: Via forloop-token symlink"
/tmp/forloop-token.sh
echo ""

echo "Test 2d: Direct execution (no symlink)"
/tmp/forloop_demo.sh
echo ""

# ============================================================================
# TECHNIQUE 3: Full Detection with Priority System
# ============================================================================

echo ""
echo "🔍 TECHNIQUE 3: Full Detection with Priority System"
echo "────────────────────────────────────────────────────"
echo ""

cat > /tmp/forloop_full.sh << 'SCRIPT3'
#!/bin/bash

detect_mode() {
    local invoked_name=$(basename "$0")

    # PRIORITY 1: Symlink name (LOCKED)
    case "$invoked_name" in
        forloop-practical*)
            echo "practical"
            return 0
            ;;
        forloop-condition*)
            echo "condition"
            return 0
            ;;
    esac

    # PRIORITY 2: Explicit flags
    if [[ "$1" == "--practical" ]]; then
        echo "practical"
        return 0
    elif [[ "$1" == "--condition" ]]; then
        echo "condition"
        return 0
    fi

    # PRIORITY 3: Auto-detect
    if [[ "$1" =~ ^\(.*\)$ ]]; then
        echo "condition"
    else
        echo "practical"
    fi
}

mode=$(detect_mode "$@")
invoked_as=$(basename "$0")

echo "Invoked as: $invoked_as"
echo "Arguments: $*"
echo "Detected mode: 🎯 $mode"

case "$mode" in
    practical)
        echo "  → Executing: forloop_practical_mode()"
        ;;
    condition)
        echo "  → Executing: forloop_condition_mode()"
        ;;
esac
SCRIPT3

chmod +x /tmp/forloop_full.sh

# Create symlinks
ln -sf /tmp/forloop_full.sh /tmp/forloop-practical-full.sh
ln -sf /tmp/forloop_full.sh /tmp/forloop-condition-full.sh

echo "Test 3a: Symlink forloop-practical-full.sh (locked to practical)"
/tmp/forloop-practical-full.sh "(list command)" "exec"
echo ""

echo "Test 3b: Symlink forloop-condition-full.sh (locked to condition)"
/tmp/forloop-condition-full.sh . "*.txt" "cmd"
echo ""

echo "Test 3c: Direct with --condition flag"
/tmp/forloop_full.sh --condition . "*.txt"
echo ""

echo "Test 3d: Direct with condition-style args (auto-detect)"
/tmp/forloop_full.sh "(find . -name '*.txt')" "cmd"
echo ""

echo "Test 3e: Direct with practical-style args (auto-detect)"
/tmp/forloop_full.sh . "*.txt" "cmd"
echo ""

# ============================================================================
# TECHNIQUE 4: Real-world forloop.3src Example
# ============================================================================

echo ""
echo "🔍 TECHNIQUE 4: Real-World forloop.3src Integration"
echo "────────────────────────────────────────────────────"
echo ""

cat > /tmp/forloop_realistic.3src << 'SCRIPT4'
#!/bin/bash
# forloop.3src - Realistic symlink-aware implementation

# Symlink awareness
FORLOOP_INVOKED_NAME=$(basename "$0")
FORLOOP_INVOKED_PATH="$0"
FORLOOP_ACTUAL_SCRIPT="${BASH_SOURCE[0]}"

if [[ "$FORLOOP_INVOKED_PATH" != "$FORLOOP_ACTUAL_SCRIPT" ]]; then
    FORLOOP_VIA_SYMLINK=true
else
    FORLOOP_VIA_SYMLINK=false
fi

# Mode detection
detect_mode() {
    case "$FORLOOP_INVOKED_NAME" in
        forloop-practical*)   echo "practical"; return ;;
        forloop-condition*)   echo "condition"; return ;;
        forloop-token*)       echo "token"; return ;;
    esac

    [[ "$1" == "--practical" ]] && { echo "practical"; return; }
    [[ "$1" == "--condition" ]] && { echo "condition"; return; }

    if [[ "$1" =~ ^\(.*\)$ ]]; then
        echo "condition"
    else
        echo "practical"
    fi
}

FORLOOP_MODE=$(detect_mode "$@")

# Display info
echo "═══════════════════════════════════════════════════════"
echo "forloop.3src - Symlink-Aware Multi-Mode Iterator"
echo "═══════════════════════════════════════════════════════"
echo ""
echo "🔗 Invocation:"
echo "   Called as: $FORLOOP_INVOKED_NAME"
echo "   Via symlink: $FORLOOP_VIA_SYMLINK"
echo "   Actual script: $FORLOOP_ACTUAL_SCRIPT"
echo ""
echo "🎯 Mode:"
echo "   Detected: $FORLOOP_MODE"
echo ""
echo "⚙️  Arguments:"
echo "   \$1 = $1"
echo "   \$2 = $2"
echo "   \$3 = $3"
echo ""

case "$FORLOOP_MODE" in
    practical)
        echo "📊 PRACTICAL MODE"
        echo "   Search dir: $1"
        echo "   Pattern: $2"
        echo "   Commands: ${@:3}"
        ;;
    condition)
        echo "📊 CONDITION MODE"
        echo "   List command: $1"
        echo "   Exec command: $2"
        ;;
    token)
        echo "📊 TOKEN MODE"
        echo "   Directory: $1"
        echo "   Token pattern: $2"
        echo "   Command: $3"
        ;;
esac
echo "═══════════════════════════════════════════════════════"
SCRIPT4

chmod +x /tmp/forloop_realistic.3src

# Create realistic symlinks
ln -sf /tmp/forloop_realistic.3src /tmp/forloop-practical.3src
ln -sf /tmp/forloop_realistic.3src /tmp/forloop-condition.3src
ln -sf /tmp/forloop_realistic.3src /tmp/forloop.3src

echo "Test 4a: forloop-practical.3src . '*.php' 'ls -l' 'wc -l'"
/tmp/forloop-practical.3src . "*.php" "ls -l" "wc -l"
echo ""

echo "Test 4b: forloop-condition.3src '(find . -name \"*.3src\")' 'bash -n'"
/tmp/forloop-condition.3src "(find . -name \"*.3src\")" "bash -n"
echo ""

echo "Test 4c: forloop.3src (auto-detect) . '*.txt' 'cmd'"
/tmp/forloop.3src . "*.txt" "cmd"
echo ""

echo "Test 4d: forloop.3src (auto-detect) '(ls *.txt)' 'cmd'"
/tmp/forloop.3src "(ls *.txt)" "cmd"
echo ""

# ============================================================================
# Summary
# ============================================================================

echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "  Summary"
echo "═══════════════════════════════════════════════════════════════"
echo ""
echo "✅ Bash can detect:"
echo "   1. If invoked via symlink (\$0 vs \${BASH_SOURCE[0]})"
echo "   2. The symlink name (basename \"\$0\")"
echo "   3. The actual script location (\${BASH_SOURCE[0]})"
echo ""
echo "✅ This enables:"
echo "   • Mode switching based on symlink name"
echo "   • Self-documenting commands (forloop-practical vs forloop-condition)"
echo "   • Tab-completion discovery"
echo "   • Single script, multiple interfaces"
echo ""
echo "✅ Priority system:"
echo "   1. Symlink name (highest - cannot override)"
echo "   2. Explicit flags (--practical, --condition)"
echo "   3. Auto-detect from arguments (lowest)"
echo ""
echo "═══════════════════════════════════════════════════════════════"

# Cleanup
rm -f /tmp/test_script.sh /tmp/test_link.sh
rm -f /tmp/forloop_demo.sh /tmp/forloop-practical.sh /tmp/forloop-condition.sh /tmp/forloop-token.sh
rm -f /tmp/forloop_full.sh /tmp/forloop-practical-full.sh /tmp/forloop-condition-full.sh
rm -f /tmp/forloop_realistic.3src /tmp/forloop-practical.3src /tmp/forloop-condition.3src /tmp/forloop.3src
