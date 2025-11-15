#!/usr/bin/env bash
# CORE/forloop_memory.inc
# Persistent Memory System for Tri-Mode Loop Architecture
# Sourced by: findloop/askloop/tagloop implementations
#
# Created: 2025-11-10
# Status: Phase 2 Implementation (Memory System)
#
# Theory: See TRIMODE_LOOP_ARCHITECTURE.md
#
# Memory Structure:
#   .forloop_memory/
#   ├── tagloop/    - Token navigation memory
#   ├── askloop/    - Query condition memory
#   └── findloop/   - Pattern discovery memory
#
# Each mode stores:
#   - Usage logs (timestamp | pattern | location | result_count | status)
#   - Result cache (pattern → results for fast lookup)
#   - Cross-mode mappings (mode_to_mode.map)
#
# Cross-Learning:
#   tagloop → teaches → askloop
#   askloop → teaches → findloop
#   findloop → can ascend to → tagloop/askloop

# ==============================================================================
# I. MEMORY SYSTEM CONFIGURATION
# ==============================================================================

# Memory directory location
FORLOOP_MEMORY_DIR="${FORLOOP_MEMORY_DIR:-$HOME/.forloop_memory}"

# Modes
declare -ga FORLOOP_MODES=("tagloop" "askloop" "findloop")

# Status codes
declare -ga FORLOOP_STATUS_CODES=("SUCCESS" "FAILED" "EMPTY" "ERROR")

# ==============================================================================
# II. MEMORY INITIALIZATION
# ==============================================================================

forloop_memory_init() {
    local mode="$1"  # tagloop, askloop, or findloop

    # Validate mode
    if [[ ! " ${FORLOOP_MODES[@]} " =~ " ${mode} " ]]; then
        echo "ERROR: Invalid mode '$mode' (must be tagloop, askloop, or findloop)" >&2
        return 1
    fi

    # Create mode directory
    mkdir -p "$FORLOOP_MEMORY_DIR/$mode"

    # Create log files
    local mode_dir="$FORLOOP_MEMORY_DIR/$mode"
    touch "$mode_dir/${mode}_used.log"
    touch "$mode_dir/${mode}_results.cache"
    touch "$mode_dir/${mode}_sequences.log"

    # Create cross-mode mapping files
    for target_mode in "${FORLOOP_MODES[@]}"; do
        if [[ "$target_mode" != "$mode" ]]; then
            touch "$mode_dir/${mode}_to_${target_mode}.map"
        fi
    done

    # Create mode-specific structures
    case "$mode" in
        tagloop)
            touch "$mode_dir/token_sequences.log"
            touch "$mode_dir/tokens_used.log"
            ;;
        askloop)
            touch "$mode_dir/conditions_used.log"
            touch "$mode_dir/successful_patterns.log"
            ;;
        findloop)
            touch "$mode_dir/patterns_used.log"
            touch "$mode_dir/files_found.cache"
            ;;
    esac

    return 0
}

# Initialize all modes
forloop_memory_init_all() {
    local initialized=0

    for mode in "${FORLOOP_MODES[@]}"; do
        if forloop_memory_init "$mode"; then
            ((initialized++))
        fi
    done

    if [[ "$initialized" -eq 3 ]]; then
        echo "✅ Memory system initialized (3/3 modes)" >&2
        return 0
    else
        echo "❌ Memory initialization incomplete ($initialized/3 modes)" >&2
        return 1
    fi
}

# ==============================================================================
# III. MEMORY STORAGE (Write Operations)
# ==============================================================================

forloop_memory_store() {
    local mode="$1"        # tagloop, askloop, or findloop
    local pattern="$2"     # The pattern/token/condition used
    local location="$3"    # Where it was used (directory path)
    local result_count="$4" # How many results
    local status="${5:-SUCCESS}" # SUCCESS, FAILED, EMPTY, ERROR

    # Validate mode
    if [[ ! " ${FORLOOP_MODES[@]} " =~ " ${mode} " ]]; then
        echo "ERROR: Invalid mode '$mode'" >&2
        return 1
    fi

    # Initialize if needed
    if [[ ! -d "$FORLOOP_MEMORY_DIR/$mode" ]]; then
        forloop_memory_init "$mode"
    fi

    # Timestamp
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')

    # Log file
    local log_file="$FORLOOP_MEMORY_DIR/$mode/${mode}_used.log"

    # Store entry
    echo "$timestamp | $pattern | $location | $result_count | $status" >> "$log_file"

    # Update cache (for fast lookups)
    forloop_memory_cache_update "$mode" "$pattern" "$result_count" "$status" "$location"

    # Emit boson (if boson_field.inc is loaded)
    if declare -F boson_emit >/dev/null 2>&1; then
        case "$mode" in
            findloop)
                # Findloop → Photon (information discovery)
                boson_emit "photon" "dextrogyre" "+" "findloop" "pattern:$pattern|results:$result_count" 2>/dev/null || true
                ;;
            askloop)
                # Askloop → W/Z bosons (conditional logic)
                if [[ "$status" == "SUCCESS" ]]; then
                    boson_emit "W_boson" "levogyre" "+" "askloop" "condition:$pattern|results:$result_count" 2>/dev/null || true
                else
                    boson_emit "Z_boson" "dextrogyre" "-" "askloop" "condition:$pattern|status:$status" 2>/dev/null || true
                fi
                ;;
            tagloop)
                # Tagloop → Higgs (memory mass)
                local mass_value=$(echo "scale=2; $result_count / 10" | bc -l 2>/dev/null || echo "1.0")
                boson_emit "higgs" "levogyre" "+" "tagloop" "token:$pattern|mass:$mass_value" 2>/dev/null || true
                ;;
        esac
    fi

    return 0
}

# Update cache entry
forloop_memory_cache_update() {
    local mode="$1"
    local pattern="$2"
    local result_count="$3"
    local status="$4"
    local location="$5"

    local cache_file="$FORLOOP_MEMORY_DIR/$mode/${mode}_results.cache"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')

    # Cache format: pattern | result_count | status | location | timestamp
    local cache_entry="$pattern | $result_count | $status | $location | $timestamp"

    # Check if pattern already cached
    if grep -q "^${pattern} |" "$cache_file" 2>/dev/null; then
        # Update existing entry
        sed -i "/^${pattern} |/c\\$cache_entry" "$cache_file"
    else
        # Add new entry
        echo "$cache_entry" >> "$cache_file"
    fi
}

# ==============================================================================
# IV. MEMORY RETRIEVAL (Read Operations)
# ==============================================================================

forloop_memory_suggest() {
    local mode="$1"          # Current mode
    local context="$2"       # Current pattern/context
    local target_mode="${3:-}" # Mode to suggest for (optional)
    local limit="${4:-5}"    # Max suggestions

    # Initialize if needed
    if [[ ! -d "$FORLOOP_MEMORY_DIR/$mode" ]]; then
        forloop_memory_init "$mode"
    fi

    # If target_mode specified, look for cross-mode suggestions
    if [[ -n "$target_mode" ]]; then
        local cross_map="$FORLOOP_MEMORY_DIR/$mode/${mode}_to_${target_mode}.map"
        if [[ -f "$cross_map" ]]; then
            grep -i "$context" "$cross_map" 2>/dev/null | cut -d'|' -f2 | head -"$limit"
        fi
    else
        # Query memory for similar patterns
        forloop_memory_query_similar "$mode" "$context" "$limit"
    fi
}

# Query for similar patterns (fuzzy matching)
forloop_memory_query_similar() {
    local mode="$1"
    local pattern="$2"
    local limit="${3:-5}"

    local log_file="$FORLOOP_MEMORY_DIR/$mode/${mode}_used.log"

    if [[ ! -f "$log_file" ]]; then
        return 0
    fi

    # Extract pattern essence (remove specific values, keep structure)
    local pattern_essence
    pattern_essence=$(echo "$pattern" | sed 's/[0-9]\+/*/g; s/"[^"]*"/"*"/g')

    # Find similar patterns
    grep -i "$pattern_essence" "$log_file" 2>/dev/null | \
        sort -r | \
        head -"$limit" | \
        cut -d'|' -f2 | \
        sort -u
}

# Get cached results for pattern
forloop_memory_cache_get() {
    local mode="$1"
    local pattern="$2"

    local cache_file="$FORLOOP_MEMORY_DIR/$mode/${mode}_results.cache"

    if [[ ! -f "$cache_file" ]]; then
        return 1
    fi

    # Look for exact match
    grep "^${pattern} |" "$cache_file" 2>/dev/null
}

# ==============================================================================
# V. CROSS-MODE MAPPING
# ==============================================================================

forloop_memory_map_create() {
    local source_mode="$1"      # tagloop, askloop, or findloop
    local target_mode="$2"      # Mode to map to
    local source_pattern="$3"   # Original pattern
    local target_pattern="$4"   # Suggested target pattern

    # Validate modes
    if [[ ! " ${FORLOOP_MODES[@]} " =~ " ${source_mode} " ]]; then
        echo "ERROR: Invalid source mode '$source_mode'" >&2
        return 1
    fi

    if [[ ! " ${FORLOOP_MODES[@]} " =~ " ${target_mode} " ]]; then
        echo "ERROR: Invalid target mode '$target_mode'" >&2
        return 1
    fi

    # Initialize if needed
    if [[ ! -d "$FORLOOP_MEMORY_DIR/$source_mode" ]]; then
        forloop_memory_init "$source_mode"
    fi

    local map_file="$FORLOOP_MEMORY_DIR/$source_mode/${source_mode}_to_${target_mode}.map"

    # Store mapping (deduplicate)
    local entry="$source_pattern|$target_pattern"
    if ! grep -Fq "$entry" "$map_file" 2>/dev/null; then
        echo "$entry" >> "$map_file"

        # Emit gluon for cross-mode learning
        if declare -F gluon_exchange >/dev/null 2>&1; then
            local strand_id=1  # Default to gluon_1
            gluon_exchange "$source_mode" "$target_mode" "mapping:$source_pattern→$target_pattern" "$strand_id" 2>/dev/null || true
        fi
    fi
}

# Get mappings from source to target mode
forloop_memory_map_get() {
    local source_mode="$1"
    local target_mode="$2"
    local pattern="${3:-}"

    local map_file="$FORLOOP_MEMORY_DIR/$source_mode/${source_mode}_to_${target_mode}.map"

    if [[ ! -f "$map_file" ]]; then
        return 0
    fi

    if [[ -n "$pattern" ]]; then
        # Get specific mapping
        grep "^${pattern}|" "$map_file" 2>/dev/null | cut -d'|' -f2
    else
        # Get all mappings
        cat "$map_file"
    fi
}

# ==============================================================================
# VI. LEARNING ANALYSIS UTILITIES
# ==============================================================================

# Find common prefix in list of results
forloop_learning_find_common_prefix() {
    local files=("$@")

    if [[ ${#files[@]} -eq 0 ]]; then
        return 0
    fi

    local prefix="${files[0]}"

    for file in "${files[@]}"; do
        # Find common prefix between current prefix and this file
        local len=0
        while [[ $len -lt ${#prefix} && $len -lt ${#file} && "${prefix:$len:1}" == "${file:$len:1}" ]]; do
            ((len++))
        done
        prefix="${prefix:0:$len}"
    done

    # Only return if prefix is meaningful (more than just directory)
    if [[ ${#prefix} -gt 3 ]]; then
        echo "$prefix"
    fi
}

# Find common suffix in list of results
forloop_learning_find_common_suffix() {
    local files=("$@")

    if [[ ${#files[@]} -eq 0 ]]; then
        return 0
    fi

    local suffix="${files[0]}"

    for file in "${files[@]}"; do
        # Find common suffix (starting from end)
        local suffix_len=0
        local file_len=${#file}
        local suffix_full_len=${#suffix}

        while [[ $suffix_len -lt $suffix_full_len && $suffix_len -lt $file_len ]]; do
            local suffix_char="${suffix:$((suffix_full_len - suffix_len - 1)):1}"
            local file_char="${file:$((file_len - suffix_len - 1)):1}"

            if [[ "$suffix_char" != "$file_char" ]]; then
                break
            fi
            ((suffix_len++))
        done

        suffix="${suffix:$((suffix_full_len - suffix_len))}"
    done

    # Only return if suffix is meaningful
    if [[ ${#suffix} -gt 3 ]]; then
        echo "$suffix"
    fi
}

# Detect numeric sequences in filenames
forloop_learning_detect_sequences() {
    local files=("$@")
    local has_sequence=false

    # Check if files have numeric patterns
    for file in "${files[@]}"; do
        if [[ "$file" =~ [0-9]+ ]]; then
            has_sequence=true
            break
        fi
    done

    if [[ "$has_sequence" == "true" ]]; then
        echo "SEQUENCE_DETECTED"
    else
        echo "NO_SEQUENCE"
    fi
}

# ==============================================================================
# VII. MEMORY STATISTICS & INTROSPECTION
# ==============================================================================

forloop_memory_stats() {
    local mode="${1:-all}"

    echo "=== Forloop Memory Statistics ==="
    echo

    if [[ "$mode" == "all" ]]; then
        for m in "${FORLOOP_MODES[@]}"; do
            forloop_memory_stats_mode "$m"
            echo
        done
    else
        forloop_memory_stats_mode "$mode"
    fi
}

forloop_memory_stats_mode() {
    local mode="$1"
    local mode_dir="$FORLOOP_MEMORY_DIR/$mode"

    if [[ ! -d "$mode_dir" ]]; then
        echo "$mode: Not initialized"
        return
    fi

    echo "Mode: $mode"

    # Count entries
    local usage_count=0
    if [[ -f "$mode_dir/${mode}_used.log" ]]; then
        usage_count=$(wc -l < "$mode_dir/${mode}_used.log")
    fi
    echo "  Total uses: $usage_count"

    # Count cached patterns
    local cache_count=0
    if [[ -f "$mode_dir/${mode}_results.cache" ]]; then
        cache_count=$(wc -l < "$mode_dir/${mode}_results.cache")
    fi
    echo "  Cached patterns: $cache_count"

    # Count cross-mode mappings
    for target_mode in "${FORLOOP_MODES[@]}"; do
        if [[ "$target_mode" != "$mode" ]]; then
            local map_file="$mode_dir/${mode}_to_${target_mode}.map"
            if [[ -f "$map_file" ]]; then
                local map_count
                map_count=$(wc -l < "$map_file" 2>/dev/null || echo "0")
                echo "  Mappings to $target_mode: $map_count"
            fi
        fi
    done

    # Recent activity
    if [[ -f "$mode_dir/${mode}_used.log" && $usage_count -gt 0 ]]; then
        echo "  Last used: $(tail -1 "$mode_dir/${mode}_used.log" | cut -d'|' -f1)"
    fi
}

# Clear memory for a mode
forloop_memory_clear() {
    local mode="${1:-all}"

    if [[ "$mode" == "all" ]]; then
        echo "Clearing all memory..."
        rm -rf "$FORLOOP_MEMORY_DIR"
        forloop_memory_init_all
        echo "✅ All memory cleared"
    else
        if [[ ! " ${FORLOOP_MODES[@]} " =~ " ${mode} " ]]; then
            echo "ERROR: Invalid mode '$mode'" >&2
            return 1
        fi

        echo "Clearing $mode memory..."
        rm -rf "$FORLOOP_MEMORY_DIR/$mode"
        forloop_memory_init "$mode"
        echo "✅ $mode memory cleared"
    fi
}

# ==============================================================================
# VIII. AUTO-INITIALIZATION
# ==============================================================================

# Initialize memory system when sourced (create directories only, don't log)
if [[ ! -d "$FORLOOP_MEMORY_DIR" ]]; then
    mkdir -p "$FORLOOP_MEMORY_DIR"
    for mode in "${FORLOOP_MODES[@]}"; do
        mkdir -p "$FORLOOP_MEMORY_DIR/$mode"
    done
fi

# Export functions for external use
export -f forloop_memory_init
export -f forloop_memory_init_all
export -f forloop_memory_store
export -f forloop_memory_cache_update
export -f forloop_memory_suggest
export -f forloop_memory_query_similar
export -f forloop_memory_cache_get
export -f forloop_memory_map_create
export -f forloop_memory_map_get
export -f forloop_learning_find_common_prefix
export -f forloop_learning_find_common_suffix
export -f forloop_learning_detect_sequences
export -f forloop_memory_stats
export -f forloop_memory_clear

# ==============================================================================
# END OF FORLOOP MEMORY SYSTEM
# ==============================================================================

# If executed directly, show stats
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    echo "CORE/forloop_memory.inc - Tri-Mode Loop Memory System"
    echo
    forloop_memory_stats
    echo
    echo "=== Memory Directory Structure ==="
    if [[ -d "$FORLOOP_MEMORY_DIR" ]]; then
        tree -L 2 "$FORLOOP_MEMORY_DIR" 2>/dev/null || ls -lR "$FORLOOP_MEMORY_DIR"
    else
        echo "(Not yet initialized - will auto-create on first use)"
    fi
fi
