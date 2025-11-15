#!/bin/bash
# Auto-confirm version - answers "yes" to the purge prompt

export PS4='+ ${LINENO}: '

{
    # Auto-answer "yes" to the confirmation prompt
    echo "yes" | bash -x /var/www/3src/src/vendor/4liod/smcompress.sh --identity test --first-run 2>&1 | \
    awk '
    /parent=/ {
        parent_value = $0
        gsub(/.*parent=/, "", parent_value)
        gsub(/[[:space:]].*/, "", parent_value)
        
        # Track how many times we see the same parent value
        count[parent_value]++
        
        # Print line
        print $0
        
        # If same value appears 5+ times, we have a loop
        if (count[parent_value] >= 5) {
            print "\n=== INFINITE LOOP DETECTED ==="
            print "Value repeating: " parent_value
            print "Count: " count[parent_value]
            print "\nLast 50 lines of context:"
            system("tail -50 /tmp/loop_context_auto.log")
            exit 1
        }
    }
    
    # Print all lines to context file
    { print $0 > "/tmp/loop_context_auto.log"; print $0 }
    '
} 2>&1 | head -1000 | tee /tmp/full_debug_auto.log

echo ""
echo "=== Debug logs saved ==="
echo "Full log: /tmp/full_debug_auto.log"  
echo "Context: /tmp/loop_context_auto.log"
