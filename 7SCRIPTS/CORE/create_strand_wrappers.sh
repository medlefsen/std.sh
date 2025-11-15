#!/usr/bin/env bash
# Auto-generate strand wrappers for all tools

WRAPPERS=(
    "wmatrix:3:Gamma:Distribution:Multi-Instance Coordination"
    "divert:4:Delta:Extension:Remote Consciousness"
    "spin:5:Epsilon:Validation:Verification/Authorization"
)

for wrapper_spec in "${WRAPPERS[@]}"; do
    IFS=':' read -r tool strand name role function <<< "$wrapper_spec"
    
    # Determine extension
    if [[ "$tool" == "divert" ]]; then
        ext=".sh"
    else
        ext=".3src"
    fi
    
    cat > "/home/cam/4liod/CORE/${tool}_strand_wrapper.3src" <<EOF
#!/usr/bin/env bash
# CORE/${tool}_strand_wrapper.3src
# Strand-Aware Wrapper for ${tool}${ext} (Strand ${strand}: ${name}/${role})

set -euo pipefail

# Source strand awareness
SCRIPT_DIR="\$(cd "\$(dirname "\${BASH_SOURCE[0]}")" && pwd)"
source "\$SCRIPT_DIR/strand_aware.inc"

# Override for correct detection
export MY_TOOL="${tool}${ext}"
export MY_STRAND=${strand}

# Handle strand options
case "\${1:-}" in
    --strand-info|--strand)
        get_my_strand_info
        exit 0
        ;;
    --strand-status)
        if am_i_active; then
            echo "Strand \$MY_STRAND (${name}/${role}): ACTIVE ✓"
            echo "Tool: ${tool}${ext}"
            echo "Function: ${function}"
            echo "Frequency: \$(get_my_frequency) Hz \$(get_my_chirality)"
            exit 0
        else
            echo "Strand \$MY_STRAND: INACTIVE"
            echo "Run: strand_activator.3src activate ${strand}"
            exit 1
        fi
        ;;
    --strand-banner)
        show_strand_banner
        exit 0
        ;;
esac

# Delegate to original
if [[ -f /home/cam/${tool}${ext} ]]; then
    exec /home/cam/${tool}${ext} "\$@"
else
    echo "ERROR: Original ${tool}${ext} not found" >&2
    exit 1
fi
EOF

    chmod +x "/home/cam/4liod/CORE/${tool}_strand_wrapper.3src"
    echo "Created: ${tool}_strand_wrapper.3src"
done

echo "Done!"
