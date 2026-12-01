#!/bin/sh
set -u

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BIN="$ROOT/a8080"
TESTS_DIR="$ROOT/tests"
EXPECTED_DIR="$TESTS_DIR/expected"

UPDATE=0
if [ "${1:-}" = "--update" ]; then
	UPDATE=1
fi

if [ ! -x "$BIN" ]; then
	printf 'error: %s not found; run make first\n' "$BIN" >&2
	exit 2
fi

TMP=$(mktemp -d "${TMPDIR:-/tmp}/a8080-tests.XXXXXX") || exit 1
trap 'rm -rf "$TMP"' 0

mkdir -p "$EXPECTED_DIR"

failures=0
total=0

for asm in "$TESTS_DIR"/*.asm; do
	[ -e "$asm" ] || continue

	total=$((total + 1))
	name=$(basename "$asm" .asm)
	actual="$TMP/$name"

	"$BIN" "$asm" >"$actual.out" 2>"$actual.err"
	status=$?
	printf '%s\n' "$status" >"$actual.exit"

	if [ "$UPDATE" -eq 1 ]; then
		cp "$actual.out" "$EXPECTED_DIR/$name.out"
		cp "$actual.err" "$EXPECTED_DIR/$name.err"
		cp "$actual.exit" "$EXPECTED_DIR/$name.exit"
		printf 'UPDATED %s\n' "$name"
		continue
	fi

	case_failed=0
	for kind in out err exit; do
		expected="$EXPECTED_DIR/$name.$kind"
		if [ ! -f "$expected" ]; then
			printf 'MISSING %s\n' "$expected" >&2
			case_failed=1
			continue
		fi
		if ! diff -u "$expected" "$actual.$kind"; then
			case_failed=1
		fi
	done

	if [ "$case_failed" -ne 0 ]; then
		printf 'FAIL %s\n' "$name" >&2
		failures=$((failures + 1))
	else
		printf 'PASS %s\n' "$name"
	fi
done

if [ "$UPDATE" -eq 1 ]; then
	printf 'Updated %d test case(s).\n' "$total"
	exit 0
fi

if [ "$failures" -ne 0 ]; then
	printf '\n%d/%d test case(s) failed.\n' "$failures" "$total" >&2
	exit 1
fi

printf '\nAll %d test case(s) passed.\n' "$total"
