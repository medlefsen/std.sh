#!/bin/bash
# ownscript
# ------------------------------------------------------------------------------
# This script demonstrates advanced trap handling and self‐transformation.
#
# Features:
#  1. At startup, if not already transformed, it converts multi‐line function
#     definitions into one‑line definitions (inverse transformation) using sed.
#     It then restarts itself (with an environment flag) inside a typescript
#     session. This avoids triggering the normal EXIT trap.
#
#  2. Each function is wrapped to print a message when it is entered and when it
#     exits. The "enter_trap" function is called at the beginning, and a trap on
#     RETURN prints the "Exiting" message.
#
#  3. On normal exit (when not in transformed startup mode), an EXIT trap
#     transforms one‑line function definitions back to multi‑line definitions,
#     then restarts the script in a typescript session.
#
#  4. An environment variable (TRANSFORMED_MODE) is used to prevent infinite loops.
#
# Usage: Run this script normally (./ownscript). It will check if it needs to
# perform the startup inverse transformation before executing main.
# ------------------------------------------------------------------------------
 
# ------------------------------------------------------------------------------
# Global Variables
# ------------------------------------------------------------------------------
SCRIPT_NAME="ownscript"         # Name of this script
TRANS_LOG="typescript.log"       # Log file for the typescript session

# TRANSFORMED_MODE flag to avoid infinite restart loops.
# It is not set at the very first run.
if [ -z "$TRANSFORMED_MODE" ]; then
    # ------------------------------------------------------------------------------
    # Startup Inverse Transformation:
    # Convert multi-line function definitions into one-line definitions.
    # This uses sed with a regex that removes newline characters between the function
    # header and the body until the closing brace.
    #
    # NOTE: This is a simplified example. In a real scenario, you might want a more
    # robust parser that only transforms specific function definitions.
    # ------------------------------------------------------------------------------
    echo "Performing inverse transformation (multi-line -> one-line) on startup..."
    # The following sed command looks for function definitions spanning multiple lines,
    # then joins them into a single line. Adjust the regex as needed.
    sed -i -E ':a;N;$!ba;s/(function[[:space:]]+[a-zA-Z0-9_]+\(\)[[:space:]]*\{)[[:space:]]*\n[[:space:]]*/\1 /g' "$SCRIPT_NAME"
    sed -i -E ':a;N;$!ba;s/(\}[[:space:]]*)\n/\1 /g' "$SCRIPT_NAME"

    # Set a flag to indicate inverse transformation was done.
    export TRANSFORMED_MODE=1
    echo "Inverse transformation complete. Restarting script within typescript..."
    exec typescript -q -c "./$SCRIPT_NAME" "$TRANS_LOG"
fi

# ------------------------------------------------------------------------------
# Function: enter_trap
# Purpose: Print a message when entering a function.
# ------------------------------------------------------------------------------
enter_trap() {
    local func_name="$1"
    printf "Enter in %s\n" "$func_name"
}

# ------------------------------------------------------------------------------
# Function: exit_trap
# Purpose: This function will be set as a trap on RETURN within each function.
# It prints a message indicating the function is exiting.
# ------------------------------------------------------------------------------
exit_trap() {
    local func_name="$1"
    printf "Exiting %s\n" "$func_name"
}

# ------------------------------------------------------------------------------
# Function: wrap_function
# Purpose: A helper to wrap any given function body.
# It calls enter_trap at the beginning, sets a trap on RETURN to call exit_trap,
# then executes the function body.
# ------------------------------------------------------------------------------
wrap_function() {
    local func_name="$1"
    shift
    enter_trap "$func_name"
    # Set a trap for when this function returns.
    trap "exit_trap '$func_name'" RETURN
    "$@"
    # Clear the RETURN trap so it doesn't affect subsequent code.
    trap - RETURN
}

# ------------------------------------------------------------------------------
# Sample functions: They are defined in one line and wrapped using our mechanism.
# ------------------------------------------------------------------------------
example_function() { wrap_function "example_function" _example_function; }
_example_function() {
    echo "Executing example_function..."
    sleep 1
}

another_function() { wrap_function "another_function" _another_function; }
_another_function() {
    echo "Executing another_function..."
    sleep 1
}

# ------------------------------------------------------------------------------
# Main function: Entry point of the script.
# ------------------------------------------------------------------------------
main() {
    echo "Starting main function..."
    example_function
    another_function
    echo "Main function completed."
}

# ------------------------------------------------------------------------------
# cleanup function: Executed on exit.
#
# This function transforms one-line function definitions back into multi-line
# definitions using sed, then restarts the script inside a typescript session.
#
# An alternative exit issue is used when running inside typescript (by checking
# TRANSFORMED_MODE) to avoid infinite loops.
# ------------------------------------------------------------------------------
cleanup() {
    # Check if we are running in a typescript session (TRANSFORMED_MODE is set).
    # If so, do not run the cleanup transformation to avoid an infinite loop.
    if [ "$TRANSFORMED_MODE" = "1" ]; then
        echo "Cleanup: Already in transformed mode; skipping exit transformation."
        return
    fi

    echo "Exiting script. Transforming one-line function definitions back to multi-line..."
    # The sed command below converts one-line function definitions into multi-line ones.
    # It inserts a newline and indentation after the opening brace.
    sed -i -E 's/([[:space:]]*[a-zA-Z0-9_]+\(\)[[:space:]]*\{)/\1\n    /g' "$SCRIPT_NAME"
    sed -i -E 's/(\}[[:space:]]*)/\1\n/g' "$SCRIPT_NAME"
    
    echo "Transformation complete. Restarting script within typescript..."
    # Restart the script within a typescript session.
    exec typescript -q -c "./$SCRIPT_NAME" "$TRANS_LOG"
}

# ------------------------------------------------------------------------------
# Exit Trap Setup:
#
# The EXIT trap ensures that when the script terminates (normally or by error),
# cleanup() is invoked unless we are in the transformed startup mode.
# ------------------------------------------------------------------------------
trap cleanup EXIT

# ------------------------------------------------------------------------------
# Start the script by calling main if this file is executed directly.
# ------------------------------------------------------------------------------
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main
fi
