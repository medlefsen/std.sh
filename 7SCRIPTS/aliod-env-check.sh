#!/bin/bash
# aliod-env-check.sh - ALIOD.tsx Experiment Environment Validator
# Comprehensive hardware and software validation for Experiment 1: Parametric Sweep
# Inspired by ktls-check.sh - Taking it to a greater future

# ========================================
# Color Codes for Visual Clarity
# ========================================
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
NC='\033[0m' # No Color

# ========================================
# Global Variables (Compatibility Tracking)
# ========================================
GPU_DETECTED=0
GPU_VRAM_MB=0
WEBGL2_SUPPORTED=0
NODEJS_VERSION=""
NODEJS_COMPATIBLE=0
NPM_VERSION=""
CHROME_VERSION=""
CHROME_COMPATIBLE=0
FIREFOX_VERSION=""
PYTHON_VERSION=""
PYTHON_COMPATIBLE=0
SQLITE_VERSION=""
DISK_SPACE_GB=0
RAM_TOTAL_MB=0
CPU_CORES=0

COMPATIBILITY_SCORE=0
MAX_SCORE=20  # 10 categories × 2 points each (allows half-scores)

# ========================================
# Banner
# ========================================
display_banner() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║                                                            ║${NC}"
    echo -e "${CYAN}║     ${MAGENTA}ALIOD.tsx Experiment Environment Validator${CYAN}         ║${NC}"
    echo -e "${CYAN}║                                                            ║${NC}"
    echo -e "${CYAN}║     Comprehensive Hardware & Software Check                ║${NC}"
    echo -e "${CYAN}║     For Experiment 1: Parametric Sweep Protocol            ║${NC}"
    echo -e "${CYAN}║                                                            ║${NC}"
    echo -e "${CYAN}║     Inspired by ktls-check.sh - Greater Future Edition     ║${NC}"
    echo -e "${CYAN}║                                                            ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${BLUE}Date:${NC} $(date '+%Y-%m-%d %H:%M:%S')"
    echo -e "${BLUE}System:${NC} $(uname -s) $(uname -r) $(uname -m)"
    echo -e "${BLUE}Hostname:${NC} $(hostname)"
    echo ""
}

# ========================================
# [1/10] GPU & Graphics Validation
# ========================================
check_gpu() {
    echo -e "\n${BLUE}[1/10] GPU & Graphics Capabilities${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    # Check for NVIDIA GPU
    if command -v nvidia-smi >/dev/null 2>&1; then
        echo -e "${GREEN}✓ NVIDIA GPU detected${NC}"
        GPU_DETECTED=1

        # Get GPU details
        GPU_NAME=$(nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null | head -n1)
        GPU_DRIVER=$(nvidia-smi --query-gpu=driver_version --format=csv,noheader 2>/dev/null | head -n1)
        GPU_VRAM_MB=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits 2>/dev/null | head -n1)
        GPU_COMPUTE=$(nvidia-smi --query-gpu=compute_cap --format=csv,noheader 2>/dev/null | head -n1)

        echo -e "   ${CYAN}GPU Model:${NC} $GPU_NAME"
        echo -e "   ${CYAN}Driver Version:${NC} $GPU_DRIVER"
        echo -e "   ${CYAN}VRAM:${NC} ${GPU_VRAM_MB} MB"
        echo -e "   ${CYAN}Compute Capability:${NC} $GPU_COMPUTE"

        # Validate VRAM (minimum 2GB for ALIOD)
        if [ "$GPU_VRAM_MB" -ge 2048 ]; then
            echo -e "${GREEN}✓ VRAM sufficient for ALIOD experiments (≥2GB)${NC}"
        else
            echo -e "${YELLOW}⚠️  VRAM limited (${GPU_VRAM_MB}MB < 2GB minimum)${NC}"
        fi

        # Check CUDA
        if command -v nvcc >/dev/null 2>&1; then
            CUDA_VERSION=$(nvcc --version | grep "release" | sed -n 's/.*release \([0-9.]*\).*/\1/p')
            echo -e "${GREEN}✓ CUDA Toolkit installed: v${CUDA_VERSION}${NC}"
        else
            echo -e "${YELLOW}⚠️  CUDA Toolkit not found (optional for rendering)${NC}"
        fi

    # Check for AMD GPU
    elif command -v rocm-smi >/dev/null 2>&1; then
        echo -e "${GREEN}✓ AMD GPU detected (ROCm)${NC}"
        GPU_DETECTED=1

        GPU_NAME=$(rocm-smi --showproductname 2>/dev/null | grep "GPU" | head -n1)
        GPU_VRAM_MB=$(rocm-smi --showmeminfo vram 2>/dev/null | grep "Total" | awk '{print $3}')

        echo -e "   ${CYAN}GPU:${NC} $GPU_NAME"
        echo -e "   ${CYAN}VRAM:${NC} ${GPU_VRAM_MB} MB"

    # Check for Intel integrated GPU
    elif lspci 2>/dev/null | grep -i "vga\|3d\|display" | grep -iq "intel"; then
        echo -e "${YELLOW}⚠️  Intel integrated GPU detected${NC}"
        GPU_DETECTED=1
        GPU_NAME=$(lspci | grep -i "vga\|3d" | grep -i intel | head -n1)
        echo -e "   ${CYAN}GPU:${NC} $GPU_NAME"
        echo -e "${YELLOW}   Note: Performance may be limited compared to dedicated GPU${NC}"

    else
        echo -e "${RED}✗ No GPU detected${NC}"
        echo -e "${RED}   ALIOD visualization requires GPU for optimal performance${NC}"
        GPU_DETECTED=0
    fi

    # Check OpenGL
    echo -e "\n${CYAN}OpenGL Support:${NC}"
    if command -v glxinfo >/dev/null 2>&1; then
        GL_VERSION=$(glxinfo 2>/dev/null | grep "OpenGL version" | cut -d: -f2 | xargs)
        GL_RENDERER=$(glxinfo 2>/dev/null | grep "OpenGL renderer" | cut -d: -f2 | xargs)

        if [ -n "$GL_VERSION" ]; then
            echo -e "${GREEN}✓ OpenGL detected${NC}"
            echo -e "   ${CYAN}Version:${NC} $GL_VERSION"
            echo -e "   ${CYAN}Renderer:${NC} $GL_RENDERER"
        else
            echo -e "${YELLOW}⚠️  OpenGL not properly configured${NC}"
        fi
    else
        echo -e "${YELLOW}⚠️  glxinfo not installed (package: mesa-utils)${NC}"
        echo -e "   ${YELLOW}Install: sudo apt install mesa-utils${NC}"
    fi

    # Scoring
    if [ "$GPU_DETECTED" -eq 1 ] && [ "$GPU_VRAM_MB" -ge 2048 ]; then
        echo -e "\n${GREEN}✓ GPU validation: EXCELLENT (Dedicated GPU with sufficient VRAM)${NC}"
        COMPATIBILITY_SCORE=$((COMPATIBILITY_SCORE + 2))
    elif [ "$GPU_DETECTED" -eq 1 ]; then
        echo -e "\n${YELLOW}⚠️  GPU validation: ADEQUATE (GPU detected but limited)${NC}"
        COMPATIBILITY_SCORE=$((COMPATIBILITY_SCORE + 1))
    else
        echo -e "\n${RED}✗ GPU validation: INSUFFICIENT${NC}"
    fi
}

# ========================================
# [2/10] WebGL 2.0 Support (Critical for Three.js)
# ========================================
check_webgl() {
    echo -e "\n${BLUE}[2/10] WebGL 2.0 Compatibility${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    # Create temporary WebGL test HTML
    WEBGL_TEST_HTML=$(mktemp --suffix=.html)
    cat > "$WEBGL_TEST_HTML" << 'EOF'
<!DOCTYPE html>
<html>
<head><meta charset="utf-8"></head>
<body>
<canvas id="c" width="1" height="1"></canvas>
<script>
try {
    const canvas = document.getElementById('c');
    const gl = canvas.getContext('webgl2');
    if (gl) {
        const info = {
            version: gl.getParameter(gl.VERSION),
            vendor: gl.getParameter(gl.VENDOR),
            renderer: gl.getParameter(gl.RENDERER),
            shadingLanguageVersion: gl.getParameter(gl.SHADING_LANGUAGE_VERSION),
            maxTextureSize: gl.getParameter(gl.MAX_TEXTURE_SIZE),
            maxCombinedTextureImageUnits: gl.getParameter(gl.MAX_COMBINED_TEXTURE_IMAGE_UNITS)
        };
        console.log('WEBGL2_SUPPORTED:true');
        console.log('WEBGL2_INFO:' + JSON.stringify(info));
    } else {
        console.log('WEBGL2_SUPPORTED:false');
    }
} catch(e) {
    console.log('WEBGL2_SUPPORTED:error');
    console.log('WEBGL2_ERROR:' + e.message);
}
</script>
</body>
</html>
EOF

    # Test with Chrome (headless)
    if command -v google-chrome >/dev/null 2>&1 || command -v chromium >/dev/null 2>&1; then
        CHROME_BIN=$(command -v google-chrome || command -v chromium)
        echo -e "${CYAN}Testing WebGL 2.0 with Chrome (headless)...${NC}"

        WEBGL_OUTPUT=$("$CHROME_BIN" --headless --disable-gpu --dump-dom "file://$WEBGL_TEST_HTML" 2>&1)

        if echo "$WEBGL_OUTPUT" | grep -q "WEBGL2_SUPPORTED:true"; then
            echo -e "${GREEN}✓ WebGL 2.0 is supported${NC}"
            WEBGL2_SUPPORTED=1

            # Extract WebGL info
            WEBGL_INFO=$(echo "$WEBGL_OUTPUT" | grep "WEBGL2_INFO:" | cut -d: -f2-)
            if [ -n "$WEBGL_INFO" ]; then
                WEBGL_VERSION=$(echo "$WEBGL_INFO" | grep -o '"version":"[^"]*"' | cut -d'"' -f4)
                WEBGL_RENDERER=$(echo "$WEBGL_INFO" | grep -o '"renderer":"[^"]*"' | cut -d'"' -f4)

                echo -e "   ${CYAN}WebGL Version:${NC} $WEBGL_VERSION"
                echo -e "   ${CYAN}Renderer:${NC} $WEBGL_RENDERER"
            fi
        else
            echo -e "${RED}✗ WebGL 2.0 not supported${NC}"
            WEBGL2_SUPPORTED=0

            if echo "$WEBGL_OUTPUT" | grep -q "WEBGL2_ERROR:"; then
                ERROR_MSG=$(echo "$WEBGL_OUTPUT" | grep "WEBGL2_ERROR:" | cut -d: -f2-)
                echo -e "${RED}   Error: $ERROR_MSG${NC}"
            fi
        fi
    else
        echo -e "${RED}✗ Chrome/Chromium not found - cannot test WebGL${NC}"
        WEBGL2_SUPPORTED=0
    fi

    # Cleanup
    rm -f "$WEBGL_TEST_HTML"

    # Scoring
    if [ "$WEBGL2_SUPPORTED" -eq 1 ]; then
        echo -e "\n${GREEN}✓ WebGL 2.0 validation: PASSED${NC}"
        COMPATIBILITY_SCORE=$((COMPATIBILITY_SCORE + 2))
    else
        echo -e "\n${RED}✗ WebGL 2.0 validation: FAILED (CRITICAL - ALIOD requires WebGL 2.0)${NC}"
    fi
}

# ========================================
# [3/10] Node.js & npm Environment
# ========================================
check_nodejs() {
    echo -e "\n${BLUE}[3/10] Node.js & npm Environment${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    # Check Node.js
    if command -v node >/dev/null 2>&1; then
        NODEJS_VERSION=$(node --version | sed 's/v//')
        echo -e "${GREEN}✓ Node.js installed: v${NODEJS_VERSION}${NC}"

        # Validate version (need 18+)
        NODEJS_MAJOR=$(echo "$NODEJS_VERSION" | cut -d. -f1)
        if [ "$NODEJS_MAJOR" -ge 18 ]; then
            echo -e "${GREEN}✓ Node.js version compatible (≥18.0.0)${NC}"
            NODEJS_COMPATIBLE=1
        else
            echo -e "${YELLOW}⚠️  Node.js version too old (${NODEJS_VERSION} < 18.0.0)${NC}"
            echo -e "${YELLOW}   Please upgrade: https://nodejs.org/${NC}"
            NODEJS_COMPATIBLE=0
        fi
    else
        echo -e "${RED}✗ Node.js not found${NC}"
        echo -e "${RED}   Install from: https://nodejs.org/${NC}"
        NODEJS_COMPATIBLE=0
    fi

    # Check npm
    if command -v npm >/dev/null 2>&1; then
        NPM_VERSION=$(npm --version)
        echo -e "${GREEN}✓ npm installed: v${NPM_VERSION}${NC}"
    else
        echo -e "${RED}✗ npm not found (should come with Node.js)${NC}"
    fi

    # Check if project dependencies are installed
    if [ -f "/home/user/4liod/2RL/4LIOD/package.json" ]; then
        echo -e "\n${CYAN}Checking ALIOD dependencies...${NC}"
        cd /home/user/4liod/2RL/4LIOD

        if [ -d "node_modules" ]; then
            echo -e "${GREEN}✓ node_modules directory exists${NC}"

            # Check critical packages
            REQUIRED_PACKAGES=("react" "react-three/fiber" "three" "typescript")
            ALL_INSTALLED=1

            for pkg in "${REQUIRED_PACKAGES[@]}"; do
                PKG_PATH=$(echo "$pkg" | tr '/' '-')
                if [ -d "node_modules/${pkg}" ] || [ -d "node_modules/@${pkg}" ]; then
                    echo -e "${GREEN}   ✓ ${pkg}${NC}"
                else
                    echo -e "${RED}   ✗ ${pkg} not installed${NC}"
                    ALL_INSTALLED=0
                fi
            done

            if [ "$ALL_INSTALLED" -eq 0 ]; then
                echo -e "${YELLOW}⚠️  Some dependencies missing - run: npm install${NC}"
            fi
        else
            echo -e "${YELLOW}⚠️  Dependencies not installed - run: npm install${NC}"
        fi
    else
        echo -e "${YELLOW}⚠️  package.json not found at /home/user/4liod/2RL/4LIOD/${NC}"
    fi

    # Scoring
    if [ "$NODEJS_COMPATIBLE" -eq 1 ]; then
        echo -e "\n${GREEN}✓ Node.js validation: PASSED${NC}"
        COMPATIBILITY_SCORE=$((COMPATIBILITY_SCORE + 2))
    else
        echo -e "\n${RED}✗ Node.js validation: FAILED${NC}"
    fi
}

# ========================================
# [4/10] Browser Environment (Chrome/Firefox)
# ========================================
check_browsers() {
    echo -e "\n${BLUE}[4/10] Browser Environment${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    # Check Chrome
    if command -v google-chrome >/dev/null 2>&1; then
        CHROME_VERSION=$(google-chrome --version | sed 's/Google Chrome //')
        echo -e "${GREEN}✓ Google Chrome installed: v${CHROME_VERSION}${NC}"

        # Validate version (need 120+)
        CHROME_MAJOR=$(echo "$CHROME_VERSION" | cut -d. -f1)
        if [ "$CHROME_MAJOR" -ge 120 ]; then
            echo -e "${GREEN}✓ Chrome version compatible (≥120)${NC}"
            CHROME_COMPATIBLE=1
        else
            echo -e "${YELLOW}⚠️  Chrome version old (${CHROME_VERSION} < 120)${NC}"
            CHROME_COMPATIBLE=0
        fi
    elif command -v chromium >/dev/null 2>&1; then
        CHROME_VERSION=$(chromium --version | sed 's/Chromium //')
        echo -e "${GREEN}✓ Chromium installed: v${CHROME_VERSION}${NC}"
        CHROME_COMPATIBLE=1
    else
        echo -e "${YELLOW}⚠️  Chrome/Chromium not found${NC}"
        echo -e "${YELLOW}   Install: sudo apt install google-chrome-stable${NC}"
        CHROME_COMPATIBLE=0
    fi

    # Check Firefox
    if command -v firefox >/dev/null 2>&1; then
        FIREFOX_VERSION=$(firefox --version | sed 's/Mozilla Firefox //')
        echo -e "${GREEN}✓ Firefox installed: v${FIREFOX_VERSION}${NC}"

        # Validate version (need 121+)
        FIREFOX_MAJOR=$(echo "$FIREFOX_VERSION" | cut -d. -f1)
        if [ "$FIREFOX_MAJOR" -ge 121 ]; then
            echo -e "${GREEN}✓ Firefox version compatible (≥121)${NC}"
        else
            echo -e "${YELLOW}⚠️  Firefox version old (${FIREFOX_VERSION} < 121)${NC}"
        fi
    else
        echo -e "${YELLOW}⚠️  Firefox not found${NC}"
    fi

    # Check for Selenium (for automation)
    if python3 -c "import selenium" 2>/dev/null; then
        SELENIUM_VERSION=$(python3 -c "import selenium; print(selenium.__version__)" 2>/dev/null)
        echo -e "${GREEN}✓ Selenium installed: v${SELENIUM_VERSION}${NC}"
    else
        echo -e "${YELLOW}⚠️  Selenium not found (needed for parametric_sweep.py)${NC}"
        echo -e "${YELLOW}   Install: pip3 install selenium${NC}"
    fi

    # Scoring
    if [ "$CHROME_COMPATIBLE" -eq 1 ]; then
        echo -e "\n${GREEN}✓ Browser validation: PASSED${NC}"
        COMPATIBILITY_SCORE=$((COMPATIBILITY_SCORE + 2))
    else
        echo -e "\n${YELLOW}⚠️  Browser validation: MARGINAL${NC}"
        COMPATIBILITY_SCORE=$((COMPATIBILITY_SCORE + 1))
    fi
}

# ========================================
# [5/10] Python Environment & Libraries
# ========================================
check_python() {
    echo -e "\n${BLUE}[5/10] Python Environment${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    # Check Python 3
    if command -v python3 >/dev/null 2>&1; then
        PYTHON_VERSION=$(python3 --version | sed 's/Python //')
        echo -e "${GREEN}✓ Python installed: v${PYTHON_VERSION}${NC}"

        # Validate version (need 3.10+)
        PYTHON_MAJOR=$(echo "$PYTHON_VERSION" | cut -d. -f1)
        PYTHON_MINOR=$(echo "$PYTHON_VERSION" | cut -d. -f2)

        if [ "$PYTHON_MAJOR" -ge 3 ] && [ "$PYTHON_MINOR" -ge 10 ]; then
            echo -e "${GREEN}✓ Python version compatible (≥3.10)${NC}"
            PYTHON_COMPATIBLE=1
        else
            echo -e "${YELLOW}⚠️  Python version too old (${PYTHON_VERSION} < 3.10)${NC}"
            PYTHON_COMPATIBLE=0
        fi
    else
        echo -e "${RED}✗ Python 3 not found${NC}"
        echo -e "${RED}   Install: sudo apt install python3${NC}"
        PYTHON_COMPATIBLE=0
    fi

    # Check pip
    if command -v pip3 >/dev/null 2>&1; then
        PIP_VERSION=$(pip3 --version | awk '{print $2}')
        echo -e "${GREEN}✓ pip installed: v${PIP_VERSION}${NC}"
    else
        echo -e "${YELLOW}⚠️  pip3 not found${NC}"
        echo -e "${YELLOW}   Install: sudo apt install python3-pip${NC}"
    fi

    # Check required Python libraries
    echo -e "\n${CYAN}Checking required Python libraries...${NC}"
    REQUIRED_LIBS=("numpy" "scipy" "matplotlib" "pandas" "scikit-learn" "seaborn")
    ALL_LIBS_INSTALLED=1

    for lib in "${REQUIRED_LIBS[@]}"; do
        if python3 -c "import $lib" 2>/dev/null; then
            LIB_VERSION=$(python3 -c "import $lib; print($lib.__version__)" 2>/dev/null)
            echo -e "${GREEN}   ✓ ${lib} v${LIB_VERSION}${NC}"
        else
            echo -e "${RED}   ✗ ${lib} not installed${NC}"
            ALL_LIBS_INSTALLED=0
        fi
    done

    if [ "$ALL_LIBS_INSTALLED" -eq 0 ]; then
        echo -e "\n${YELLOW}⚠️  Missing libraries - install via:${NC}"
        echo -e "${YELLOW}   pip3 install numpy scipy matplotlib pandas scikit-learn seaborn${NC}"
    fi

    # Scoring
    if [ "$PYTHON_COMPATIBLE" -eq 1 ] && [ "$ALL_LIBS_INSTALLED" -eq 1 ]; then
        echo -e "\n${GREEN}✓ Python validation: PASSED${NC}"
        COMPATIBILITY_SCORE=$((COMPATIBILITY_SCORE + 2))
    elif [ "$PYTHON_COMPATIBLE" -eq 1 ]; then
        echo -e "\n${YELLOW}⚠️  Python validation: PARTIAL (missing libraries)${NC}"
        COMPATIBILITY_SCORE=$((COMPATIBILITY_SCORE + 1))
    else
        echo -e "\n${RED}✗ Python validation: FAILED${NC}"
    fi
}

# ========================================
# [6/10] Database (SQLite)
# ========================================
check_database() {
    echo -e "\n${BLUE}[6/10] Database Environment${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    # Check SQLite3
    if command -v sqlite3 >/dev/null 2>&1; then
        SQLITE_VERSION=$(sqlite3 --version | awk '{print $1}')
        echo -e "${GREEN}✓ SQLite3 installed: v${SQLITE_VERSION}${NC}"

        # Test database creation
        TEST_DB=$(mktemp --suffix=.db)
        if sqlite3 "$TEST_DB" "CREATE TABLE test (id INTEGER);" 2>/dev/null; then
            echo -e "${GREEN}✓ SQLite3 functional (write test passed)${NC}"
            rm -f "$TEST_DB"
            SQLITE_OK=1
        else
            echo -e "${RED}✗ SQLite3 write test failed${NC}"
            SQLITE_OK=0
        fi
    else
        echo -e "${RED}✗ SQLite3 not found${NC}"
        echo -e "${RED}   Install: sudo apt install sqlite3${NC}"
        SQLITE_OK=0
    fi

    # Check Python SQLite3 module
    if python3 -c "import sqlite3" 2>/dev/null; then
        echo -e "${GREEN}✓ Python sqlite3 module available${NC}"
    else
        echo -e "${RED}✗ Python sqlite3 module missing${NC}"
        SQLITE_OK=0
    fi

    # Scoring
    if [ "$SQLITE_OK" -eq 1 ]; then
        echo -e "\n${GREEN}✓ Database validation: PASSED${NC}"
        COMPATIBILITY_SCORE=$((COMPATIBILITY_SCORE + 2))
    else
        echo -e "\n${RED}✗ Database validation: FAILED${NC}"
    fi
}

# ========================================
# [7/10] System Resources (RAM, CPU, Disk)
# ========================================
check_system_resources() {
    echo -e "\n${BLUE}[7/10] System Resources${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    # Check RAM
    echo -e "${CYAN}Memory:${NC}"
    if [ -f "/proc/meminfo" ]; then
        RAM_TOTAL_KB=$(grep MemTotal /proc/meminfo | awk '{print $2}')
        RAM_TOTAL_MB=$((RAM_TOTAL_KB / 1024))
        RAM_TOTAL_GB=$(awk "BEGIN {printf \"%.1f\", $RAM_TOTAL_MB / 1024}")

        echo -e "   ${CYAN}Total RAM:${NC} ${RAM_TOTAL_GB} GB (${RAM_TOTAL_MB} MB)"

        if [ "$RAM_TOTAL_MB" -ge 16384 ]; then
            echo -e "${GREEN}   ✓ RAM: EXCELLENT (≥16GB)${NC}"
            RAM_SCORE=1.0
        elif [ "$RAM_TOTAL_MB" -ge 8192 ]; then
            echo -e "${GREEN}   ✓ RAM: GOOD (≥8GB)${NC}"
            RAM_SCORE=0.8
        elif [ "$RAM_TOTAL_MB" -ge 4096 ]; then
            echo -e "${YELLOW}   ⚠️  RAM: MINIMAL (4-8GB)${NC}"
            RAM_SCORE=0.5
        else
            echo -e "${RED}   ✗ RAM: INSUFFICIENT (<4GB)${NC}"
            RAM_SCORE=0
        fi
    fi

    # Check CPU
    echo -e "\n${CYAN}CPU:${NC}"
    CPU_CORES=$(nproc 2>/dev/null || echo "unknown")
    CPU_MODEL=$(grep "model name" /proc/cpuinfo 2>/dev/null | head -n1 | cut -d: -f2 | xargs)

    echo -e "   ${CYAN}Model:${NC} $CPU_MODEL"
    echo -e "   ${CYAN}Cores:${NC} $CPU_CORES"

    if [ "$CPU_CORES" != "unknown" ]; then
        if [ "$CPU_CORES" -ge 8 ]; then
            echo -e "${GREEN}   ✓ CPU: EXCELLENT (≥8 cores)${NC}"
            CPU_SCORE=1.0
        elif [ "$CPU_CORES" -ge 4 ]; then
            echo -e "${GREEN}   ✓ CPU: GOOD (≥4 cores)${NC}"
            CPU_SCORE=0.8
        elif [ "$CPU_CORES" -ge 2 ]; then
            echo -e "${YELLOW}   ⚠️  CPU: MINIMAL (2-3 cores)${NC}"
            CPU_SCORE=0.5
        else
            echo -e "${RED}   ✗ CPU: INSUFFICIENT (1 core)${NC}"
            CPU_SCORE=0
        fi
    fi

    # Check Disk Space
    echo -e "\n${CYAN}Disk Space (experiment directory):${NC}"
    EXP_DIR="/home/user/4liod/experiments"

    if [ -d "$EXP_DIR" ]; then
        DISK_AVAIL_KB=$(df -k "$EXP_DIR" | tail -n1 | awk '{print $4}')
    else
        DISK_AVAIL_KB=$(df -k "/home/user/4liod" | tail -n1 | awk '{print $4}')
    fi

    DISK_SPACE_GB=$(awk "BEGIN {printf \"%.1f\", $DISK_AVAIL_KB / 1024 / 1024}")

    echo -e "   ${CYAN}Available:${NC} ${DISK_SPACE_GB} GB"

    if [ "$(echo "$DISK_SPACE_GB >= 50" | bc)" -eq 1 ]; then
        echo -e "${GREEN}   ✓ Disk: EXCELLENT (≥50GB)${NC}"
        DISK_SCORE=1.0
    elif [ "$(echo "$DISK_SPACE_GB >= 20" | bc)" -eq 1 ]; then
        echo -e "${GREEN}   ✓ Disk: ADEQUATE (≥20GB)${NC}"
        DISK_SCORE=0.8
    elif [ "$(echo "$DISK_SPACE_GB >= 10" | bc)" -eq 1 ]; then
        echo -e "${YELLOW}   ⚠️  Disk: LIMITED (10-20GB)${NC}"
        DISK_SCORE=0.5
    else
        echo -e "${RED}   ✗ Disk: INSUFFICIENT (<10GB)${NC}"
        DISK_SCORE=0
    fi

    # Overall resource scoring
    RESOURCE_SCORE=$(awk "BEGIN {printf \"%.1f\", ($RAM_SCORE + $CPU_SCORE + $DISK_SCORE) / 3}")

    if [ "$(echo "$RESOURCE_SCORE >= 0.8" | bc)" -eq 1 ]; then
        echo -e "\n${GREEN}✓ Resource validation: PASSED${NC}"
        COMPATIBILITY_SCORE=$((COMPATIBILITY_SCORE + 2))
    elif [ "$(echo "$RESOURCE_SCORE >= 0.5" | bc)" -eq 1 ]; then
        echo -e "\n${YELLOW}⚠️  Resource validation: MARGINAL${NC}"
        COMPATIBILITY_SCORE=$((COMPATIBILITY_SCORE + 1))
    else
        echo -e "\n${RED}✗ Resource validation: INSUFFICIENT${NC}"
    fi
}

# ========================================
# [8/10] Experiment Directory Structure
# ========================================
check_experiment_structure() {
    echo -e "\n${BLUE}[8/10] Experiment Directory Structure${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    EXP_BASE="/home/user/4liod/experiments"
    EXP001="$EXP_BASE/exp001"

    if [ -d "$EXP001" ]; then
        echo -e "${GREEN}✓ Experiment directory exists: $EXP001${NC}"

        # Check subdirectories
        SUBDIRS=("checkpoints" "backups" "results/figures" "results/animations" "results/data" "results/models")
        MISSING_DIRS=()

        for subdir in "${SUBDIRS[@]}"; do
            if [ -d "$EXP001/$subdir" ]; then
                echo -e "${GREEN}   ✓ $subdir/${NC}"
            else
                echo -e "${YELLOW}   ⚠️  $subdir/ missing${NC}"
                MISSING_DIRS+=("$subdir")
            fi
        done

        if [ ${#MISSING_DIRS[@]} -gt 0 ]; then
            echo -e "\n${YELLOW}Missing directories can be created with --setup flag${NC}"
            STRUCTURE_OK=0
        else
            STRUCTURE_OK=1
        fi
    else
        echo -e "${YELLOW}⚠️  Experiment directory not found: $EXP001${NC}"
        echo -e "${YELLOW}   Run with --setup to create structure${NC}"
        STRUCTURE_OK=0
    fi

    # Check for required files
    echo -e "\n${CYAN}Required experiment files:${NC}"
    REQ_FILES=("parametric_sweep.py" "data_analysis.py" "visualization.py")

    for file in "${REQ_FILES[@]}"; do
        if [ -f "$EXP001/$file" ]; then
            echo -e "${GREEN}   ✓ $file${NC}"
        else
            echo -e "${YELLOW}   ⚠️  $file not found${NC}"
        fi
    done

    # Scoring
    if [ "$STRUCTURE_OK" -eq 1 ]; then
        echo -e "\n${GREEN}✓ Structure validation: COMPLETE${NC}"
        COMPATIBILITY_SCORE=$((COMPATIBILITY_SCORE + 2))
    else
        echo -e "\n${YELLOW}⚠️  Structure validation: INCOMPLETE (can be fixed with --setup)${NC}"
        COMPATIBILITY_SCORE=$((COMPATIBILITY_SCORE + 1))
    fi
}

# ========================================
# [9/10] Network & Connectivity
# ========================================
check_network() {
    echo -e "\n${BLUE}[9/10] Network & Connectivity${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    # Check localhost
    echo -e "${CYAN}Testing localhost connectivity...${NC}"
    if ping -c 1 -W 1 127.0.0.1 >/dev/null 2>&1; then
        echo -e "${GREEN}✓ Localhost (127.0.0.1) reachable${NC}"
        LOCALHOST_OK=1
    else
        echo -e "${RED}✗ Localhost unreachable${NC}"
        LOCALHOST_OK=0
    fi

    # Check if port 3000 is available (for React dev server)
    echo -e "\n${CYAN}Checking port availability...${NC}"
    if command -v netstat >/dev/null 2>&1; then
        if netstat -tuln 2>/dev/null | grep -q ":3000"; then
            echo -e "${YELLOW}⚠️  Port 3000 already in use${NC}"
            echo -e "${YELLOW}   May need to stop existing service${NC}"
            PORT_3000_OK=0
        else
            echo -e "${GREEN}✓ Port 3000 available (React dev server)${NC}"
            PORT_3000_OK=1
        fi
    else
        echo -e "${YELLOW}⚠️  netstat not available, cannot check port${NC}"
        PORT_3000_OK=1  # Assume OK
    fi

    # Check internet connectivity (optional)
    echo -e "\n${CYAN}Testing internet connectivity (optional)...${NC}"
    if ping -c 1 -W 2 8.8.8.8 >/dev/null 2>&1; then
        echo -e "${GREEN}✓ Internet connectivity available${NC}"
        INTERNET_OK=1
    else
        echo -e "${YELLOW}⚠️  No internet (OK for offline experiments)${NC}"
        INTERNET_OK=0
    fi

    # Scoring
    if [ "$LOCALHOST_OK" -eq 1 ] && [ "$PORT_3000_OK" -eq 1 ]; then
        echo -e "\n${GREEN}✓ Network validation: PASSED${NC}"
        COMPATIBILITY_SCORE=$((COMPATIBILITY_SCORE + 2))
    else
        echo -e "\n${YELLOW}⚠️  Network validation: ISSUES DETECTED${NC}"
        COMPATIBILITY_SCORE=$((COMPATIBILITY_SCORE + 1))
    fi
}

# ========================================
# [10/10] ALIOD.tsx Validation (Direct Test)
# ========================================
check_aliod_tsx() {
    echo -e "\n${BLUE}[10/10] ALIOD.tsx Direct Validation${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    ALIOD_TSX="/home/user/4liod/2RL/4LIOD/ALIOD.tsx"

    # Check if file exists
    if [ -f "$ALIOD_TSX" ]; then
        FILE_SIZE=$(wc -c < "$ALIOD_TSX")
        LINE_COUNT=$(wc -l < "$ALIOD_TSX")

        echo -e "${GREEN}✓ ALIOD.tsx found${NC}"
        echo -e "   ${CYAN}Path:${NC} $ALIOD_TSX"
        echo -e "   ${CYAN}Size:${NC} $(numfmt --to=iec-i --suffix=B $FILE_SIZE)"
        echo -e "   ${CYAN}Lines:${NC} $LINE_COUNT"

        # Check for key components
        echo -e "\n${CYAN}Validating key components...${NC}"
        KEY_COMPONENTS=("useVHDA" "usePhaseControl" "SpiralGenerator" "SPOKESProjection" "EmergenceDetector")

        for component in "${KEY_COMPONENTS[@]}"; do
            if grep -q "$component" "$ALIOD_TSX" 2>/dev/null; then
                echo -e "${GREEN}   ✓ $component${NC}"
            else
                echo -e "${YELLOW}   ⚠️  $component not found (may be in modules)${NC}"
            fi
        done

        ALIOD_OK=1
    else
        echo -e "${RED}✗ ALIOD.tsx not found at expected path${NC}"
        echo -e "${RED}   Expected: $ALIOD_TSX${NC}"
        ALIOD_OK=0
    fi

    # Scoring
    if [ "$ALIOD_OK" -eq 1 ]; then
        echo -e "\n${GREEN}✓ ALIOD.tsx validation: PASSED${NC}"
        COMPATIBILITY_SCORE=$((COMPATIBILITY_SCORE + 2))
    else
        echo -e "\n${RED}✗ ALIOD.tsx validation: FAILED${NC}"
    fi
}

# ========================================
# Summary & Recommendations
# ========================================
display_summary() {
    echo -e "\n${CYAN}╔════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║                                                            ║${NC}"
    echo -e "${CYAN}║               ${MAGENTA}COMPATIBILITY SUMMARY${CYAN}                       ║${NC}"
    echo -e "${CYAN}║                                                            ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════════╝${NC}"

    # Calculate percentage
    COMPAT_PERCENT=$(awk "BEGIN {printf \"%.0f\", $COMPATIBILITY_SCORE * 100 / $MAX_SCORE}")

    # Display score with visual bar
    echo -e "\n${BLUE}Compatibility Score:${NC} ${COMPATIBILITY_SCORE}/${MAX_SCORE} (${COMPAT_PERCENT}%)"

    # Visual progress bar
    BAR_LENGTH=50
    FILLED=$((COMPAT_PERCENT * BAR_LENGTH / 100))
    EMPTY=$((BAR_LENGTH - FILLED))

    printf "${BLUE}["
    printf "%${FILLED}s" | tr ' ' '█'
    printf "%${EMPTY}s" | tr ' ' '░'
    printf "]${NC}\n\n"

    # Category breakdown
    echo -e "${BLUE}Category Breakdown:${NC}"
    echo -e "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo -e "${CYAN}[1]${NC} GPU & Graphics:      $([ $GPU_DETECTED -eq 1 ] && echo -e "${GREEN}✓${NC}" || echo -e "${RED}✗${NC}")"
    echo -e "${CYAN}[2]${NC} WebGL 2.0:           $([ $WEBGL2_SUPPORTED -eq 1 ] && echo -e "${GREEN}✓${NC}" || echo -e "${RED}✗${NC}")"
    echo -e "${CYAN}[3]${NC} Node.js & npm:       $([ $NODEJS_COMPATIBLE -eq 1 ] && echo -e "${GREEN}✓${NC}" || echo -e "${RED}✗${NC}")"
    echo -e "${CYAN}[4]${NC} Browser Environment: $([ $CHROME_COMPATIBLE -eq 1 ] && echo -e "${GREEN}✓${NC}" || echo -e "${YELLOW}⚠${NC}")"
    echo -e "${CYAN}[5]${NC} Python Environment:  $([ $PYTHON_COMPATIBLE -eq 1 ] && echo -e "${GREEN}✓${NC}" || echo -e "${RED}✗${NC}")"
    echo -e "${CYAN}[6]${NC} Database (SQLite):   $([ $SQLITE_OK -eq 1 ] && echo -e "${GREEN}✓${NC}" || echo -e "${RED}✗${NC}")"
    echo -e "${CYAN}[7]${NC} System Resources:    $(echo "$RESOURCE_SCORE >= 0.8" | bc -l | grep -q 1 && echo -e "${GREEN}✓${NC}" || echo -e "${YELLOW}⚠${NC}")"
    echo -e "${CYAN}[8]${NC} Experiment Structure: $([ $STRUCTURE_OK -eq 1 ] && echo -e "${GREEN}✓${NC}" || echo -e "${YELLOW}⚠${NC}")"
    echo -e "${CYAN}[9]${NC} Network Connectivity: $([ $LOCALHOST_OK -eq 1 ] && echo -e "${GREEN}✓${NC}" || echo -e "${YELLOW}⚠${NC}")"
    echo -e "${CYAN}[10]${NC} ALIOD.tsx Validation: $([ $ALIOD_OK -eq 1 ] && echo -e "${GREEN}✓${NC}" || echo -e "${RED}✗${NC}")"

    # Final recommendation
    echo -e "\n${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}Final Recommendation:${NC}"

    if [ "$COMPAT_PERCENT" -ge 90 ]; then
        echo -e "${GREEN}╔═══════════════════════════════════════════════════╗${NC}"
        echo -e "${GREEN}║  ✓ EXCELLENT - System fully ready for Experiment 1 ║${NC}"
        echo -e "${GREEN}║    All systems operational. Proceed with confidence.║${NC}"
        echo -e "${GREEN}╚═══════════════════════════════════════════════════╝${NC}"
        RECOMMENDATION="EXCELLENT"
    elif [ "$COMPAT_PERCENT" -ge 70 ]; then
        echo -e "${GREEN}╔═══════════════════════════════════════════════════╗${NC}"
        echo -e "${GREEN}║  ✓ GOOD - System ready with minor issues           ║${NC}"
        echo -e "${GREEN}║    Can proceed, but review warnings above.         ║${NC}"
        echo -e "${GREEN}╚═══════════════════════════════════════════════════╝${NC}"
        RECOMMENDATION="GOOD"
    elif [ "$COMPAT_PERCENT" -ge 50 ]; then
        echo -e "${YELLOW}╔═══════════════════════════════════════════════════╗${NC}"
        echo -e "${YELLOW}║  ⚠  MARGINAL - System partially ready              ║${NC}"
        echo -e "${YELLOW}║    Address critical issues before proceeding.      ║${NC}"
        echo -e "${YELLOW}╚═══════════════════════════════════════════════════╝${NC}"
        RECOMMENDATION="MARGINAL"
    else
        echo -e "${RED}╔═══════════════════════════════════════════════════╗${NC}"
        echo -e "${RED}║  ✗ INSUFFICIENT - System not ready                 ║${NC}"
        echo -e "${RED}║    Multiple critical issues must be resolved.      ║${NC}"
        echo -e "${RED}╚═══════════════════════════════════════════════════╝${NC}"
        RECOMMENDATION="INSUFFICIENT"
    fi

    # Action items
    echo -e "\n${BLUE}Next Steps:${NC}"

    if [ "$STRUCTURE_OK" -eq 0 ]; then
        echo -e "${YELLOW}1. Run: ./aliod-env-check.sh --setup${NC}"
        echo -e "   (Creates experiment directory structure)"
    fi

    if [ "$NODEJS_COMPATIBLE" -eq 1 ] && [ ! -d "/home/user/4liod/2RL/4LIOD/node_modules" ]; then
        echo -e "${YELLOW}2. Install Node.js dependencies:${NC}"
        echo -e "   cd /home/user/4liod/2RL/4LIOD && npm install"
    fi

    if [ "$PYTHON_COMPATIBLE" -eq 1 ]; then
        echo -e "${YELLOW}3. Install Python dependencies:${NC}"
        echo -e "   pip3 install numpy scipy matplotlib pandas scikit-learn seaborn selenium"
    fi

    if [ "$COMPAT_PERCENT" -ge 70 ]; then
        echo -e "${GREEN}4. Ready to begin Experiment 1:${NC}"
        echo -e "   cd /home/user/4liod/experiments/exp001"
        echo -e "   python3 parametric_sweep.py"
    fi

    echo -e "\n${BLUE}For detailed report:${NC} ./aliod-env-check.sh --report > aliod-env-report.txt"
    echo -e "${BLUE}For help:${NC} ./aliod-env-check.sh --help"
}

# ========================================
# Setup Mode (Create Experiment Structure)
# ========================================
setup_experiment_environment() {
    echo -e "\n${CYAN}╔════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║                                                            ║${NC}"
    echo -e "${CYAN}║          ${MAGENTA}EXPERIMENT ENVIRONMENT SETUP${CYAN}                   ║${NC}"
    echo -e "${CYAN}║                                                            ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════════╝${NC}"

    EXP_BASE="/home/user/4liod/experiments"
    EXP001="$EXP_BASE/exp001"

    echo -e "\n${BLUE}Creating experiment directory structure...${NC}"

    # Create directories
    mkdir -p "$EXP001"/{checkpoints,backups,results/{figures,animations,data,models}}

    echo -e "${GREEN}✓ Created: $EXP001/${NC}"
    echo -e "${GREEN}  ├── checkpoints/${NC}"
    echo -e "${GREEN}  ├── backups/${NC}"
    echo -e "${GREEN}  └── results/${NC}"
    echo -e "${GREEN}      ├── figures/${NC}"
    echo -e "${GREEN}      ├── animations/${NC}"
    echo -e "${GREEN}      ├── data/${NC}"
    echo -e "${GREEN}      └── models/${NC}"

    # Create README
    cat > "$EXP001/README.md" << 'EOF'
# Experiment 1: ALIOD.tsx Parametric Sweep

**Status**: Ready for execution
**Protocol**: See /home/user/4liod/EXPERIMENT_1_PARAMETRIC_SWEEP_PROTOCOL.md

## Directory Structure

- `checkpoints/` - Resume points for long-running sweeps
- `backups/` - Automated backups (every 1000 points)
- `results/figures/` - Generated plots (PNG/PDF)
- `results/animations/` - Video outputs (MP4)
- `results/data/` - Processed data (CSV/HDF5)
- `results/models/` - Trained ML models

## Quick Start

1. Start dev server:
   ```
   cd /home/user/4liod/2RL/4LIOD
   npm run dev
   ```

2. Run sweep:
   ```
   cd /home/user/4liod/experiments/exp001
   python3 parametric_sweep.py
   ```

3. Monitor progress:
   ```
   tail -f sweep_log.txt
   ```

## Data

- Database: `experiment_data.db` (SQLite)
- Exports: `results/data/experiment_data.csv`
EOF

    echo -e "\n${GREEN}✓ Created README.md${NC}"

    # Create .gitignore
    cat > "$EXP001/.gitignore" << 'EOF'
# Database
*.db
*.db-journal

# Logs
*.txt
*.log

# Data
results/data/*.csv
results/data/*.hdf5
results/data/*.json

# Checkpoints
checkpoints/*
backups/*

# Python
__pycache__/
*.pyc

# Temporary
*.tmp
EOF

    echo -e "${GREEN}✓ Created .gitignore${NC}"

    echo -e "\n${CYAN}Setup complete!${NC}"
    echo -e "${BLUE}Run validation: ./aliod-env-check.sh${NC}"
}

# ========================================
# Main Execution
# ========================================
main() {
    # Parse arguments
    case "$1" in
        --help|-h)
            echo "ALIOD Environment Checker - Usage:"
            echo ""
            echo "  ./aliod-env-check.sh           Run full validation"
            echo "  ./aliod-env-check.sh --setup   Create experiment structure"
            echo "  ./aliod-env-check.sh --report  Generate detailed report"
            echo "  ./aliod-env-check.sh --help    Show this message"
            echo ""
            exit 0
            ;;
        --setup)
            display_banner
            setup_experiment_environment
            exit 0
            ;;
        --report)
            # Report mode (verbose output for file)
            echo "ALIOD Environment Validation Report"
            echo "Generated: $(date)"
            echo "System: $(uname -a)"
            echo "=========================================="
            ;;
    esac

    # Run all checks
    display_banner
    check_gpu
    check_webgl
    check_nodejs
    check_browsers
    check_python
    check_database
    check_system_resources
    check_experiment_structure
    check_network
    check_aliod_tsx
    display_summary

    if [ "$1" = "--report" ]; then
        echo ""
        echo "=========================================="
        echo "End of report"
        echo "For interactive validation: ./aliod-env-check.sh"
    fi
}

# Execute
main "$@"
