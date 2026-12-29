#!/usr/bin/env bash
set -uo pipefail

GODOT="${GODOT:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LOG_DIR="${TMPDIR:-/tmp}"

run_suite() {
	local scene="$1" marker="$2" name="$3" key="$4" log="$LOG_DIR/grito-$4.log"
	echo "== $name"
	timeout 180 "$GODOT" --headless --path "$ROOT/godot" "$scene" > "$log" 2>&1
	local code=$?
	grep -E "^  (ok|FAIL)|UNIT TESTS|SMOKE" "$log" || true
	if [ "$code" -ne 0 ]; then
		echo "FAILED: godot exited with $code (log: $log)"
		return 1
	fi
	if ! grep -q "$marker" "$log"; then
		echo "FAILED: missing '$marker' (log: $log)"
		return 1
	fi
	if grep -q "SCRIPT ERROR" "$log"; then
		echo "FAILED: SCRIPT ERROR in log (log: $log)"
		return 1
	fi
	echo "== $name OK"
}

status=0
case "${1:-all}" in
	unit) run_suite "res://tests/unit/unit_tests.tscn" "UNIT TESTS OK" "unit tests" "unit" || status=1 ;;
	smoke) run_suite "res://tests/smoke.tscn" "SMOKE OK" "smoke tests" "smoke" || status=1 ;;
	all)
		run_suite "res://tests/unit/unit_tests.tscn" "UNIT TESTS OK" "unit tests" "unit" || status=1
		run_suite "res://tests/smoke.tscn" "SMOKE OK" "smoke tests" "smoke" || status=1
		;;
	*) echo "usage: $0 [unit|smoke|all]"; exit 2 ;;
esac
exit "$status"
