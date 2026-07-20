#!/usr/bin/env bash
# Runs every tests/cases/*.in against the built binary under qemu-s390x and
# diffs stdout against the matching tests/cases/*.expected.
set -u

BIN="${1:?usage: run_tests.sh <path-to-binary> <qemu-emulator>}"
EMU="${2:?usage: run_tests.sh <path-to-binary> <qemu-emulator>}"

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cases_dir="$script_dir/cases"

pass=0
fail=0

for input in "$cases_dir"/*.in; do
    name="$(basename "$input" .in)"
    expected="$cases_dir/$name.expected"

    if [[ ! -f "$expected" ]]; then
        echo "SKIP  $name (no .expected file)"
        continue
    fi

    actual="$("$EMU" "$BIN" < "$input" 2>&1)"

    if [[ "$actual" == "$(cat "$expected")" ]]; then
        echo "PASS  $name"
        pass=$((pass + 1))
    else
        echo "FAIL  $name"
        diff <(echo "$actual") "$expected" | sed 's/^/      /'
        fail=$((fail + 1))
    fi
done

echo
echo "$pass passed, $fail failed"
[[ $fail -eq 0 ]]
