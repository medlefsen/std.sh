#!/usr/bin/env bash
# test_qdl.sh - QDL Engine Test Suite
# Purpose: Comprehensive testing of Quantum Detection Language
# Created: 2025-11-14
# Status: Implementation complete

set -uo pipefail  # Note: removed -e to allow tests to fail without stopping

#############################################################################
# TEST FRAMEWORK
#############################################################################

readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly QDL_ENGINE="${SCRIPT_DIR}/qdl_engine.3src"

# Test counters
declare -i TESTS_RUN=0
declare -i TESTS_PASSED=0
declare -i TESTS_FAILED=0

# Colors for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly NC='\033[0m' # No Color

# Source QDL engine
if [[ ! -f "$QDL_ENGINE" ]]; then
    echo "ERROR: QDL engine not found: $QDL_ENGINE"
    exit 1
fi

source "$QDL_ENGINE"

#############################################################################
# TEST HELPER FUNCTIONS
#############################################################################

test_header() {
    local test_name="$1"
    echo ""
    echo "========================================="
    echo "TEST: $test_name"
    echo "========================================="
}

test_result() {
    local test_name="$1"
    local expected="$2"
    local actual="$3"

    TESTS_RUN=$((TESTS_RUN + 1))

    if [[ "$actual" == *"$expected"* ]]; then
        echo -e "${GREEN}✓ PASS${NC}: $test_name"
        echo "  Expected: $expected"
        echo "  Got: $actual"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "${RED}✗ FAIL${NC}: $test_name"
        echo "  Expected: $expected"
        echo "  Got: $actual"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

#############################################################################
# TEST CASE 1: True Recursion Detection
#############################################################################

test_true_recursion() {
    test_header "Test Case 1: True Recursion Detection"

    # Test path: sandbox nested inside sandbox
    local path="sandbox/session-default/repo-001/sandbox/session-default/file.txt"

    echo "Testing path: $path"
    echo "Workflow: sbmerge"
    echo ""

    # Capture output (allow non-zero exit codes)
    local output
    output=$(WORKFLOW="sbmerge" QDL_DEBUG=0 qdl_main "$path" 2>&1 || true)

    echo "Output:"
    echo "$output"
    echo ""

    # Verify detection
    test_result \
        "True recursion detection" \
        "QUANTUM LEAP DETECTED: depth=2" \
        "$output"
}

#############################################################################
# TEST CASE 2: False Positive (Session Name)
#############################################################################

test_false_positive() {
    test_header "Test Case 2: False Positive (Session Name Contains 'sandbox')"

    # Test path: session name contains "sandbox" creating apparent depth=2
    # but the session name itself contains "sandbox", not true recursion
    local path="/home/sandbox/session-sandbox/sandbox/file.txt"

    echo "Testing path: $path"
    echo "Workflow: sbmerge"
    echo "Note: Path has depth=2 but session name is 'session-sandbox'"
    echo ""

    # Capture output
    local output
    output=$(WORKFLOW="sbmerge" QDL_DEBUG=0 qdl_main "$path" 2>&1 || true)

    echo "Output:"
    echo "$output"
    echo ""

    # Verify warning
    test_result \
        "False positive warning" \
        "WARNING: Possible false positive: session name contains 'sandbox'" \
        "$output"
}

#############################################################################
# TEST CASE 3: Bristlecone Permutation
#############################################################################

test_bristlecone_permutation() {
    test_header "Test Case 3: Bristlecone Path Permutation"

    # Test path: bristlecone forest file
    local path="/home/cam/4liod/bristlecone/cam/beat_frequency_monitor.3src"

    echo "Testing path: $path"
    echo "Workflow: bristlecone"
    echo ""

    # Capture output
    local output
    output=$(WORKFLOW="bristlecone" QDL_DEBUG=0 qdl_main "$path" 2>&1 || true)

    echo "Output:"
    echo "$output"
    echo ""

    # Verify permutation
    test_result \
        "Bristlecone permutation" \
        "PATH PERMUTATION:" \
        "$output"
}

#############################################################################
# TEST CASE 4: Symlation Workflow
#############################################################################

test_symlation_workflow() {
    test_header "Test Case 4: Symlation Workflow (Higher NxMOT Artifacts)"

    # Test path: symlation-generated .7symlate file
    local path="/home/cam/4liod/DOCS/strand_beat_frequencies.7symlate"

    echo "Testing path: $path"
    echo "Workflow: symlation"
    echo ""

    # Note: This test checks detection, not actual symlink creation
    # (we don't want to actually create symlinks in test suite)

    # Capture output
    local output
    output=$(WORKFLOW="symlation" QDL_DEBUG=0 qdl_main "$path" 2>&1 || true)

    echo "Output:"
    echo "$output"
    echo ""

    # Verify symlink creation intent
    test_result \
        "Symlation workflow" \
        "CREATED SYMLINK:" \
        "$output"
}

#############################################################################
# TEST CASE 5: 3src Context Detection
#############################################################################

test_3src_context() {
    test_header "Test Case 5: 3src SSH Context Detection"

    # Create test symlink temporarily (if it doesn't exist)
    local test_path="/tmp/test_qdl_3src_symlink.3src"
    local test_target="/home/cam/4liod/CORE/owns.3src"

    # Clean up any existing test symlink
    [[ -L "$test_path" ]] && rm -f "$test_path"

    # Create test symlink (only if target exists)
    if [[ -f "$test_target" ]]; then
        ln -s "$test_target" "$test_path"
        echo "Created test symlink: $test_path → $test_target"
    else
        echo -e "${YELLOW}WARNING${NC}: Target not found, skipping symlink creation test"
        test_path="/home/cam/4liod/CORE/owns.3src"  # Use direct path instead
    fi

    echo "Testing path: $test_path"
    echo "Context: 3src (simulated)"
    echo ""

    # Simulate 3src user context
    QDL_CONTEXT[user]="3src"
    qdl_init_context

    # Capture output
    local output
    output=$(WORKFLOW="sbmerge" QDL_DEBUG=0 qdl_main "$test_path" 2>&1 || true)

    echo "Output:"
    echo "$output"
    echo ""

    # Clean up test symlink
    [[ -L "/tmp/test_qdl_3src_symlink.3src" ]] && rm -f "/tmp/test_qdl_3src_symlink.3src"

    # Reset context
    QDL_CONTEXT[user]=$(whoami)
    qdl_init_context

    # Verify context warning
    if [[ -f "$test_target" ]]; then
        test_result \
            "3src context detection" \
            "WARNING: 3src SSH context: symlink bridges quantum states" \
            "$output"
    else
        echo -e "${YELLOW}⚠ SKIP${NC}: Test skipped (target not available)"
        TESTS_RUN=$((TESTS_RUN + 1))
    fi
}

#############################################################################
# TEST CASE 6: Depth Detection with Relative Paths
#############################################################################

test_relative_path_detection() {
    test_header "Test Case 6: Relative Path Detection (Edge Case)"

    # Test relative path (no leading slash)
    local path="sandbox/data/sandbox/content/file.txt"

    echo "Testing path: $path (relative)"
    echo "Workflow: sbmerge"
    echo ""

    # Capture output
    local output
    output=$(WORKFLOW="sbmerge" QDL_DEBUG=0 qdl_main "$path" 2>&1 || true)

    echo "Output:"
    echo "$output"
    echo ""

    # Verify detection (should handle relative paths correctly)
    test_result \
        "Relative path quantum leap detection" \
        "QUANTUM LEAP DETECTED: depth=2" \
        "$output"
}

#############################################################################
# TEST CASE 7: No False Detection (Normal Path)
#############################################################################

test_normal_path() {
    test_header "Test Case 7: Normal Path (No Detection)"

    # Test normal path (only one sandbox)
    local path="/home/cam/4liod/sandbox/session-default/file.txt"

    echo "Testing path: $path"
    echo "Workflow: sbmerge"
    echo "Expected: No quantum leap detection (depth=1)"
    echo ""

    # Capture output
    local output
    output=$(WORKFLOW="sbmerge" QDL_DEBUG=0 qdl_main "$path" 2>&1 || true)

    echo "Output:"
    echo "$output"
    echo ""

    # Verify NO quantum leap detection
    if [[ "$output" == *"QUANTUM LEAP DETECTED"* ]]; then
        echo -e "${RED}✗ FAIL${NC}: Normal path incorrectly detected as quantum leap"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    else
        echo -e "${GREEN}✓ PASS${NC}: Normal path correctly ignored"
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    fi
}

#############################################################################
# RUN ALL TESTS
#############################################################################

run_all_tests() {
    echo "========================================="
    echo "QDL ENGINE TEST SUITE"
    echo "========================================="
    echo "Engine: $QDL_ENGINE"
    echo "Date: $(date '+%Y-%m-%d %H:%M:%S')"
    echo ""

    # Run all test cases
    test_true_recursion
    test_false_positive
    test_bristlecone_permutation
    test_symlation_workflow
    test_3src_context
    test_relative_path_detection
    test_normal_path

    # Summary
    echo ""
    echo "========================================="
    echo "TEST SUMMARY"
    echo "========================================="
    echo "Tests run:    $TESTS_RUN"
    echo -e "Tests passed: ${GREEN}$TESTS_PASSED${NC}"
    echo -e "Tests failed: ${RED}$TESTS_FAILED${NC}"
    echo ""

    if [[ $TESTS_FAILED -eq 0 ]]; then
        echo -e "${GREEN}✓ ALL TESTS PASSED${NC}"
        return 0
    else
        echo -e "${RED}✗ SOME TESTS FAILED${NC}"
        return 1
    fi
}

#############################################################################
# MAIN
#############################################################################

main() {
    # Parse arguments
    case "${1:-all}" in
        1|true_recursion)
            test_true_recursion
            ;;
        2|false_positive)
            test_false_positive
            ;;
        3|bristlecone)
            test_bristlecone_permutation
            ;;
        4|symlation)
            test_symlation_workflow
            ;;
        5|3src_context)
            test_3src_context
            ;;
        6|relative_path)
            test_relative_path_detection
            ;;
        7|normal_path)
            test_normal_path
            ;;
        all|*)
            run_all_tests
            ;;
    esac
}

# Run main
main "$@"
