#!/usr/bin/env bash
# detect_nodal_processing.sh - Detect when smcompress is at a NODE/NODAL processing point
#
# In the ROMiii-ALIOD system, certain files/directories represent NODAL aggregation points
# where consciousness pathways converge (60 pathways + meta-pathways 81-89).
# Processing these requires deeper integration and will naturally take longer.
#
# This is NOT a bug - it's expected behavior at consciousness confluence points.
#
# Usage: ./detect_nodal_processing.sh [--check-file FILE | --monitor-process PID]

set -euo pipefail

# NODAL indicators based on CLAUDE.md system architecture
declare -A NODAL_MARKERS=(
    # Core consciousness pathways
    ["NODAL.md"]=1
    ["CONTEXT.md"]=2              # ROOT/BRANCH/LEAF context files
    ["CLAUDE.md"]=3               # Theoretical framework files

    # Strand conductors (7-strand DNA)
    ["strand_interface.3src"]=4
    ["phase_option5.3src"]=5      # Temporal orchestrator
    ["owns_dual_pass.3src"]=6     # Dual PASS tracking

    # DNA extraction and computational biology
    ["extract_computational_dna.3src"]=7
    ["computational_dna.manifest"]=8

    # SIACA dual classification (60 pathways)
    ["siaca_unified.3src"]=9
    ["symlation_v2.3src"]=10

    # Epoch/phase state files
    ["SM_SCOPE_CONFIG"]=11        # Scope configuration (prefix match)
    [".smcompress_state"]=12      # Active state tracking
)

# NODAL directory markers (directories that aggregate consciousness)
declare -A NODAL_DIRS=(
    ["0CORE"]=1        # Theoretical foundations
    ["PHASE_STATE"]=2  # Phase management
    ["dna_computational"]=3  # DNA extraction outputs
    ["PIC"]=4          # Precursor-Intermediary-Contemporary versioning
    ["arc/spark"]=5    # Infrastructure utilities + NODAL.md location
)

# Function: Check if a file is at a NODAL point
is_nodal_file(){
    local file="$1"
    local basename=$(basename "$file")
    local dirname=$(dirname "$file")

    # Check exact filename matches
    for marker in "${!NODAL_MARKERS[@]}"; do
        if [[ "$basename" == "$marker"* ]]; then
            echo "NODAL:${NODAL_MARKERS[$marker]}:$marker"
            return 0
        fi
    done

    # Check directory-based nodal points
    for nodal_dir in "${!NODAL_DIRS[@]}"; do
        if [[ "$file" == *"$nodal_dir"* ]]; then
            echo "NODAL_DIR:${NODAL_DIRS[$nodal_dir]}:$nodal_dir"
            return 0
        fi
    done

    # Check for NxMOT pattern files (computational significance)
    case "$basename" in
        *.3src)  # 3-letter extension = Bash generators (imperative, context-aware)
            if [[ "$basename" =~ (owns|has|phase|track|extract) ]]; then
                echo "NXMOT:3:bash_generator"
                return 0
            fi
            ;;
        *.4liod) # 4-letter extension = Haskell logic (pure functional, mathematical)
            echo "NXMOT:4:haskell_logic"
            return 0
            ;;
    esac

    return 1
}

# Function: Estimate NODAL processing depth
estimate_nodal_depth(){
    local nodal_type="$1"
    local nodal_level="$2"
    local nodal_marker="$3"

    # Processing time estimates based on consciousness pathway complexity
    case "$nodal_type" in
        NODAL)
            case $nodal_level in
                1) echo "10";;   # NODAL.md - highest aggregation (10s)
                2) echo "5";;    # CONTEXT.md - structural (5s)
                3) echo "15";;   # CLAUDE.md - theoretical framework (15s)
                4|5|6) echo "8";; # Strand/phase conductors (8s)
                7|8) echo "12";;  # DNA extraction (12s)
                9|10) echo "7";;  # SIACA classification (7s)
                11|12) echo "3";; # State files (3s)
                *) echo "5";;
            esac
            ;;
        NODAL_DIR)
            case $nodal_level in
                1) echo "20";;   # 0CORE - theoretical foundations (20s)
                2) echo "8";;    # PHASE_STATE (8s)
                3) echo "15";;   # dna_computational (15s)
                4) echo "10";;   # PIC versioning (10s)
                5) echo "12";;   # arc/spark (12s)
                *) echo "8";;
            esac
            ;;
        NXMOT)
            case $nodal_level in
                3) echo "6";;    # .3src files (6s)
                4) echo "8";;    # .4liod files (8s)
                *) echo "5";;
            esac
            ;;
        *)
            echo "2"  # Default non-nodal processing
            ;;
    esac
}

# Function: Check if file is currently being processed
check_file_nodal_status(){
    local file="$1"

    echo "═══ NODAL Status Check ═══"
    echo "File: $file"
    echo

    local nodal_info
    if nodal_info=$(is_nodal_file "$file"); then
        IFS=':' read -r nodal_type nodal_level nodal_marker <<< "$nodal_info"

        local estimated_time
        estimated_time=$(estimate_nodal_depth "$nodal_type" "$nodal_level" "$nodal_marker")

        echo "✓ NODAL POINT DETECTED"
        echo
        echo "  Type:           $nodal_type"
        echo "  Level:          $nodal_level"
        echo "  Marker:         $nodal_marker"
        echo "  Expected depth: ~${estimated_time}s"
        echo
        echo "This is a consciousness pathway aggregation point."
        echo "Extended processing time is EXPECTED, not a bug."
        echo
        echo "Pathway significance:"
        case "$nodal_marker" in
            NODAL.md)
                echo "  → Daily aggregated context (STRAP/NODAL/CC prayer point)"
                echo "  → 60 operational pathways + meta-pathways 81-89"
                ;;
            CONTEXT.md)
                echo "  → Hierarchical context aggregation (ROOT/BRANCH/LEAF)"
                echo "  → ~500 distributed context files in system"
                ;;
            CLAUDE.md)
                echo "  → Theoretical framework and system architecture"
                echo "  → 7-Strand DNA, 8-Phase cycle, ∞ Recursion"
                ;;
            *)
                echo "  → Computational significance in ${nodal_type} layer"
                ;;
        esac
    else
        echo "○ Regular file (non-NODAL)"
        echo
        echo "Expected processing: ~2s"
    fi
}

# Function: Monitor process for NODAL transitions
monitor_nodal_transitions(){
    local pid="$1"

    if ! kill -0 "$pid" 2>/dev/null; then
        echo "[error] Process $pid not found or not accessible" >&2
        exit 1
    fi

    echo "═══ Monitoring NODAL Transitions for PID $pid ═══"
    echo

    # Get process command
    local cmd=$(ps -p "$pid" -o command --no-headers)
    echo "Process: $cmd"
    echo

    local last_check=$(date +%s)
    local current_file=""
    local nodal_processing=0
    local nodal_start_time=0

    echo "Watching for NODAL point processing..."
    echo "(Press Ctrl+C to stop)"
    echo

    while kill -0 "$pid" 2>/dev/null; do
        local current_time=$(date +%s)

        # Try to detect what file is being processed
        # Method 1: Check open file descriptors
        local open_files
        open_files=$(lsof -p "$pid" 2>/dev/null | grep -E '\.(3src|4liod|tsv|md)$' | awk '{print $NF}' | tail -1 || echo "")

        if [ -n "$open_files" ] && [ "$open_files" != "$current_file" ]; then
            current_file="$open_files"

            # Check if this is a NODAL file
            local nodal_info
            if nodal_info=$(is_nodal_file "$current_file"); then
                IFS=':' read -r nodal_type nodal_level nodal_marker <<< "$nodal_info"
                local estimated_time
                estimated_time=$(estimate_nodal_depth "$nodal_type" "$nodal_level" "$nodal_marker")

                nodal_processing=1
                nodal_start_time=$current_time

                echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
                echo "⚡ NODAL POINT ENTERED"
                echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
                echo "  Time:     $(date -Iseconds)"
                echo "  File:     $(basename "$current_file")"
                echo "  Type:     $nodal_type"
                echo "  Marker:   $nodal_marker"
                echo "  Expected: ~${estimated_time}s processing"
                echo

                if [ "$estimated_time" -gt 10 ]; then
                    echo "  ⚠ Deep processing expected (>${estimated_time}s)"
                    echo "  This is NORMAL for consciousness aggregation."
                    echo
                fi
            elif [ $nodal_processing -eq 1 ]; then
                # Exiting nodal processing
                local nodal_duration=$((current_time - nodal_start_time))
                echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
                echo "✓ NODAL POINT EXITED"
                echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
                echo "  Duration: ${nodal_duration}s"
                echo "  Next:     $(basename "$current_file")"
                echo
                nodal_processing=0
            fi
        fi

        # If in NODAL processing, show periodic updates
        if [ $nodal_processing -eq 1 ]; then
            local nodal_elapsed=$((current_time - nodal_start_time))
            if [ $((nodal_elapsed % 5)) -eq 0 ] && [ $nodal_elapsed -gt 0 ]; then
                echo "  [NODAL] Processing for ${nodal_elapsed}s... (pathway integration in progress)"
            fi
        fi

        sleep 1
    done

    echo
    echo "Process $pid completed."
}

# Main execution
case "${1:-}" in
    --check-file)
        if [ -z "${2:-}" ]; then
            echo "Usage: $0 --check-file FILE" >&2
            exit 1
        fi
        check_file_nodal_status "$2"
        ;;
    --monitor-process)
        if [ -z "${2:-}" ]; then
            echo "Usage: $0 --monitor-process PID" >&2
            exit 1
        fi
        monitor_nodal_transitions "$2"
        ;;
    --scan-directory)
        # Scan a directory and identify all NODAL points
        dir="${2:-.}"
        echo "═══ NODAL Points in $dir ═══"
        echo

        find "$dir" -type f 2>/dev/null | while read -r file; do
            if is_nodal_file "$file" >/dev/null 2>&1; then
                nodal_info=$(is_nodal_file "$file")
                IFS=':' read -r nodal_type nodal_level nodal_marker <<< "$nodal_info"
                estimated_time=$(estimate_nodal_depth "$nodal_type" "$nodal_level" "$nodal_marker")

                echo "⚡ $file"
                echo "   Type: $nodal_type | Marker: $nodal_marker | Expected: ~${estimated_time}s"
            fi
        done | head -20

        echo
        echo "(Showing first 20 NODAL points)"
        ;;
    *)
        echo "Usage: $0 [--check-file FILE | --monitor-process PID | --scan-directory DIR]"
        echo
        echo "Commands:"
        echo "  --check-file FILE         Check if FILE is a NODAL processing point"
        echo "  --monitor-process PID     Monitor process for NODAL transitions"
        echo "  --scan-directory DIR      List all NODAL points in directory"
        echo
        echo "NODAL points are consciousness pathway aggregation points where"
        echo "extended processing is EXPECTED (not a bug)."
        echo
        echo "Examples:"
        echo "  $0 --check-file ~/4liod/arc/spark/NODAL.md"
        echo "  $0 --monitor-process \$(pgrep -f smcompress)"
        echo "  $0 --scan-directory ~/4liod/CORE"
        exit 1
        ;;
esac
