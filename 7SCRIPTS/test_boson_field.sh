#!/usr/bin/env bash
# Test script for boson field infrastructure

# Enable debug mode
export DEBUG_BOSONS=true

# Source the boson field
source CORE/boson_field.inc

echo "=== Testing Boson Emissions ==="
echo

echo "1. Photon emission (findloop discovery):"
findloop_emit_photon "test_file.3src"
echo

echo "2. W boson emission (askloop creation):"
askloop_emit_w_boson "create" "new_file.3src"
echo

echo "3. W boson emission (askloop deletion):"
askloop_emit_w_boson "delete" "old_file.3src"
echo

echo "4. Z boson emission (askloop transformation):"
askloop_emit_w_boson "transform" "modified_file.3src"
echo

echo "5. Higgs boson emission (tagloop memory):"
tagloop_emit_higgs "token_sequence_123" 1.5
echo

echo "6. Gluon exchange (findloop → askloop):"
result=$(gluon_exchange "findloop" "askloop" "*.3src pattern" 1)
echo "   Received: $result"
echo

echo "=== Field State After Emissions ==="
boson_field_status
