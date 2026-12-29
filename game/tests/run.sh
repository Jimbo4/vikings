#!/bin/sh
# Runs every test file in its own process, in parallel. Exit code 0 when all pass.
# Usage: game/tests/run.sh [text contained in the file path]
set -u
cd "$(dirname "$0")/.."
godot --headless --path . --import >/dev/null 2>&1
files=$(godot --headless --path . --script res://tests/run_tests.gd -- --list --only="${1:-}" | grep '^res://')
if [ -z "$files" ]; then
    echo "No test file found" >&2
    exit 1
fi
echo "$files" | xargs -P 8 -I '{}' godot --headless --no-header --path . --script res://tests/run_tests.gd -- --only='{}'
status=$?
[ "$status" -eq 0 ] && echo "All tests passed" || echo "Some tests FAILED"
exit "$status"
