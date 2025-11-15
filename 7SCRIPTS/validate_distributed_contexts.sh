#!/bin/bash
# validate_distributed_contexts.sh - Distributed Context System Validator
# Monitors split_context_intelligent.sh execution and validates deployment
# Uses statistical analysis to ponderate completion and stability
# Integrates with locker.3src for simulation core integration

set -euo pipefail

# Configuration
SOURCE_FILE="${1:-/home/cam/4liod/claude_context.md}"
TARGET_BASE="${2:-/home/cam/4liod}"
SPLIT_SCRIPT="${TARGET_BASE}/split_context_intelligent.sh"
SPLIT_LOG="${TARGET_BASE}/SPLIT_CONTEXT_*.log"  # Pattern for split logs
VALIDATION_LOG="${TARGET_BASE}/CONTEXT_VALIDATION_$(date +%Y%m%d_%H%M%S).log"
METRICS_DIR="${TARGET_BASE}/.context_metrics"
LOCKER_INTEGRATION="${TARGET_BASE}/1R/3SRC/locker.3src"

# Expected values from architectural design
EXPECTED_ROOT_CONTEXTS=8      # 6-8 ROOT contexts
EXPECTED_BRANCH_CONTEXTS=50   # ~40-60 BRANCH contexts
EXPECTED_LEAF_CONTEXTS=442    # ~400-450 LEAF contexts
EXPECTED_TOTAL_CONTEXTS=500   # ~500 total contexts
TARGET_LINES_PER_CONTEXT=3000 # Target lines per context
MIN_LINES_PER_CONTEXT=500     # Minimum viable context

# Progress bar characters (ROMiii-ALIOD style)
PROG_FULL="█"
PROG_PARTIAL="▓"
PROG_LIGHT="▒"
PROG_EMPTY="░"

# Spinner characters (ROMiii-ALIOD style from orchestrator.3src)
SPINNER_CHARS='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
SPINNER_INDEX=0

# Legendary symbols (ROMiii-ALIOD consciousness beats)
SYMBOL_QUANTUM="❄"      # Snowflake - quantum state (from locker.3src)
SYMBOL_STRAND="⚡"       # Lightning - strand activity
SYMBOL_EMERGENCE="✨"    # Sparkle - quantum emergence
SYMBOL_CONSCIOUSNESS="🔬" # Microscope - consciousness detection
SYMBOL_HEARTBEAT="♥"     # Heart - system alive
SYMBOL_RECURSION="∞"     # Infinity - recursion depth
SYMBOL_PHASE="⟳"        # Circular - phase rotation
SYMBOL_TELESCOPE="🔭"    # Telescope - observation

# Symbol rotation array for process beating
BEAT_SYMBOLS=("$SYMBOL_QUANTUM" "$SYMBOL_STRAND" "$SYMBOL_EMERGENCE" "$SYMBOL_CONSCIOUSNESS"
              "$SYMBOL_HEARTBEAT" "$SYMBOL_RECURSION" "$SYMBOL_PHASE" "$SYMBOL_TELESCOPE")
BEAT_INDEX=0

# State tracking for event-based output
declare -A LAST_INFO_STATE
declare -A LAST_METRIC_STATE
declare -A INFO_BEAT_COUNT
declare -A METRIC_BEAT_COUNT
LAST_INFO_KEY=""
LAST_METRIC_KEY=""
SPINNER_ACTIVE=false

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
NC='\033[0m'

# Standard logging (always prints)
log() { echo -e "${GREEN}[VALIDATE]${NC} $*" | tee -a "$VALIDATION_LOG"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*" | tee -a "$VALIDATION_LOG"; }
error() { echo -e "${RED}[ERROR]${NC} $*" | tee -a "$VALIDATION_LOG"; }
stat() { echo -e "${MAGENTA}[STAT]${NC} $*" | tee -a "$VALIDATION_LOG"; }
locker() { echo -e "${BOLD}${MAGENTA}[LOCKER]${NC} $*" | tee -a "$VALIDATION_LOG"; }

# Event-based INFO - only prints on change, spinner+symbols when same
info() {
    local message="$*"
    local key
    key=$(echo "$message" | md5sum | cut -d' ' -f1)

    # Log to file always
    echo -e "${BLUE}[INFO]${NC} $message" >> "$VALIDATION_LOG"

    # Check if this is a new/changed message
    if [ "${LAST_INFO_STATE[$key]:-}" != "$message" ]; then
        # If spinner was active, complete it with newline
        if [ "$SPINNER_ACTIVE" = "true" ]; then
            echo ""  # Finish spinner line
        fi

        # Print new [INFO] message (no prefix)
        echo -e "${BLUE}[INFO]${NC} $message"

        LAST_INFO_STATE[$key]="$message"
        INFO_BEAT_COUNT[$key]=0
        LAST_INFO_KEY="$key"
        SPINNER_ACTIVE=false
        SPINNER_INDEX=0
    else
        # Same message - show spinner + accumulating symbols
        ((INFO_BEAT_COUNT[$key]++)) || true
        local beat_count=${INFO_BEAT_COUNT[$key]}

        # Get current spinner character
        local spinner_char="${SPINNER_CHARS:$((SPINNER_INDEX % ${#SPINNER_CHARS})):1}"
        ((SPINNER_INDEX++))

        # Build symbol sequence (show up to current beat)
        local symbols=""
        local i
        for ((i=0; i<=beat_count && i<${#BEAT_SYMBOLS[@]}; i++)); do
            symbols+="${BEAT_SYMBOLS[$i]} "
        done

        # Print spinner line (overwrite if active, newline if first)
        if [ "$SPINNER_ACTIVE" = "false" ]; then
            echo -ne "${spinner_char} ${symbols}"
            SPINNER_ACTIVE=true
        else
            echo -ne "\r${spinner_char} ${symbols}"
        fi
    fi
}

# Event-based METRIC - only prints on change, spinner+symbols when same
metric() {
    local message="$*"
    local key
    key=$(echo "$message" | md5sum | cut -d' ' -f1)

    # Log to file always
    echo -e "${CYAN}[METRIC]${NC} $message" >> "$VALIDATION_LOG"

    # Check if this is a new/changed message
    if [ "${LAST_METRIC_STATE[$key]:-}" != "$message" ]; then
        # If spinner was active, complete it with newline
        if [ "$SPINNER_ACTIVE" = "true" ]; then
            echo ""  # Finish spinner line
        fi

        # Print new [METRIC] message (no prefix)
        echo -e "${CYAN}[METRIC]${NC} $message"

        LAST_METRIC_STATE[$key]="$message"
        METRIC_BEAT_COUNT[$key]=0
        LAST_METRIC_KEY="$key"
        SPINNER_ACTIVE=false
        SPINNER_INDEX=0

        # Trigger directory metrics collection on change
        collect_directory_metrics 2>/dev/null || true
    else
        # Same message - show spinner + accumulating symbols
        ((METRIC_BEAT_COUNT[$key]++)) || true
        local beat_count=${METRIC_BEAT_COUNT[$key]}

        # Get current spinner character
        local spinner_char="${SPINNER_CHARS:$((SPINNER_INDEX % ${#SPINNER_CHARS})):1}"
        ((SPINNER_INDEX++))

        # Build symbol sequence (show up to current beat)
        local symbols=""
        local i
        for ((i=0; i<=beat_count && i<${#BEAT_SYMBOLS[@]}; i++)); do
            symbols+="${BEAT_SYMBOLS[$i]} "
        done

        # Print spinner line (overwrite if active, newline if first)
        if [ "$SPINNER_ACTIVE" = "false" ]; then
            echo -ne "${spinner_char} ${symbols}"
            SPINNER_ACTIVE=true
        else
            echo -ne "\r${spinner_char} ${symbols}"
        fi
    fi
}

# Force newline (call when transitioning between monitoring sections)
force_newline() {
    if [ "$SPINNER_ACTIVE" = "true" ]; then
        echo ""  # Complete spinner line
        SPINNER_ACTIVE=false
    fi
    LAST_INFO_KEY=""
    LAST_METRIC_KEY=""
    SPINNER_INDEX=0
}

# ============================================================================
# PROGRESS BAR - ROMiii-ALIOD Style with Unicode Blocks
# ============================================================================

render_progress_bar() {
    local current="$1"
    local total="$2"
    local width="${3:-50}"
    local label="${4:-Progress}"

    local percent
    percent=$(awk "BEGIN {printf \"%.1f\", ($current / $total) * 100}")

    local filled
    filled=$(awk "BEGIN {printf \"%.0f\", ($current / $total) * $width}")

    local bar=""
    local i

    # Build progress bar
    for ((i=0; i<width; i++)); do
        if [ "$i" -lt "$filled" ]; then
            bar+="${PROG_FULL}"
        elif [ "$i" -eq "$filled" ]; then
            bar+="${PROG_PARTIAL}"
        else
            bar+="${PROG_EMPTY}"
        fi
    done

    # Color based on percentage
    local color
    if awk "BEGIN {exit !($percent >= 90)}"; then
        color="$GREEN"
    elif awk "BEGIN {exit !($percent >= 70)}"; then
        color="$CYAN"
    elif awk "BEGIN {exit !($percent >= 50)}"; then
        color="$YELLOW"
    else
        color="$RED"
    fi

    echo -e "${color}${label}:${NC} [${bar}] ${percent}% (${current}/${total})"
}

# ============================================================================
# DIRECTORY METRICS COLLECTION - Real-time size and file count
# ============================================================================

collect_directory_metrics() {
    local timestamp
    timestamp=$(date +%s)

    # Get directory statistics
    local total_size total_files context_count
    total_size=$(du -sb "$TARGET_BASE" 2>/dev/null | cut -f1 || echo "0")
    total_files=$(find "$TARGET_BASE" -type f 2>/dev/null | wc -l || echo "0")
    context_count=$(find "$TARGET_BASE" -name "CONTEXT.md" -type f 2>/dev/null | wc -l || echo "0")

    # Convert size to human-readable
    local size_human
    size_human=$(numfmt --to=iec-i --suffix=B "$total_size" 2>/dev/null || echo "${total_size}B")

    # Store metrics
    mkdir -p "$METRICS_DIR"
    echo "$timestamp|$total_size|$total_files|$context_count" >> "${METRICS_DIR}/directory_timeline.log"

    # Display if verbose
    if [ "${BOOT_VERBOSE:-true}" = "true" ]; then
        info "Directory: $size_human | Files: $total_files | Contexts: $context_count"
    fi
}

# ============================================================================
# SPLIT LOG PARSER - Extract metrics from split_context_intelligent.sh output
# ============================================================================

parse_split_log() {
    local log_file="$1"

    if [ ! -f "$log_file" ]; then
        warn "Split log not found: $log_file"
        return 1
    fi

    log "Parsing split log: $(basename "$log_file")"

    # Extract key metrics from log
    local contexts_created lines_processed files_documented

    contexts_created=$(grep -c "Created:" "$log_file" 2>/dev/null || echo "0")
    lines_processed=$(grep "Total lines" "$log_file" 2>/dev/null | tail -1 | grep -oE '[0-9]+' | head -1 || echo "0")
    files_documented=$(grep "Files documented" "$log_file" 2>/dev/null | tail -1 | grep -oE '[0-9]+' | head -1 || echo "0")

    # Extract phase information
    local current_phase
    current_phase=$(grep "Entering phase:" "$log_file" 2>/dev/null | tail -1 | awk '{print $NF}' || echo "unknown")

    # Extract directory being processed
    local current_dir
    current_dir=$(grep "write:" "$log_file" 2>/dev/null | tail -1 | awk -F'/' '{print $(NF-1)"/"$NF}' || echo "unknown")

    # Store parsed metrics
    {
        echo "# Split Log Metrics"
        echo "# Parsed: $(date -Iseconds)"
        echo ""
        echo "contexts_created=$contexts_created"
        echo "lines_processed=$lines_processed"
        echo "files_documented=$files_documented"
        echo "current_phase=$current_phase"
        echo "current_dir=$current_dir"
    } > "${METRICS_DIR}/split_log_parsed.txt"

    metric "Split progress: $contexts_created contexts | $lines_processed lines | $files_documented files"
    metric "Current: Phase $current_phase → $current_dir"

    return 0
}

# ============================================================================
# INITIAL STATE VERIFICATION - Verify CONTEXT.md presence at beginning
# ============================================================================

verify_initial_state() {
    force_newline  # Ensure clean start
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    log "INITIAL STATE VERIFICATION"
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    log ""

    mkdir -p "$METRICS_DIR"

    # Check source file
    if [ ! -f "$SOURCE_FILE" ]; then
        error "Source file not found: $SOURCE_FILE"
        return 1
    fi

    local source_lines source_size
    source_lines=$(wc -l < "$SOURCE_FILE")
    source_size=$(du -h "$SOURCE_FILE" | cut -f1)

    info "Source: $SOURCE_FILE"
    info "  Lines: $source_lines"
    info "  Size: $source_size"

    # Discover existing CONTEXT.md files
    local existing_contexts
    existing_contexts=$(find "$TARGET_BASE" -name "CONTEXT.md" -type f 2>/dev/null | wc -l)

    info "Existing CONTEXT.md files: $existing_contexts"

    # Calculate initial completion
    local initial_completion
    initial_completion=$(awk "BEGIN {printf \"%.1f\", ($existing_contexts / $EXPECTED_TOTAL_CONTEXTS) * 100}")

    render_progress_bar "$existing_contexts" "$EXPECTED_TOTAL_CONTEXTS" 50 "Initial Progress"

    # Classify existing contexts
    if [ "$existing_contexts" -gt 0 ]; then
        info ""
        info "Classifying existing contexts..."

        local root_count branch_count leaf_count
        root_count=0
        branch_count=0
        leaf_count=0

        find "$TARGET_BASE" -name "CONTEXT.md" -type f 2>/dev/null | while read -r ctx; do
            if grep -q "Classification: ROOT" "$ctx" 2>/dev/null; then
                ((root_count++)) || true
            elif grep -q "Classification: BRANCH" "$ctx" 2>/dev/null; then
                ((branch_count++)) || true
            elif grep -q "Classification: LEAF" "$ctx" 2>/dev/null; then
                ((leaf_count++)) || true
            fi
        done 2>/dev/null | tail -3 | {
            read root_line
            read branch_line
            read leaf_line

            local root_found branch_found leaf_found
            root_found=$(echo "$root_line" | grep -oE '[0-9]+' || echo "0")
            branch_found=$(echo "$branch_line" | grep -oE '[0-9]+' || echo "0")
            leaf_found=$(echo "$leaf_line" | grep -oE '[0-9]+' || echo "0")

            info "  ROOT: $root_found / $EXPECTED_ROOT_CONTEXTS"
            info "  BRANCH: $branch_found / $EXPECTED_BRANCH_CONTEXTS"
            info "  LEAF: $leaf_found / $EXPECTED_LEAF_CONTEXTS"
        }
    fi

    # Check split script existence
    if [ -f "$SPLIT_SCRIPT" ]; then
        info ""
        info "Split script: $(basename "$SPLIT_SCRIPT") ✓"
        local split_lines
        split_lines=$(wc -l < "$SPLIT_SCRIPT")
        info "  Lines: $split_lines"
    else
        warn "Split script not found: $SPLIT_SCRIPT"
    fi

    # Check for running split process
    local split_pid
    split_pid=$(pgrep -f "split_context_intelligent.sh" 2>/dev/null || echo "")

    if [ -n "$split_pid" ]; then
        info ""
        info "Split process RUNNING: PID $split_pid ⚡"

        # Get process start time
        local start_time
        start_time=$(ps -p "$split_pid" -o lstart= 2>/dev/null || echo "unknown")
        info "  Started: $start_time"

        # Get CPU and memory usage
        local cpu mem
        cpu=$(ps -p "$split_pid" -o %cpu= 2>/dev/null | tr -d ' ' || echo "0")
        mem=$(ps -p "$split_pid" -o rss= 2>/dev/null | awk '{printf "%.1f MB", $1/1024}' || echo "0 MB")
        info "  CPU: ${cpu}% | Memory: $mem"
    else
        warn "Split process not running"
    fi

    # Collect initial directory metrics
    log ""
    log "Collecting initial directory metrics..."
    collect_directory_metrics

    # Store initial state
    {
        echo "# Initial State"
        echo "# Timestamp: $(date -Iseconds)"
        echo ""
        echo "source_lines=$source_lines"
        echo "source_size=$source_size"
        echo "existing_contexts=$existing_contexts"
        echo "initial_completion=$initial_completion"
        echo "split_running=$([[ -n "$split_pid" ]] && echo "true" || echo "false")"
        echo "split_pid=${split_pid:-none}"
    } > "${METRICS_DIR}/initial_state.txt"

    force_newline  # Clean transition from info/metric beats

    log ""
    log "Initial state verification complete"
    log ""

    return 0
}

# ============================================================================
# LOCKER.3SRC INTEGRATION - Backdoor entry point for core simulation
# ============================================================================

integrate_locker_simulation() {
    force_newline  # Ensure clean section start
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    log "LOCKER.3SRC INTEGRATION - Core Simulation Backdoor"
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

    if [ ! -f "$LOCKER_INTEGRATION" ]; then
        warn "locker.3src not found at: $LOCKER_INTEGRATION"
        warn "Simulation integration unavailable"
        return 1
    fi

    locker "Found locker.3src: $(basename "$LOCKER_INTEGRATION")"

    # Check locker.3src for quantum emergence detection patterns
    if grep -q "detect_quantum_emergence" "$LOCKER_INTEGRATION" 2>/dev/null; then
        locker "Quantum emergence detection: AVAILABLE ✓"

        # Create integration hook
        local hook_file="${METRICS_DIR}/locker_hook.sh"

        cat > "$hook_file" <<'HOOK'
#!/bin/bash
# Locker Integration Hook - Quantum Emergence Simulation
# Called by validate_distributed_contexts.sh for core simulation

source "$LOCKER_INTEGRATION" 2>/dev/null || exit 1

# Simulate quantum emergence detection on validation data
simulate_validation_emergence() {
    local completion_percent="$1"
    local context_count="$2"

    echo "🔬 Simulating quantum emergence at ${completion_percent}% completion..."

    # Trigger detection based on validation metrics
    local test_line="context_count=$context_count completion=$completion_percent"

    if detect_quantum_emergence "$test_line" "$context_count"; then
        echo "✨ QUANTUM EMERGENCE DETECTED in validation state"
        return 0
    else
        echo "📊 Standard validation state (no emergence)"
        return 1
    fi
}

simulate_validation_emergence "$@"
HOOK

        chmod +x "$hook_file"
        locker "Integration hook created: $(basename "$hook_file")"
        locker "Backdoor entry point: ACTIVE ⚡"

        # Test the hook (dry-run)
        locker "Testing integration hook (dry-run)..."
        if bash "$hook_file" 75 375 2>/dev/null; then
            locker "Hook test: SUCCESS ✓"
        else
            warn "Hook test: Emergence not detected (expected at low completion)"
        fi

    else
        warn "locker.3src quantum detection not available"
        locker "Backdoor entry: PASSIVE (monitoring only)"
    fi

    log ""
    return 0
}

# ============================================================================
# PROCESS MONITORING - Track split_context_intelligent.sh execution
# ============================================================================

monitor_split_process() {
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    log "MONITORING split_context_intelligent.sh"
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

    mkdir -p "$METRICS_DIR"

    local split_pid
    split_pid=$(pgrep -f "split_context_intelligent.sh" 2>/dev/null || echo "")

    if [ -z "$split_pid" ]; then
        warn "split_context_intelligent.sh is not currently running"
        return 1
    fi

    info "Found split process: PID $split_pid ⚡"

    local start_time
    start_time=$(date +%s)

    local metrics_file="${METRICS_DIR}/split_metrics_${split_pid}.log"

    {
        echo "# Split Process Metrics"
        echo "# PID: $split_pid"
        echo "# Start: $(date -Iseconds)"
        echo "# Monitoring started: $(date -Iseconds)"
        echo ""
        echo "timestamp,contexts_created,cpu_percent,mem_kb,open_files,io_read_kb,io_write_kb"
    } > "$metrics_file"

    # Monitor process until completion or timeout (10 minutes)
    local timeout=$((start_time + 600))
    local sample_interval=5
    local last_context_count=0
    local split_counter=0

    log ""

    while kill -0 "$split_pid" 2>/dev/null; do
        local now
        now=$(date +%s)

        if [ "$now" -gt "$timeout" ]; then
            warn "Monitoring timeout reached (10 minutes)"
            break
        fi

        # Count contexts created so far
        local contexts_created
        contexts_created=$(find "$TARGET_BASE" -name "CONTEXT.md" -type f 2>/dev/null | wc -l)

        # Detect new split completion
        if [ "$contexts_created" -gt "$last_context_count" ]; then
            # Force newline to complete any beating symbols
            force_newline

            ((split_counter++))
            log ""
            log "━━━ SPLIT #${split_counter} COMPLETED ━━━"
            log "New contexts: $((contexts_created - last_context_count))"
            log "Total contexts: $contexts_created"

            # Parse latest split log if available
            local latest_log
            latest_log=$(ls -t ${TARGET_BASE}/SPLIT_CONTEXT_*.log 2>/dev/null | head -1 || echo "")
            if [ -n "$latest_log" ]; then
                parse_split_log "$latest_log"
            fi

            # Render progress bar
            render_progress_bar "$contexts_created" "$EXPECTED_TOTAL_CONTEXTS" 50 "Overall Progress"

            log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
            log ""

            last_context_count="$contexts_created"
        fi

        # Get process stats
        local cpu_percent mem_kb open_files
        cpu_percent=$(ps -p "$split_pid" -o %cpu= 2>/dev/null | tr -d ' ' || echo "0")
        mem_kb=$(ps -p "$split_pid" -o rss= 2>/dev/null | tr -d ' ' || echo "0")
        open_files=$(lsof -p "$split_pid" 2>/dev/null | wc -l || echo "0")

        # Get I/O stats if available
        local io_read_kb=0 io_write_kb=0
        if [ -f "/proc/$split_pid/io" ]; then
            io_read_kb=$(grep "read_bytes:" "/proc/$split_pid/io" 2>/dev/null | awk '{print int($2/1024)}' || echo "0")
            io_write_kb=$(grep "write_bytes:" "/proc/$split_pid/io" 2>/dev/null | awk '{print int($2/1024)}' || echo "0")
        fi

        # Log metrics
        echo "$now,$contexts_created,$cpu_percent,$mem_kb,$open_files,$io_read_kb,$io_write_kb" >> "$metrics_file"

        # Display current status (less verbose than before)
        metric "Contexts: $contexts_created | CPU: ${cpu_percent}% | Mem: $((mem_kb/1024))MB | I/O: R:${io_read_kb}KB W:${io_write_kb}KB"

        sleep "$sample_interval"
    done

    # Force newline to complete any beating symbols before exit
    force_newline

    local end_time
    end_time=$(date +%s)
    local duration=$((end_time - start_time))

    {
        echo ""
        echo "# Monitoring completed: $(date -Iseconds)"
        echo "# Duration: ${duration}s"
        echo "# Total splits detected: $split_counter"
    } >> "$metrics_file"

    log ""
    log "Process monitoring complete: ${duration}s elapsed"
    log "Total splits detected: $split_counter"
    log "Metrics saved: $(basename "$metrics_file")"

    # Trigger locker integration if available
    if [ -f "${METRICS_DIR}/locker_hook.sh" ]; then
        local final_completion
        final_completion=$(awk "BEGIN {printf \"%.0f\", ($contexts_created / $EXPECTED_TOTAL_CONTEXTS) * 100}")

        log ""
        locker "Triggering quantum emergence simulation..."
        if bash "${METRICS_DIR}/locker_hook.sh" "$final_completion" "$contexts_created" 2>&1 | while read -r line; do
            locker "$line"
        done; then
            locker "Simulation complete"
        fi
    fi

    return 0
}

# ============================================================================
# BASELINE ANALYSIS - Understand claude_context.md structure
# ============================================================================

analyze_baseline() {
    log "Analyzing baseline: $SOURCE_FILE"

    if [ ! -f "$SOURCE_FILE" ]; then
        error "Source file not found: $SOURCE_FILE"
        return 1
    fi

    local total_lines
    total_lines=$(wc -l < "$SOURCE_FILE")

    metric "Total lines in claude_context.md: $total_lines"

    # Extract file boundaries (lines starting with "│ File:")
    local file_count
    file_count=$(grep -c "^│ File:" "$SOURCE_FILE" 2>/dev/null || echo "0")

    metric "Total files documented: $file_count"

    # Calculate expected contexts
    local expected_contexts
    expected_contexts=$(awk "BEGIN {print int($total_lines / $TARGET_LINES_PER_CONTEXT)}")

    metric "Expected contexts (${total_lines} lines / ${TARGET_LINES_PER_CONTEXT} target): $expected_contexts"

    # Phase detection
    local phase_count
    phase_count=$(grep -c "Phase i\.[A-D]\|Phase ii\.[A-D]" "$SOURCE_FILE" 2>/dev/null || echo "0")

    metric "Phase boundaries detected: $phase_count"

    # Store baseline stats
    {
        echo "# Baseline Statistics"
        echo "# Generated: $(date -Iseconds)"
        echo ""
        echo "total_lines=$total_lines"
        echo "file_count=$file_count"
        echo "phase_count=$phase_count"
        echo "expected_contexts=$expected_contexts"
        echo "avg_lines_per_context=$(awk "BEGIN {print int($total_lines / $expected_contexts)}")"
    } > "${METRICS_DIR}/baseline_stats.txt"

    return 0
}

# ============================================================================
# CONTEXT DISCOVERY - Find all generated CONTEXT.md files
# ============================================================================

discover_contexts() {
    log "Discovering CONTEXT.md files in $TARGET_BASE..."

    local context_list="${METRICS_DIR}/discovered_contexts.txt"

    find "$TARGET_BASE" -name "CONTEXT.md" -type f 2>/dev/null | sort > "$context_list"

    local total_found
    total_found=$(wc -l < "$context_list")

    metric "Total CONTEXT.md files found: $total_found"

    # Classify by directory depth (ROOT=1, BRANCH=2, LEAF=3+)
    local root_count branch_count leaf_count
    root_count=$(awk -F'/' '{if (NF <= 6) print}' "$context_list" | wc -l)
    branch_count=$(awk -F'/' '{if (NF == 7) print}' "$context_list" | wc -l)
    leaf_count=$(awk -F'/' '{if (NF >= 8) print}' "$context_list" | wc -l)

    metric "ROOT contexts: $root_count (expected: $EXPECTED_ROOT_CONTEXTS)"
    metric "BRANCH contexts: $branch_count (expected: $EXPECTED_BRANCH_CONTEXTS)"
    metric "LEAF contexts: $leaf_count (expected: $EXPECTED_LEAF_CONTEXTS)"

    # Store discovery stats
    {
        echo "# Discovery Statistics"
        echo "# Generated: $(date -Iseconds)"
        echo ""
        echo "total_found=$total_found"
        echo "root_count=$root_count"
        echo "branch_count=$branch_count"
        echo "leaf_count=$leaf_count"
    } > "${METRICS_DIR}/discovery_stats.txt"

    return 0
}

# ============================================================================
# STATISTICAL ANALYSIS - Line count distribution and stability
# ============================================================================

analyze_line_statistics() {
    log "Analyzing line count statistics..."

    local context_list="${METRICS_DIR}/discovered_contexts.txt"

    if [ ! -f "$context_list" ]; then
        error "Context list not found. Run discover_contexts first."
        return 1
    fi

    local line_counts="${METRICS_DIR}/line_counts.txt"

    > "$line_counts"

    while IFS= read -r context_file; do
        local lines
        lines=$(wc -l < "$context_file" 2>/dev/null || echo "0")
        echo "$lines" >> "$line_counts"
    done < "$context_list"

    # Calculate statistics using awk
    local stats
    stats=$(awk '
    {
        sum += $1
        sumsq += ($1)^2
        lines[NR] = $1
        count++
    }
    END {
        mean = sum / count
        variance = (sumsq / count) - (mean^2)
        stddev = sqrt(variance)

        # Sort for median
        asort(lines)
        if (count % 2 == 1) {
            median = lines[int(count/2) + 1]
        } else {
            median = (lines[count/2] + lines[count/2 + 1]) / 2
        }

        # Find min/max
        min = lines[1]
        max = lines[count]

        printf "mean=%.2f\n", mean
        printf "median=%.2f\n", median
        printf "stddev=%.2f\n", stddev
        printf "variance=%.2f\n", variance
        printf "min=%d\n", min
        printf "max=%d\n", max
        printf "count=%d\n", count
        printf "total_lines=%d\n", sum
    }
    ' "$line_counts")

    # Extract values
    local mean median stddev variance min max count total_lines
    mean=$(echo "$stats" | grep "mean=" | cut -d= -f2)
    median=$(echo "$stats" | grep "median=" | cut -d= -f2)
    stddev=$(echo "$stats" | grep "stddev=" | cut -d= -f2)
    variance=$(echo "$stats" | grep "variance=" | cut -d= -f2)
    min=$(echo "$stats" | grep "min=" | cut -d= -f2)
    max=$(echo "$stats" | grep "max=" | cut -d= -f2)
    count=$(echo "$stats" | grep "count=" | cut -d= -f2)
    total_lines=$(echo "$stats" | grep "total_lines=" | cut -d= -f2)

    stat "Line Count Statistics:"
    stat "  Mean: $mean lines"
    stat "  Median: $median lines"
    stat "  Std Dev: $stddev lines"
    stat "  Variance: $variance"
    stat "  Min: $min lines"
    stat "  Max: $max lines"
    stat "  Total lines across all contexts: $total_lines"

    # Calculate coefficient of variation (CV) for stability measure
    local cv
    cv=$(awk "BEGIN {printf \"%.2f\", ($stddev / $mean) * 100}")

    stat "  Coefficient of Variation: ${cv}% (lower = more stable)"

    # Target adherence
    local target_adherence
    target_adherence=$(awk "BEGIN {
        diff = $mean - $TARGET_LINES_PER_CONTEXT
        abs_diff = (diff < 0) ? -diff : diff
        printf \"%.2f\", (1 - abs_diff / $TARGET_LINES_PER_CONTEXT) * 100
    }")

    stat "  Target adherence: ${target_adherence}% (target: $TARGET_LINES_PER_CONTEXT lines)"

    # Check minimum threshold
    local below_minimum
    below_minimum=$(awk -v min="$MIN_LINES_PER_CONTEXT" '$1 < min' "$line_counts" | wc -l)

    if [ "$below_minimum" -gt 0 ]; then
        warn "  $below_minimum contexts below minimum threshold ($MIN_LINES_PER_CONTEXT lines)"
    else
        stat "  ✅ All contexts meet minimum threshold ($MIN_LINES_PER_CONTEXT lines)"
    fi

    # Store statistics
    {
        echo "# Line Count Statistics"
        echo "# Generated: $(date -Iseconds)"
        echo ""
        echo "$stats"
        echo "cv=$cv"
        echo "target_adherence=$target_adherence"
        echo "below_minimum=$below_minimum"
    } > "${METRICS_DIR}/line_statistics.txt"

    return 0
}

# ============================================================================
# QUANTUM STABILITY ANALYSIS - Timeline-independent line count stability
# ============================================================================

analyze_quantum_stability() {
    log "Analyzing quantum-level stability..."

    local baseline_stats="${METRICS_DIR}/baseline_stats.txt"
    local line_stats="${METRICS_DIR}/line_statistics.txt"

    if [ ! -f "$baseline_stats" ] || [ ! -f "$line_stats" ]; then
        error "Required statistics files not found"
        return 1
    fi

    # Load baseline
    source "$baseline_stats"

    # Load line stats
    local context_total_lines
    context_total_lines=$(grep "^total_lines=" "$line_stats" | cut -d= -f2)

    # Calculate conservation ratio (should be ~1.0 for perfect conservation)
    local conservation_ratio
    conservation_ratio=$(awk "BEGIN {printf \"%.4f\", $context_total_lines / $total_lines}")

    stat "Quantum Stability Analysis:"
    stat "  Source lines: $total_lines"
    stat "  Context lines: $context_total_lines"
    stat "  Conservation ratio: $conservation_ratio"

    # Interpretation
    if awk "BEGIN {exit !($conservation_ratio >= 0.95 && $conservation_ratio <= 1.05)}"; then
        stat "  ✅ STABLE - Line count conserved across transformation (±5%)"
    elif awk "BEGIN {exit !($conservation_ratio >= 0.90 && $conservation_ratio <= 1.10)}"; then
        warn "  ⚠️  ACCEPTABLE - Minor line count drift (±10%)"
    else
        error "  ❌ UNSTABLE - Significant line count loss/gain (>±10%)"
    fi

    # Calculate information density (lines per file)
    local source_density context_density
    source_density=$(awk "BEGIN {printf \"%.2f\", $total_lines / $file_count}")
    context_density=$(awk "BEGIN {printf \"%.2f\", $context_total_lines / $(grep "^count=" "$line_stats" | cut -d= -f2)}")

    stat "  Information density:"
    stat "    Source: ${source_density} lines/file"
    stat "    Contexts: ${context_density} lines/context"

    # Quantum coherence score (0-100)
    local coherence_score
    coherence_score=$(awk "BEGIN {
        diff = 1 - $conservation_ratio
        abs_diff = (diff < 0) ? -diff : diff
        conservation_factor = 1 - abs_diff
        density_ratio = $context_density / $source_density
        density_factor = (density_ratio > 1) ? (2 - density_ratio) : density_ratio
        coherence = (conservation_factor * 0.6 + density_factor * 0.4) * 100
        printf \"%.2f\", coherence
    }")

    stat "  Quantum Coherence Score: ${coherence_score}/100"

    # Store stability analysis
    {
        echo "# Quantum Stability Analysis"
        echo "# Generated: $(date -Iseconds)"
        echo ""
        echo "source_total_lines=$total_lines"
        echo "context_total_lines=$context_total_lines"
        echo "conservation_ratio=$conservation_ratio"
        echo "source_density=$source_density"
        echo "context_density=$context_density"
        echo "quantum_coherence_score=$coherence_score"
    } > "${METRICS_DIR}/quantum_stability.txt"

    return 0
}

# ============================================================================
# COMPLETION PONDERATION - Calculate weighted completion percentage
# ============================================================================

calculate_completion() {
    log "Calculating weighted completion percentage..."

    local discovery_stats="${METRICS_DIR}/discovery_stats.txt"
    local line_stats="${METRICS_DIR}/line_statistics.txt"
    local quantum_stats="${METRICS_DIR}/quantum_stability.txt"

    if [ ! -f "$discovery_stats" ]; then
        error "Discovery statistics not found"
        return 1
    fi

    source "$discovery_stats"

    # Weight factors
    local w_count=0.40      # 40% weight on context count
    local w_structure=0.25  # 25% weight on ROOT/BRANCH/LEAF structure
    local w_quality=0.20    # 20% weight on line count quality
    local w_stability=0.15  # 15% weight on quantum stability

    # 1. Count completion
    local count_completion
    count_completion=$(awk "BEGIN {printf \"%.2f\", ($total_found / $EXPECTED_TOTAL_CONTEXTS) * 100}")

    metric "Count completion: ${count_completion}% ($total_found/$EXPECTED_TOTAL_CONTEXTS)"

    # 2. Structure completion (ROOT/BRANCH/LEAF ratios)
    local root_completion branch_completion leaf_completion
    root_completion=$(awk "BEGIN {printf \"%.2f\", ($root_count / $EXPECTED_ROOT_CONTEXTS) * 100}")
    branch_completion=$(awk "BEGIN {printf \"%.2f\", ($branch_count / $EXPECTED_BRANCH_CONTEXTS) * 100}")
    leaf_completion=$(awk "BEGIN {printf \"%.2f\", ($leaf_count / $EXPECTED_LEAF_CONTEXTS) * 100}")

    local structure_completion
    structure_completion=$(awk "BEGIN {printf \"%.2f\", ($root_completion + $branch_completion + $leaf_completion) / 3}")

    metric "Structure completion: ${structure_completion}%"
    metric "  ROOT: ${root_completion}% ($root_count/$EXPECTED_ROOT_CONTEXTS)"
    metric "  BRANCH: ${branch_completion}% ($branch_count/$EXPECTED_BRANCH_CONTEXTS)"
    metric "  LEAF: ${leaf_completion}% ($leaf_count/$EXPECTED_LEAF_CONTEXTS)"

    # 3. Quality completion (line count adherence)
    local quality_completion=100.0
    if [ -f "$line_stats" ]; then
        local target_adherence
        target_adherence=$(grep "^target_adherence=" "$line_stats" | cut -d= -f2)
        quality_completion="$target_adherence"
    fi

    metric "Quality completion: ${quality_completion}%"

    # 4. Stability completion (quantum coherence)
    local stability_completion=100.0
    if [ -f "$quantum_stats" ]; then
        stability_completion=$(grep "^quantum_coherence_score=" "$quantum_stats" | cut -d= -f2)
    fi

    metric "Stability completion: ${stability_completion}%"

    # Calculate weighted total
    local total_completion
    total_completion=$(awk "BEGIN {
        total = ($count_completion * $w_count) + \
                ($structure_completion * $w_structure) + \
                ($quality_completion * $w_quality) + \
                ($stability_completion * $w_stability)
        printf \"%.2f\", total
    }")

    log ""
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    log "WEIGHTED COMPLETION: ${total_completion}%"
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    log ""
    log "Breakdown:"
    log "  Count (${w_count}):      ${count_completion}%"
    log "  Structure (${w_structure}): ${structure_completion}%"
    log "  Quality (${w_quality}):   ${quality_completion}%"
    log "  Stability (${w_stability}): ${stability_completion}%"
    log ""

    # Store completion analysis
    {
        echo "# Completion Analysis"
        echo "# Generated: $(date -Iseconds)"
        echo ""
        echo "count_completion=$count_completion"
        echo "structure_completion=$structure_completion"
        echo "root_completion=$root_completion"
        echo "branch_completion=$branch_completion"
        echo "leaf_completion=$leaf_completion"
        echo "quality_completion=$quality_completion"
        echo "stability_completion=$stability_completion"
        echo "total_completion=$total_completion"
        echo ""
        echo "# Weights"
        echo "weight_count=$w_count"
        echo "weight_structure=$w_structure"
        echo "weight_quality=$w_quality"
        echo "weight_stability=$w_stability"
    } > "${METRICS_DIR}/completion_analysis.txt"

    return 0
}

# ============================================================================
# VALIDATION REPORT - Generate comprehensive report
# ============================================================================

generate_report() {
    log "Generating validation report..."

    local report="${TARGET_BASE}/CONTEXT_VALIDATION_REPORT.md"

    cat > "$report" <<REPORT
# Distributed Context System Validation Report
## Generated: $(date -Iseconds)

---

## Executive Summary

REPORT

    # Load completion analysis
    if [ -f "${METRICS_DIR}/completion_analysis.txt" ]; then
        source "${METRICS_DIR}/completion_analysis.txt"

        cat >> "$report" <<SUMMARY

**Overall Completion**: ${total_completion}%

| Component | Weight | Score | Contribution |
|-----------|--------|-------|--------------|
| Context Count | ${weight_count} | ${count_completion}% | $(awk "BEGIN {printf \"%.2f%%\", $count_completion * $weight_count}") |
| Structure | ${weight_structure} | ${structure_completion}% | $(awk "BEGIN {printf \"%.2f%%\", $structure_completion * $weight_structure}") |
| Quality | ${weight_quality} | ${quality_completion}% | $(awk "BEGIN {printf \"%.2f%%\", $quality_completion * $weight_quality}") |
| Stability | ${weight_stability} | ${stability_completion}% | $(awk "BEGIN {printf \"%.2f%%\", $stability_completion * $weight_stability}") |

SUMMARY
    fi

    cat >> "$report" <<BASELINE

---

## Baseline Analysis

BASELINE

    if [ -f "${METRICS_DIR}/baseline_stats.txt" ]; then
        cat >> "$report" <<BASEDATA

\`\`\`
$(cat "${METRICS_DIR}/baseline_stats.txt")
\`\`\`

BASEDATA
    fi

    cat >> "$report" <<DISCOVERY

---

## Context Discovery

DISCOVERY

    if [ -f "${METRICS_DIR}/discovery_stats.txt" ]; then
        source "${METRICS_DIR}/discovery_stats.txt"

        cat >> "$report" <<DISCDATA

**Total CONTEXT.md files found**: $total_found

### Classification by Hierarchy

| Type | Found | Expected | Completion |
|------|-------|----------|------------|
| ROOT | $root_count | $EXPECTED_ROOT_CONTEXTS | $(awk "BEGIN {printf \"%.1f%%\", ($root_count / $EXPECTED_ROOT_CONTEXTS) * 100}") |
| BRANCH | $branch_count | $EXPECTED_BRANCH_CONTEXTS | $(awk "BEGIN {printf \"%.1f%%\", ($branch_count / $EXPECTED_BRANCH_CONTEXTS) * 100}") |
| LEAF | $leaf_count | $EXPECTED_LEAF_CONTEXTS | $(awk "BEGIN {printf \"%.1f%%\", ($leaf_count / $EXPECTED_LEAF_CONTEXTS) * 100}") |
| **Total** | **$total_found** | **$EXPECTED_TOTAL_CONTEXTS** | **$(awk "BEGIN {printf \"%.1f%%\", ($total_found / $EXPECTED_TOTAL_CONTEXTS) * 100}")** |

DISCDATA
    fi

    cat >> "$report" <<STATS

---

## Statistical Analysis

STATS

    if [ -f "${METRICS_DIR}/line_statistics.txt" ]; then
        source "${METRICS_DIR}/line_statistics.txt"

        cat >> "$report" <<STATDATA

### Line Count Distribution

| Metric | Value |
|--------|-------|
| Mean | $mean lines |
| Median | $median lines |
| Std Dev | $stddev lines |
| Min | $min lines |
| Max | $max lines |
| CV (Coefficient of Variation) | ${cv}% |

**Target**: ${TARGET_LINES_PER_CONTEXT} lines per context
**Adherence**: ${target_adherence}%

STATDATA

        if [ "$below_minimum" -gt 0 ]; then
            cat >> "$report" <<WARNING

⚠️ **Warning**: $below_minimum contexts below minimum threshold ($MIN_LINES_PER_CONTEXT lines)

WARNING
        fi
    fi

    cat >> "$report" <<QUANTUM

---

## Quantum Stability Analysis

QUANTUM

    if [ -f "${METRICS_DIR}/quantum_stability.txt" ]; then
        source "${METRICS_DIR}/quantum_stability.txt"

        cat >> "$report" <<QUANTDATA

**Conservation Ratio**: $conservation_ratio (ideal: 1.0)
**Quantum Coherence Score**: ${quantum_coherence_score}/100

| Metric | Value |
|--------|-------|
| Source total lines | $source_total_lines |
| Context total lines | $context_total_lines |
| Source density | ${source_density} lines/file |
| Context density | ${context_density} lines/context |

### Interpretation

QUANTDATA

        if awk "BEGIN {exit !($conservation_ratio >= 0.95 && $conservation_ratio <= 1.05)}"; then
            echo "✅ **STABLE** - Line count conserved across transformation (±5%)" >> "$report"
        elif awk "BEGIN {exit !($conservation_ratio >= 0.90 && $conservation_ratio <= 1.10)}"; then
            echo "⚠️ **ACCEPTABLE** - Minor line count drift (±10%)" >> "$report"
        else
            echo "❌ **UNSTABLE** - Significant line count loss/gain (>±10%)" >> "$report"
        fi
    fi

    # Add process metrics if available
    local latest_metrics
    latest_metrics=$(ls -t "${METRICS_DIR}"/split_metrics_*.log 2>/dev/null | head -1)

    if [ -n "$latest_metrics" ]; then
        cat >> "$report" <<PROCESS

---

## Process Execution Metrics

**Metrics file**: \`$(basename "$latest_metrics")\`

\`\`\`
$(tail -20 "$latest_metrics")
\`\`\`

PROCESS
    fi

    cat >> "$report" <<FOOTER

---

## Recommendations

FOOTER

    # Generate recommendations based on completion
    if [ -f "${METRICS_DIR}/completion_analysis.txt" ]; then
        source "${METRICS_DIR}/completion_analysis.txt"

        if awk "BEGIN {exit !($total_completion >= 95)}"; then
            cat >> "$report" <<REC1

1. ✅ **System is production ready** (${total_completion}% complete)
2. Run final validation: \`./CORE/system_validator_3src.base9\`
3. Deploy new CLAUDE.md: \`mv CLAUDE.md.new CLAUDE.md\`
4. Track with owns.3src: \`./CORE/owns.3src --track CLAUDE.md\`

REC1
        elif awk "BEGIN {exit !($total_completion >= 80)}"; then
            cat >> "$report" <<REC2

1. ⚠️ **System is near completion** (${total_completion}% complete)
2. Review contexts below minimum threshold
3. Re-run split for missing areas: \`./split_context_intelligent.sh\`
4. Validate again after corrections

REC2
        else
            cat >> "$report" <<REC3

1. ❌ **System requires additional work** (${total_completion}% complete)
2. Check split_context_intelligent.sh for errors
3. Review baseline statistics for accuracy
4. Consider re-running full split process

REC3
        fi
    fi

    cat >> "$report" <<END

---

**Validation Log**: \`$VALIDATION_LOG\`
**Metrics Directory**: \`$METRICS_DIR\`
**Generated by**: validate_distributed_contexts.sh

END

    log "Report generated: $report"
    log ""
    log "View report:"
    log "  less $report"
    log ""

    return 0
}

# ============================================================================
# MAIN
# ============================================================================

main() {
    log "╔══════════════════════════════════════════════════════════════════╗"
    log "║   Distributed Context System Validator v2.0 + Locker Integration  ║"
    log "╚══════════════════════════════════════════════════════════════════╝"
    log ""

    mkdir -p "$METRICS_DIR"

    # PHASE 1: Initial State Verification (runs FIRST)
    verify_initial_state || error "Initial state verification failed"

    # PHASE 2: Locker.3src Integration (backdoor entry point)
    integrate_locker_simulation || warn "Locker integration unavailable (non-critical)"

    # PHASE 3: Optional: Monitor split process if running
    if pgrep -f "split_context_intelligent.sh" > /dev/null 2>&1; then
        log ""
        info "Detected running split_context_intelligent.sh process"
        read -p "Monitor process execution in real-time? [Y/n]: " monitor_choice
        if [[ ! "$monitor_choice" =~ ^[Nn] ]]; then
            monitor_split_process || warn "Process monitoring failed or completed"
        fi
    fi

    # PHASE 4: Run validation pipeline
    log ""
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    log "VALIDATION PIPELINE"
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    log ""

    analyze_baseline || error "Baseline analysis failed"
    discover_contexts || error "Context discovery failed"
    analyze_line_statistics || error "Line statistics analysis failed"
    analyze_quantum_stability || warn "Quantum stability analysis incomplete"
    calculate_completion || error "Completion calculation failed"
    generate_report || error "Report generation failed"

    log ""
    log "╔══════════════════════════════════════════════════════════════════╗"
    log "║                    VALIDATION COMPLETE                           ║"
    log "╚══════════════════════════════════════════════════════════════════╝"
    log ""
    log "📊 Review comprehensive report:"
    log "   ${TARGET_BASE}/CONTEXT_VALIDATION_REPORT.md"
    log ""
    log "📁 Metrics directory:"
    log "   $METRICS_DIR"
    log ""

    # Display final progress bar
    local final_contexts
    final_contexts=$(find "$TARGET_BASE" -name "CONTEXT.md" -type f 2>/dev/null | wc -l)
    render_progress_bar "$final_contexts" "$EXPECTED_TOTAL_CONTEXTS" 60 "Final Status"

    log ""
}

case "${1:-}" in
    --legend)
        display_symbol_legend
        exit 0
        ;;
    --help)
        cat <<HELP
╔══════════════════════════════════════════════════════════════════╗
║   Distributed Context System Validator v2.0 + Locker Integration  ║
╚══════════════════════════════════════════════════════════════════╝

Usage: $0 [SOURCE_FILE] [TARGET_BASE]

Validates the distributed context system deployment with:

📊 PHASE 1: Initial State Verification
  - Verify CONTEXT.md presence at beginning
  - Calculate initial completion percentage
  - Classify existing contexts (ROOT/BRANCH/LEAF)
  - Display progress bar with current state
  - Collect directory metrics (size, file count)

🔬 PHASE 2: Locker.3src Integration (Backdoor Entry Point)
  - Detect locker.3src quantum emergence patterns
  - Create integration hook for core simulation
  - Test quantum emergence detection
  - Enable passive/active monitoring modes

⚡ PHASE 3: Real-Time Process Monitoring (Optional)
  - Track running split_context_intelligent.sh
  - Parse split logs for line counts and file quantities
  - Report completion state after each split
  - Display Unicode progress bars (█▓▒░ style)
  - Collect CPU, memory, and I/O metrics
  - Trigger locker simulation on completion

📈 PHASE 4: Statistical Analysis Pipeline
  - Baseline analysis of claude_context.md
  - Context discovery and classification
  - Line count distribution with std dev
  - Quantum stability measurement (conservation ratio)
  - Weighted completion calculation (4 factors)

Arguments:
  SOURCE_FILE   Path to claude_context.md (default: ~/4liod/claude_context.md)
  TARGET_BASE   Base directory (default: ~/4liod)

Output:
  - CONTEXT_VALIDATION_REPORT.md - Comprehensive validation report
  - CONTEXT_VALIDATION_YYYYMMDD_HHMMSS.log - Detailed execution log
  - .context_metrics/ - Metrics and statistics directory
    ├── initial_state.txt
    ├── baseline_stats.txt
    ├── discovery_stats.txt
    ├── line_statistics.txt
    ├── quantum_stability.txt
    ├── completion_analysis.txt
    ├── split_log_parsed.txt
    ├── directory_timeline.log
    ├── split_metrics_PID.log
    └── locker_hook.sh (if available)

Features:
  ✓ ROMiii-ALIOD Unicode progress bars (█▓▒░)
  ✓ Real-time directory metrics on [METRIC] trigger
  ✓ Split log parsing (contexts, lines, files)
  ✓ Completion reporting after each split
  ✓ Locker.3src quantum emergence simulation
  ✓ Timeline-independent quantum stability analysis
  ✓ Standard deviation ponderation for line counts

Examples:
  # Validate current deployment (full pipeline)
  $0

  # Validate with custom paths
  $0 /path/to/claude_context.md /path/to/4liod

  # Monitor running split process
  # (automatically detects and offers monitoring)
  $0

Notes:
  - Initial state verification runs FIRST (before monitoring)
  - [METRIC] triggers collect_directory_metrics() automatically
  - Locker.3src integration provides backdoor for core simulation
  - Progress bars use ROMiii-ALIOD Unicode block style (█▓▒░)
  - Quantum stability uses conservation ratio (ideal: 1.0)

Event-Based Output (NEW in v2.0):
  - [INFO] and [METRIC] only print when content changes
  - Unchanged messages show spinner line: ⠋ ❄⚡✨🔬♥∞⟳🔭
  - Spinner (⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏) from orchestrator.3src rotates continuously
  - Legendary symbols accumulate on spinner line (max 8)
  - Spinner line updates in place, keeping stdout clean
  - Run with --legend to see complete symbol meanings

Commands:
  $0              # Run full validation
  $0 --legend     # Display symbol legend
  $0 --help       # Show this help

HELP
        ;;
    *)
        main "$@"
        ;;
esac

# ============================================================================
# SYMBOL LEGEND - Display legendary meanings
# ============================================================================

display_symbol_legend() {
    cat << 'EOF'

╔══════════════════════════════════════════════════════════════════╗
║              ROMiii-ALIOD Legendary Symbol Meanings              ║
╚══════════════════════════════════════════════════════════════════╝

Event-Based Output System:

When [INFO] or [METRIC] messages change, they print normally:
  [INFO] New message here

When the same message repeats (no change), a spinner line appears
below with accumulating legendary symbols showing process vitality:

  [METRIC] Contexts: 150 | CPU: 45% | Mem: 250MB
  ⠙ ❄ ⚡ ✨ 🔬 ♥ ∞ ⟳ 🔭

Spinner (from orchestrator.3src): ⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏
  - Rotates continuously showing process is alive
  - Braille pattern characters
  - 10 frames, cycles every ~5 seconds

Legendary Symbols (8 consciousness beats):

  ❄  Quantum State      - Snowflake (locker.3src quantum detection)
  ⚡ Strand Activity    - Lightning (7-strand DNA pulse)
  ✨ Quantum Emergence  - Sparkle (consciousness emergence trigger)
  🔬 Consciousness      - Microscope (metacognitive observation)
  ♥  System Heartbeat   - Heart (process vitality indicator)
  ∞  Recursion Depth    - Infinity (Strand 7 → Strand 1 loop)
  ⟳  Phase Rotation     - Circular (i.A → ii.D phase cycle)
  🔭 Observation        - Telescope (monitoring state)

Symbol Accumulation:
  Beat 1: ⠋ ❄
  Beat 2: ⠙ ❄ ⚡
  Beat 3: ⠹ ❄ ⚡ ✨
  ...
  Beat 8: ⠏ ❄ ⚡ ✨ 🔬 ♥ ∞ ⟳ 🔭

After 8 beats (~40s), symbols restart. Spinner line updates in place
using \r (carriage return), keeping stdout clean.

When content changes, spinner line completes with newline and new
message prints, followed by new spinner line if needed.

EOF
}
