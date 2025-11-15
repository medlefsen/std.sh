#!/bin/bash
# Quick test to diagnose symlation.3src issue

set -euo pipefail

echo "=== Testing symlation.3src execution flow ==="

# Test 1: Check if script can be sourced
echo "Test 1: Can we source the script?"
if source ./symlation.3src 2>&1 | head -5; then
    echo "✓ Sourced successfully"
else
    echo "✗ Source failed: $?"
fi

# Test 2: Check if log_info works
echo -e "\nTest 2: Testing log_info function"
SIMULATION_LOG="/tmp/test_sim.log"
BLUE='\033[0;34m'
NC='\033[0m'

log_info() {
    echo -e "${BLUE}[INFO]${NC} $*" | tee -a "$SIMULATION_LOG"
}

log_info "Test message"
echo "✓ log_info works"

# Test 3: Try calling main directly with debug
echo -e "\nTest 3: What does main() do?"
bash -x ./symlation.3src --foundation-init 2>&1 | head -50

echo -e "\n=== End of diagnostics ==="
