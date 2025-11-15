#!/usr/bin/env bash
# workflow_integration.inc - Workflow tracking integration module
# Part of: ROMiii-ALIOD Receptor Tickling System
# Created: 2025-10-31
#
# This module provides workflow tracking functions that can be sourced
# by any script to add workflow awareness without modifying original code.
#
# Usage:
#   source /home/cam/4liod/CORE/workflow_integration.inc
#   workflow_register_process "my-process" $$ "metadata=value"
#   workflow_enabled && echo "Tracking available"

# ============================================================================
# CONFIGURATION
# ============================================================================

WORKFLOW_TRACKER="${WORKFLOW_TRACKER:-/home/cam/4liod/CORE/workflow_tracker.3src}"
WORKFLOW_ENABLED=""

# ============================================================================
# INITIALIZATION
# ============================================================================

# Check if workflow tracking is available
workflow_check_availability() {
    if [[ -x "$WORKFLOW_TRACKER" ]]; then
        WORKFLOW_ENABLED="true"
        return 0
    else
        WORKFLOW_ENABLED=""
        return 1
    fi
}

# Initialize on source
workflow_check_availability

# ============================================================================
# PUBLIC API
# ============================================================================

# Check if workflow tracking is enabled
workflow_enabled() {
    [[ -n "$WORKFLOW_ENABLED" ]]
}

# Register a process with workflow tracker
# Args: process_name pid [metadata]
workflow_register_process() {
    local process_name="$1"
    local pid="$2"
    local metadata="${3:-}"

    if workflow_enabled; then
        "$WORKFLOW_TRACKER" register "$process_name" "$pid" "$metadata" 2>/dev/null || true
        return 0
    fi
    return 1
}

# Track a receptor execution
# Args: receptor_name pid
workflow_track_receptor() {
    local receptor="$1"
    local pid="$2"

    if workflow_enabled; then
        "$WORKFLOW_TRACKER" track "$receptor" "$pid" 2>/dev/null &
        return 0
    fi
    return 1
}

# Show workflow status
workflow_show_status() {
    if workflow_enabled; then
        "$WORKFLOW_TRACKER" status "$@"
        return 0
    else
        echo "Workflow tracking not available"
        echo "workflow_tracker.3src not found or not executable"
        return 1
    fi
}

# Generate workflow report
workflow_generate_report() {
    if workflow_enabled; then
        "$WORKFLOW_TRACKER" report
        return 0
    else
        echo "Workflow tracking not available"
        return 1
    fi
}

# Show workflow timeline
workflow_show_timeline() {
    if workflow_enabled; then
        "$WORKFLOW_TRACKER" timeline
        return 0
    else
        echo "Workflow tracking not available"
        return 1
    fi
}

# Auto-detect running processes
workflow_detect_processes() {
    if workflow_enabled; then
        "$WORKFLOW_TRACKER" detect
        return 0
    else
        echo "Workflow tracking not available"
        return 1
    fi
}

# Add workflow banner to output (if enabled)
workflow_banner() {
    if workflow_enabled; then
        echo "║                      [WORKFLOW TRACKING ENABLED]               ║"
    fi
}

# Show workflow PID in output (if enabled)
workflow_show_pid() {
    local pid="$1"
    if workflow_enabled; then
        echo "  Workflow PID: $pid"
    fi
}

# Register current script with workflow tracker
workflow_register_self() {
    local script_name="${1:-${0##*/}}"
    local metadata="${2:-}"

    if workflow_enabled; then
        workflow_register_process "$script_name" "$$" "$metadata"
    fi
}

# ============================================================================
# ENHANCED RECEPTOR TICKLING (Workflow-Aware Wrapper)
# ============================================================================

# Wrapper around tickle_receptor that adds workflow tracking
# This should be called AFTER the original tickle_receptor function
workflow_wrap_tickle() {
    local original_function="$1"
    local receptor="$2"

    if ! workflow_enabled; then
        # No workflow tracking, just call original
        "$original_function" "$receptor"
        return $?
    fi

    # Workflow tracking enabled - enhance the tickle
    # Note: This is a conceptual wrapper. Actual implementation
    # depends on how tickle_receptor is structured.

    echo "Note: Workflow tracking active for this receptor execution"

    # Call original function
    "$original_function" "$receptor"
    local exit_code=$?

    return $exit_code
}

# ============================================================================
# UTILITY FUNCTIONS
# ============================================================================

# Check if a PID is still running
workflow_pid_exists() {
    local pid="$1"
    kill -0 "$pid" 2>/dev/null
}

# Get uptime for a PID
workflow_get_uptime() {
    local pid="$1"
    ps -p "$pid" -o etime= 2>/dev/null || echo "unknown"
}

# Get command for a PID
workflow_get_command() {
    local pid="$1"
    ps -p "$pid" -o args= 2>/dev/null || echo "unknown"
}

# ============================================================================
# INTEGRATION HELPERS
# ============================================================================

# Add workflow commands to help text
workflow_help_section() {
    if workflow_enabled; then
        cat <<'EOF'

Workflow Tracking Commands:
  --workflow-status        Show all tracked workflow processes
  --workflow-report        Generate comprehensive workflow report
  --workflow-timeline      Show execution timeline
  --workflow-detect        Auto-detect running workflow processes
EOF
    fi
}

# Handle workflow-related command-line options
# Returns: 0 if handled, 1 if not a workflow command
workflow_handle_option() {
    local option="$1"

    case "$option" in
        --workflow-status)
            workflow_show_status "${@:2}"
            return 0
            ;;
        --workflow-report)
            workflow_generate_report
            return 0
            ;;
        --workflow-timeline)
            workflow_show_timeline
            return 0
            ;;
        --workflow-detect)
            workflow_detect_processes
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

# ============================================================================
# EXPORT FUNCTIONS
# ============================================================================

# Make functions available to subshells if needed
export -f workflow_enabled 2>/dev/null || true
export -f workflow_register_process 2>/dev/null || true
export -f workflow_track_receptor 2>/dev/null || true

# ============================================================================
# INITIALIZATION COMPLETE
# ============================================================================

# Silent success
true
