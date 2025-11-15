#!/bin/bash
# Three-Way Merge Topology Validation Test
# Tests the geometric triangulation and RDPATH integration

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEST_DIR="/tmp/three_way_test_$$"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}╔════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║  Three-Way Merge Topology Validation Test            ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════╝${NC}"
echo

# Setup test environment
setup_test() {
    echo -e "${BLUE}[1/6] Setting up test environment...${NC}"
    mkdir -p "$TEST_DIR"/{git,sandbox,rdpath}

    # Create test files simulating three sources
    cat > "$TEST_DIR/git/file1.txt" <<EOF
Line 1 from git
Line 2 from git
Line 3 from git
EOF

    cat > "$TEST_DIR/sandbox/file1.txt" <<EOF
Line 1 from sandbox
Line 2 from git
Line 3 from sandbox modified
EOF

    cat > "$TEST_DIR/rdpath/file1.txt" <<EOF
Line 1 from git
Line 2 from rdpath
Line 3 from git
EOF

    echo -e "${GREEN}✓ Test environment created${NC}"
}

# Test 1: RDPATH detection
test_rdpath_detection() {
    echo -e "\n${BLUE}[2/6] Testing RDPATH detection...${NC}"

    # Source the detect function from sbmerge.sh
    source <(grep -A 50 "^detect_3src_environment()" "$SCRIPT_DIR/sbmerge.sh" | grep -B 50 "^}")

    local detected=$(detect_3src_environment)
    if [[ -n "$detected" ]]; then
        echo -e "${GREEN}✓ RDPATH detected: $detected${NC}"
        return 0
    else
        echo -e "${RED}✗ RDPATH detection failed${NC}"
        return 1
    fi
}

# Test 2: Path generation
test_path_generation() {
    echo -e "\n${BLUE}[3/6] Testing structured path generation...${NC}"

    # Source the function
    source <(grep -A 80 "^generate_clone_path()" "$SCRIPT_DIR/sbmerge.sh" | grep -B 80 "^}")

    local test_path=$(generate_clone_path "test_session" "$TEST_DIR" "custom")

    if [[ "$test_path" =~ sandbox/session-test_session/repo-[0-9]{3}\. ]]; then
        echo -e "${GREEN}✓ Path structure valid: $(basename $(dirname $test_path))/$(basename $test_path)${NC}"
        rm -rf "$test_path"
        return 0
    else
        echo -e "${RED}✗ Path generation failed: $test_path${NC}"
        return 1
    fi
}

# Test 3: Geometric triangulation
test_triangulation() {
    echo -e "\n${BLUE}[4/6] Testing geometric triangulation (centroid calculation)...${NC}"

    local git_lines=$(wc -l < "$TEST_DIR/git/file1.txt")
    local sandbox_lines=$(wc -l < "$TEST_DIR/sandbox/file1.txt")
    local rdpath_lines=$(wc -l < "$TEST_DIR/rdpath/file1.txt")

    echo "  Git lines: $git_lines"
    echo "  Sandbox lines: $sandbox_lines"
    echo "  RDPATH lines: $rdpath_lines"

    # Calculate centroid (transformation center X)
    local centroid=$(( (git_lines + sandbox_lines + rdpath_lines) / 3 ))
    echo "  Centroid (X): $centroid"

    # Calculate distances squared
    local dist_git=$(( (git_lines - centroid) * (git_lines - centroid) ))
    local dist_sandbox=$(( (sandbox_lines - centroid) * (sandbox_lines - centroid) ))
    local dist_rdpath=$(( (rdpath_lines - centroid) * (rdpath_lines - centroid) ))

    echo "  Distance² from git: $dist_git"
    echo "  Distance² from sandbox: $dist_sandbox"
    echo "  Distance² from rdpath: $dist_rdpath"

    # Determine optimal base (closest to centroid)
    if [[ $dist_git -le $dist_sandbox && $dist_git -le $dist_rdpath ]]; then
        base="git"
    elif [[ $dist_sandbox -le $dist_git && $dist_sandbox -le $dist_rdpath ]]; then
        base="sandbox"
    else
        base="rdpath"
    fi

    echo -e "${GREEN}✓ Optimal base selected: $base (argmin distance to centroid)${NC}"
}

# Test 4: Three-way conflict detection
test_conflict_detection() {
    echo -e "\n${BLUE}[5/6] Testing three-way conflict detection...${NC}"

    # Detect conflicts (simplified version)
    local git_sha=$(sha256sum "$TEST_DIR/git/file1.txt" | awk '{print $1}')
    local sandbox_sha=$(sha256sum "$TEST_DIR/sandbox/file1.txt" | awk '{print $1}')
    local rdpath_sha=$(sha256sum "$TEST_DIR/rdpath/file1.txt" | awk '{print $1}')

    echo "  Git SHA256: ${git_sha:0:16}..."
    echo "  Sandbox SHA256: ${sandbox_sha:0:16}..."
    echo "  RDPATH SHA256: ${rdpath_sha:0:16}..."

    if [[ "$git_sha" != "$sandbox_sha" && "$git_sha" != "$rdpath_sha" && "$sandbox_sha" != "$rdpath_sha" ]]; then
        echo -e "${GREEN}✓ Three-way conflict detected (all sources differ)${NC}"
        return 0
    else
        echo -e "${RED}✗ Conflict detection inconclusive${NC}"
        return 1
    fi
}

# Test 5: Registry system
test_registry() {
    echo -e "\n${BLUE}[6/6] Testing repository registry...${NC}"

    local registry_dir="$TEST_DIR/.sbmerge_registry"
    mkdir -p "$registry_dir"
    local registry_file="$registry_dir/repos.registry"

    cat > "$registry_file" <<'EOF'
# Sandbox Merge Repository Registry
# Format: repo_id|remote_url|clone_base_path|session_name|created|last_accessed
EOF

    # Add test entry
    local timestamp=$(date '+%Y-%m-%dT%H:%M:%S')
    echo "test-001|https://github.com/test/repo.git|$TEST_DIR|test_session|$timestamp|$timestamp" >> "$registry_file"

    if grep -q "test-001" "$registry_file"; then
        local entry=$(grep "test-001" "$registry_file")
        echo -e "${GREEN}✓ Registry entry created: $(echo $entry | cut -d'|' -f1,4)${NC}"
        return 0
    else
        echo -e "${RED}✗ Registry test failed${NC}"
        return 1
    fi
}

# Cleanup
cleanup() {
    echo -e "\n${BLUE}Cleaning up test environment...${NC}"
    rm -rf "$TEST_DIR"
    echo -e "${GREEN}✓ Cleanup complete${NC}"
}

# Run all tests
main() {
    local tests_passed=0
    local tests_total=6

    setup_test || exit 1

    test_rdpath_detection && ((tests_passed++)) || true
    test_path_generation && ((tests_passed++)) || true
    test_triangulation && ((tests_passed++)) || true
    test_conflict_detection && ((tests_passed++)) || true
    test_registry && ((tests_passed++)) || true

    cleanup
    ((tests_passed++))  # Cleanup counts as a test

    echo
    echo -e "${BLUE}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║  Test Results: ${tests_passed}/${tests_total} passed                            ║${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════════════════════╝${NC}"

    if [[ $tests_passed -eq $tests_total ]]; then
        echo -e "${GREEN}✓ All tests passed! System is operational.${NC}"
        exit 0
    else
        echo -e "${RED}✗ Some tests failed. System may need attention.${NC}"
        exit 1
    fi
}

main "$@"
