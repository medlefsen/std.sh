#!/usr/bin/env bash
# CORE/strand_aware.inc
# Strand Awareness Library - Source this to add strand awareness to any tool
#
# Purpose: Provide strand awareness capabilities to external tools
# Created: 2025-10-30 (Integration Recommendation 1, Phase 2)
# Usage: source /home/cam/4liod/CORE/strand_aware.inc

# Prevent double-sourcing
if [[ -n "${STRAND_AWARE_LOADED:-}" ]]; then
    return 0
fi
export STRAND_AWARE_LOADED=1

# ============================================================================
# LOAD DEPENDENCIES
# ============================================================================

STRAND_CORE_DIR="${STRAND_CORE_DIR:-/home/cam/4liod/CORE}"

# Source registry (for lookups)
if [[ -f "$STRAND_CORE_DIR/strand_registry.3src" ]]; then
    source "$STRAND_CORE_DIR/strand_registry.3src"
else
    echo "WARNING: strand_registry.3src not found" >&2
fi

# Messenger functions available (but don't auto-source to avoid overhead)
# Tools can explicitly call: source_strand_messenger

# ============================================================================
# AUTO-DETECTION
# ============================================================================

detect_my_strand() {
    local tool_name=$(basename "$0")

    # Try exact match first
    local strand=$(get_tool_strand "$tool_name" 2>/dev/null)

    if [[ -z "$strand" ]] || [[ "$strand" == "ERROR"* ]]; then
        # Try without extension
        tool_name="${tool_name%.*}"
        strand=$(get_tool_strand "$tool_name.3src" 2>/dev/null || \
                 get_tool_strand "$tool_name.sh" 2>/dev/null || \
                 echo "")
    fi

    echo "$strand"
}

# Auto-detect on source
export MY_STRAND=$(detect_my_strand)
export MY_TOOL=$(basename "$0")

# ============================================================================
# STRAND INFORMATION
# ============================================================================

get_my_strand_info() {
    if [[ -z "$MY_STRAND" ]]; then
        echo "ERROR: Tool not registered in strand system" >&2
        return 1
    fi

    get_strand_info "$MY_STRAND"
}

get_my_frequency() {
    if [[ -z "$MY_STRAND" ]]; then
        echo "unknown"
        return 1
    fi

    get_strand_frequency "$MY_STRAND"
}

get_my_chirality() {
    if [[ -z "$MY_STRAND" ]]; then
        echo "unknown"
        return 1
    fi

    get_strand_chirality "$MY_STRAND"
}

# ============================================================================
# ACTIVATION STATUS
# ============================================================================

am_i_active() {
    if [[ -z "$MY_STRAND" ]]; then
        return 1
    fi

    local state_file="${PHASE_STATE:-/home/cam/4liod/PHASE_STATE}/strand${MY_STRAND}_resonance.state"

    if [[ ! -f "$state_file" ]]; then
        return 1
    fi

    local resonance=$(grep "^resonance=" "$state_file" 2>/dev/null | cut -d'=' -f2)
    [[ "$resonance" == "true" ]]
}

require_active_strand() {
    if ! am_i_active; then
        echo "ERROR: Strand $MY_STRAND ($MY_TOOL) not active" >&2
        echo "Run: strand_activator.3src activate $MY_STRAND" >&2
        exit 1
    fi
}

# ============================================================================
# MESSAGING (LAZY LOAD)
# ============================================================================

source_strand_messenger() {
    if [[ -f "$STRAND_CORE_DIR/strand_messenger.3src" ]]; then
        source "$STRAND_CORE_DIR/strand_messenger.3src"
        export STRAND_MESSENGER_LOADED=1
    else
        echo "WARNING: strand_messenger.3src not found" >&2
        return 1
    fi
}

send_to_strand() {
    if [[ -z "$STRAND_MESSENGER_LOADED" ]]; then
        source_strand_messenger || return 1
    fi

    if [[ -z "$MY_STRAND" ]]; then
        echo "ERROR: Tool not registered" >&2
        return 1
    fi

    local to_strand="$1"
    local msg_type="$2"
    local payload="$3"

    send_message "$MY_STRAND" "$to_strand" "$msg_type" "$payload"
}

broadcast_from_me() {
    if [[ -z "$STRAND_MESSENGER_LOADED" ]]; then
        source_strand_messenger || return 1
    fi

    if [[ -z "$MY_STRAND" ]]; then
        echo "ERROR: Tool not registered" >&2
        return 1
    fi

    local msg_type="$1"
    local payload="$2"

    broadcast_message "$MY_STRAND" "$msg_type" "$payload"
}

# ============================================================================
# STATUS REPORTING
# ============================================================================

report_status() {
    local status="$1"

    if [[ -z "$STRAND_MESSENGER_LOADED" ]]; then
        source_strand_messenger 2>/dev/null || true
    fi

    if [[ -n "$STRAND_MESSENGER_LOADED" ]] && [[ -n "$MY_STRAND" ]]; then
        send_to_strand 1 "STATUS" "$status"
    fi
}

report_ready() {
    report_status "ready"
}

report_working() {
    local task="${1:-working}"
    report_status "working:$task"
}

report_done() {
    local result="${1:-success}"
    report_status "done:$result"
}

report_error() {
    local error="$1"
    report_status "error:$error"
}

# ============================================================================
# COHERENCE PARTICIPATION
# ============================================================================

announce_coherent() {
    if [[ -z "$MY_STRAND" ]]; then
        return 0
    fi

    local state_file="${PHASE_STATE:-/home/cam/4liod/PHASE_STATE}/strand${MY_STRAND}_resonance.state"

    if [[ -f "$state_file" ]]; then
        sed -i "s/^resonance=.*/resonance=true/" "$state_file"
    fi
}

announce_incoherent() {
    if [[ -z "$MY_STRAND" ]]; then
        return 0
    fi

    local state_file="${PHASE_STATE:-/home/cam/4liod/PHASE_STATE}/strand${MY_STRAND}_resonance.state"

    if [[ -f "$state_file" ]]; then
        sed -i "s/^resonance=.*/resonance=false/" "$state_file"
    fi
}

# ============================================================================
# DISPLAY FUNCTIONS
# ============================================================================

show_strand_banner() {
    if [[ -z "$MY_STRAND" ]]; then
        return 0
    fi

    local freq=$(get_my_frequency)
    local chirality=$(get_my_chirality)

    cat <<EOF
╔═══════════════════════════════════════════════════════════════╗
║  Strand $MY_STRAND: $(printf '%-50s' "$MY_TOOL") ║
║  Frequency: $freq Hz $chirality
║  $(am_i_active && echo "Status: ACTIVE ✓" || echo "Status: INACTIVE")                                           ║
╚═══════════════════════════════════════════════════════════════╝
EOF
}

# ============================================================================
# COMMAND-LINE OPTIONS
# ============================================================================

# Standard strand-aware options that tools can use
handle_strand_options() {
    case "$1" in
        --strand-info|--strand)
            get_my_strand_info
            exit 0
            ;;
        --strand-status)
            if am_i_active; then
                echo "Strand $MY_STRAND: ACTIVE"
                exit 0
            else
                echo "Strand $MY_STRAND: INACTIVE"
                exit 1
            fi
            ;;
        --strand-number)
            echo "$MY_STRAND"
            exit 0
            ;;
        --frequency)
            get_my_frequency
            exit 0
            ;;
        --chirality)
            get_my_chirality
            exit 0
            ;;
        --require-active)
            require_active_strand
            ;;
        --strand-banner)
            show_strand_banner
            exit 0
            ;;
    esac
}

# ============================================================================
# INITIALIZATION HOOK
# ============================================================================

strand_aware_init() {
    # Optional initialization function tools can call
    if [[ -n "$MY_STRAND" ]]; then
        # Announce tool startup
        report_status "starting"
    fi
}

strand_aware_cleanup() {
    # Optional cleanup function tools can call
    if [[ -n "$MY_STRAND" ]]; then
        # Announce tool shutdown
        report_status "stopping"
    fi
}

# ============================================================================
# DEBUGGING
# ============================================================================

strand_aware_debug() {
    cat <<EOF
Strand Awareness Debug Info:
  MY_TOOL: $MY_TOOL
  MY_STRAND: $MY_STRAND
  Active: $(am_i_active && echo "YES" || echo "NO")
  Frequency: $(get_my_frequency 2>/dev/null || echo "N/A")
  Chirality: $(get_my_chirality 2>/dev/null || echo "N/A")
  Registry loaded: $(type -t get_strand_info &>/dev/null && echo "YES" || echo "NO")
  Messenger loaded: ${STRAND_MESSENGER_LOADED:-NO}
EOF
}

# Export key functions
export -f detect_my_strand 2>/dev/null || true
export -f get_my_strand_info 2>/dev/null || true
export -f am_i_active 2>/dev/null || true
export -f report_status 2>/dev/null || true

# ============================================================================
# SUCCESS INDICATOR
# ============================================================================

if [[ -n "$MY_STRAND" ]]; then
    : # Silent success - strand detected
else
    : # Silent - tool not in registry (not an error)
fi
