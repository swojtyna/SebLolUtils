#!/usr/bin/env bash
#
# test-gate.sh: fail if any unit test (suite init + body + deinit) took longer than the limit.
# Usage: scripts/test-gate.sh [report.xml]   (default build/tests.xml, as written by `swift test --xunit-output`)
# Swift Testing writes its rows to <report>-swift-testing.xml when XCTest is also present; both names are checked.
# Tests listed in Tests/slow_tests_debt.txt (one "<classname>.<name>" per line, # comments) are reported but allowed.
# TEST_TIME_LIMIT may lower the limit, never raise it.

set -euo pipefail
export LC_ALL=C   # required: under a decimal-comma locale awk reads "0.065" as 0 and the gate passes silently

cd "$(dirname "$0")/.."

max_limit="0.04"
limit="${TEST_TIME_LIMIT:-$max_limit}"
report="${1:-build/tests.xml}"
debt_file="Tests/slow_tests_debt.txt"

fail() { echo "test-gate: $*" >&2; exit 1; }

awk -v l="$limit" -v m="$max_limit" 'BEGIN { exit !(l + 0 > 0 && l + 0 <= m + 0) }' \
    || fail "TEST_TIME_LIMIT=$limit is invalid; it must be > 0 and <= $max_limit"

swift_testing_report="${report%.xml}-swift-testing.xml"
if [[ -s "$swift_testing_report" ]]; then
    report="$swift_testing_report"
fi
[[ -s "$report" ]] || fail "no test report at $report (or $swift_testing_report). Run: swift test --xunit-output $report"
[[ -f "$debt_file" ]] || fail "$debt_file missing; restore it from git (it may be empty but must exist)"

awk -v limit="$limit" -v debt_file="$debt_file" '
    BEGIN {
        while ((getline line < debt_file) > 0) {
            gsub(/^[ \t]+|[ \t]+$/, "", line)
            if (line != "" && line !~ /^#/) debt[line] = 1
        }
    }
    /<testcase / {
        n++
        cls = ""; nm = ""; t = 0
        if (match($0, /classname="[^"]*"/)) cls = substr($0, RSTART + 11, RLENGTH - 12)
        if (match($0, / name="[^"]*"/))     nm  = substr($0, RSTART + 7,  RLENGTH - 8)
        if (match($0, /time="[^"]*"/))      t   = substr($0, RSTART + 6,  RLENGTH - 7) + 0
        id = cls "." nm
        if (t > limit) {
            if (id in debt) { printf "DEBT %.4fs  %s\n", t, id; owed++ }
            else            { printf "SLOW %.4fs  %s\n", t, id; bad++ }
        }
    }
    END {
        if (n == 0) { print "test-gate: report has no <testcase> rows (broken test discovery?)" > "/dev/stderr"; exit 1 }
        printf "test-gate: %d tests, %d over %ss, %d on the debt list\n", n, bad + 0, limit, owed + 0
        if (bad > 0) {
            print "test-gate: make slow tests fast (pure logic, fakes, injected clock); never add them to the debt list" > "/dev/stderr"
            exit 1
        }
    }' "$report"
