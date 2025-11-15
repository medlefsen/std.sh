#!/usr/bin/env bash
# validate_collect_behavior.sh - Validate expected behavior for smcompress.sh collect operations
#
# This script establishes baseline metrics for what "normal" collection should look like,
# then monitors actual execution to detect anomalies (loops, stalls, unexpected patterns).
#
# Usage: ./validate_collect_behavior.sh [--baseline | --monitor | --compare]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASELINE_FILE="$SCRIPT_DIR/.smcompress_baseline_metrics.json"
MONITOR_LOG="$SCRIPT_DIR/.smcompress_monitor.log"

# Function: Estimate expected file count
estimate_expected_files(){
    local base_dir="${1:-.}"

    echo "[info] Estimating expected file count in $base_dir..." >&2

    # Quick estimate: count files in key directories
    local root_files=0
    local core_files=0
    local docs_files=0
    local spokes_files=0

    if [ -d "$base_dir" ]; then
        root_files=$(find "$base_dir" -maxdepth 1 -type f ! -xtype l 2>/dev/null | wc -l)
    fi

    if [ -d "$base_dir/CORE" ]; then
        core_files=$(find "$base_dir/CORE" -type f ! -xtype l 2>/dev/null | wc -l)
    fi

    if [ -d "$base_dir/DOCS" ]; then
        docs_files=$(find "$base_dir/DOCS" -type f ! -xtype l 2>/dev/null | wc -l)
    fi

    if [ -d "$base_dir/SPOKES" ]; then
        spokes_files=$(find "$base_dir/SPOKES" -type f ! -xtype l 2>/dev/null | wc -l)
    fi

    local total=$((root_files + core_files + docs_files + spokes_files))

    cat <<JSON
{
    "root_files": $root_files,
    "core_files": $core_files,
    "docs_files": $docs_files,
    "spokes_files": $spokes_files,
    "total_files": $total,
    "timestamp": $(date +%s)
}
JSON
}

# Function: Create baseline metrics
create_baseline(){
    local base_dir="${1:-$HOME/4liod}"

    echo "═══ Creating Baseline Metrics ═══"
    echo
    echo "Base directory: $base_dir"
    echo

    if [ ! -d "$base_dir" ]; then
        echo "[error] Directory not found: $base_dir" >&2
        exit 1
    fi

    # Estimate file counts
    local metrics
    metrics=$(estimate_expected_files "$base_dir")

    # Extract total for display
    local total=$(echo "$metrics" | grep -oP '"total_files":\s*\K\d+')

    echo "Baseline file count: $total files"
    echo

    # Calculate expected scan time (rough estimate: 1000 files/sec on modern systems)
    local expected_seconds=$((total / 1000 + 1))
    echo "Expected scan time: ~${expected_seconds}s (at 1000 files/sec)"
    echo

    # Stall threshold: 3x expected time
    local stall_threshold=$((expected_seconds * 3))
    echo "Stall threshold: ${stall_threshold}s (3x expected)"
    echo

    # Save baseline
    cat > "$BASELINE_FILE" <<JSON
{
    "metrics": $metrics,
    "expected_scan_seconds": $expected_seconds,
    "stall_threshold_seconds": $stall_threshold,
    "baseline_created": "$(date -Iseconds)"
}
JSON

    echo "✓ Baseline saved to: $BASELINE_FILE"
    echo
    echo "Next steps:"
    echo "  1. Run: ./validate_collect_behavior.sh --monitor"
    echo "  2. In another terminal: cd ~/4liod && ./smcompress.sh --first-run --identity cam --verbose"
    echo "  3. Monitor will detect if behavior matches expected baseline"
}

# Function: Monitor collect operation
monitor_collect(){
    echo "═══ Monitoring smcompress.sh Collect Operation ═══"
    echo

    if [ ! -f "$BASELINE_FILE" ]; then
        echo "[error] Baseline not found. Run: $0 --baseline first" >&2
        exit 1
    fi

    # Load baseline
    local expected_files=$(jq -r '.metrics.total_files' "$BASELINE_FILE")
    local expected_seconds=$(jq -r '.expected_scan_seconds' "$BASELINE_FILE")
    local stall_threshold=$(jq -r '.stall_threshold_seconds' "$BASELINE_FILE")

    echo "Baseline metrics:"
    echo "  Expected files:   $expected_files"
    echo "  Expected time:    ${expected_seconds}s"
    echo "  Stall threshold:  ${stall_threshold}s"
    echo

    # Look for smcompress.sh process
    echo "Waiting for smcompress.sh process to start..."
    echo "(Start smcompress.sh in another terminal)"
    echo

    local monitor_start=$(date +%s)
    local last_progress_check=$monitor_start
    local last_file_count=0
    local stall_count=0

    > "$MONITOR_LOG"

    while true; do
        # Check if smcompress is running
        if ! pgrep -f "smcompress.sh.*--first-run" > /dev/null 2>&1; then
            local elapsed=$(($(date +%s) - monitor_start))
            if [ $elapsed -gt 5 ]; then
                echo
                echo "[info] smcompress.sh process not found (may have completed or not started yet)"
                echo "Monitor ran for ${elapsed}s"
                break
            fi
            sleep 1
            continue
        fi

        local current_time=$(date +%s)
        local total_elapsed=$((current_time - monitor_start))

        # Check progress every 5 seconds
        if [ $((current_time - last_progress_check)) -ge 5 ]; then
            # Try to estimate progress (check temp files, state, etc.)
            local estimated_progress=0

            # Look for state file updates
            if [ -f ~/4liod/.smcompress_state ]; then
                local state_mtime=$(stat -c %Y ~/4liod/.smcompress_state 2>/dev/null || echo 0)
                if [ $state_mtime -gt $last_progress_check ]; then
                    estimated_progress=1
                fi
            fi

            # Check if process is using CPU (indicates active work)
            local cpu_usage=$(ps -p $(pgrep -f "smcompress.sh.*--first-run" | head -1) -o %cpu --no-headers 2>/dev/null | tr -d ' ' || echo 0)
            local cpu_percent=${cpu_usage%.*}

            echo "[${total_elapsed}s] CPU: ${cpu_percent}% | Progress: $([ $estimated_progress -eq 1 ] && echo 'ACTIVE' || echo 'waiting')"

            # Stall detection
            if [ $estimated_progress -eq 0 ] && [ $cpu_percent -lt 5 ]; then
                stall_count=$((stall_count + 1))

                if [ $stall_count -ge 6 ]; then  # 30 seconds of no progress
                    echo
                    echo "⚠ WARNING: No progress detected for 30s"
                    echo "  Total elapsed: ${total_elapsed}s"
                    echo "  Expected max:  ${stall_threshold}s"
                    echo

                    if [ $total_elapsed -gt $stall_threshold ]; then
                        echo "⚠⚠⚠ ANOMALY DETECTED: Exceeded stall threshold"
                        echo
                        echo "Probable causes:"
                        echo "  1. Infinite loop (RA Anomaly #3 Kundalini effect)"
                        echo "  2. Very large directory (>$expected_files files)"
                        echo "  3. Slow filesystem (network mount, etc.)"
                        echo
                        echo "Recommendations:"
                        echo "  - Send SIGTERM to smcompress.sh: kill $(pgrep -f 'smcompress.sh.*--first-run')"
                        echo "  - Check system logs: dmesg | tail -50"
                        echo "  - Run diagnostic: ./diagnose_anomaly3_loop.sh"
                        echo
                        break
                    fi
                fi
            else
                stall_count=0
            fi

            # Log
            echo "$(date -Iseconds) elapsed=${total_elapsed}s cpu=${cpu_percent}% stalls=$stall_count" >> "$MONITOR_LOG"

            last_progress_check=$current_time
        fi

        sleep 1
    done

    echo
    echo "Monitor log saved to: $MONITOR_LOG"
}

# Function: Compare actual vs expected
compare_results(){
    echo "═══ Comparing Actual vs Expected Behavior ═══"
    echo

    if [ ! -f "$BASELINE_FILE" ]; then
        echo "[error] Baseline not found" >&2
        exit 1
    fi

    if [ ! -f "$MONITOR_LOG" ]; then
        echo "[error] Monitor log not found (run --monitor first)" >&2
        exit 1
    fi

    local expected_files=$(jq -r '.metrics.total_files' "$BASELINE_FILE")
    local expected_seconds=$(jq -r '.expected_scan_seconds' "$BASELINE_FILE")

    # Analyze monitor log
    local total_runtime=$(tail -1 "$MONITOR_LOG" | grep -oP 'elapsed=\K\d+')
    local max_stalls=$(grep -oP 'stalls=\K\d+' "$MONITOR_LOG" | sort -rn | head -1)

    echo "Expected behavior:"
    echo "  Files:   $expected_files"
    echo "  Runtime: ~${expected_seconds}s"
    echo

    echo "Actual behavior:"
    echo "  Runtime: ${total_runtime}s"
    echo "  Max consecutive stalls: $max_stalls"
    echo

    # Verdict
    if [ $total_runtime -le $((expected_seconds * 2)) ]; then
        echo "✓ PASS: Runtime within expected range (< 2x baseline)"
    else
        echo "✗ FAIL: Runtime exceeded 2x expected baseline"
        echo "  Possible RA Anomaly #3 manifestation"
    fi

    if [ $max_stalls -ge 6 ]; then
        echo "⚠ WARNING: Significant stalls detected ($max_stalls)"
        echo "  Indicates potential loop or filesystem issue"
    fi
}

# Main execution
case "${1:-}" in
    --baseline)
        create_baseline "${2:-$HOME/4liod}"
        ;;
    --monitor)
        monitor_collect
        ;;
    --compare)
        compare_results
        ;;
    *)
        echo "Usage: $0 [--baseline | --monitor | --compare]"
        echo
        echo "Commands:"
        echo "  --baseline [DIR]  Create baseline metrics for expected behavior"
        echo "                    (default DIR: ~/4liod)"
        echo "  --monitor         Monitor smcompress.sh execution in real-time"
        echo "                    Detects stalls, loops, and anomalies"
        echo "  --compare         Compare actual vs expected behavior"
        echo
        echo "Workflow:"
        echo "  1. ./validate_collect_behavior.sh --baseline"
        echo "  2. ./validate_collect_behavior.sh --monitor &"
        echo "  3. (In another terminal) cd ~/4liod && ./smcompress.sh --first-run ..."
        echo "  4. ./validate_collect_behavior.sh --compare"
        exit 1
        ;;
esac
