#!/bin/bash
# Builds the unit-test target and runs it in the FR965 simulator.
# Exit 0 only when the summary reads "PASSED (passed=N, failed=0, errors=0)".
# monkeydo may exit 1 after a passing run, so the summary line, not its exit code, decides.
# Waits until nobody else uses the simulator, restarts it (a stale one hangs monkeydo) and
# tries again when it is closed or does not answer: scripts/sim.sh. Garmin's simulator sometimes
# crashes by itself about 50 seconds after its start.
set -u
cd "$(dirname "$0")/.."
SDK="${CIQ_SDK:-$HOME/Library/Application Support/Garmin/ConnectIQ/Sdks/connectiq-sdk-mac-9.2.0-2026-06-09-92a1605b2}"
KEY="${CIQ_KEY:-$HOME/.garmin-keys/ColdStartDeveloperKey.der}"
TIMEOUT="${TEST_TIMEOUT:-120}"
export PATH="$SDK/bin:$PATH"
source scripts/sim.sh
mkdir -p bin
LOG="$(mktemp)"
trap 'rm -f "$LOG"; sim_release' EXIT

if ! monkeyc --unit-test -f tests.jungle -d fr965 -o bin/ColdStart-tests.prg -y "$KEY" 2>&1 | tee "$LOG" | grep -q "BUILD SUCCESSFUL"; then
    cat "$LOG"
    echo "test build failed" >&2
    exit 1
fi

sim_acquire || exit 1
for attempt in 1 2 3; do
    sim_start || exit 1
    sim_run "$LOG" "$TIMEOUT" "^PASSED (\|^FAILED (" bin/ColdStart-tests.prg fr965 -t
    case $? in
        0) break ;;
        1) echo "no answer for ${TIMEOUT} s, try $attempt" >&2; [ "$attempt" = 2 ] && break ;;
        2) echo "the simulator was closed or crashed, try $attempt" >&2 ;;
    esac
done
sim_stop
sim_release

SUMMARY="$(grep -E "^(PASSED|FAILED) \(" "$LOG" | tail -1)"
if [ -z "$SUMMARY" ]; then
    grep -E "FAIL|ERROR|Exception" "$LOG" | head -20
    echo "no test summary within ${TIMEOUT}s" >&2
    exit 1
fi
grep -E "FAIL|ERROR \(|Exception" "$LOG" | head -20
echo "$SUMMARY"
[[ "$SUMMARY" =~ ^PASSED\ \(passed=([0-9]+),\ failed=0,\ errors=0\)$ ]]
