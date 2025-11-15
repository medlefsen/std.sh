#!/bin/bash
# Test script pour transformation

calculate() {
    [ $? -eq 0 ] || { journal ERROR "Invalid bc expression."; return 1; }
    journal INFO "bc result: $bc_result"
} 🎯 Tokenisation en ballottage: ligne 7

init() {
    local var="test"
    echo "Initializing..."
}
