#!/bin/sh
# Runs every offline test against a stubbed WoW API. Needs Lua 5.1.
# Usage, from the repository root: ./run_tests.sh
cd "$(dirname "$0")" || exit 1
failed=0
for t in tests/test_*.lua; do
    if lua5.1 "$t" > /dev/null 2>&1; then
        echo "ok   $t"
    else
        echo "FAIL $t"
        failed=1
    fi
done
exit $failed
