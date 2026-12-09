#!/usr/bin/env bash
#
# check.sh: lint (auto-fix + strict), build, unit tests, 0.04 s per-test gate. Same command locally and in CI.

set -euo pipefail

cd "$(dirname "$0")/.."
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

fail() { echo "check.sh: $*" >&2; exit 1; }
step() { echo "==> $*"; }

command -v swiftlint >/dev/null 2>&1 || fail "swiftlint not found. Install it: brew install swiftlint"
command -v swift >/dev/null 2>&1 || fail "swift not found. Install Xcode and run: sudo xcode-select -s /Applications/Xcode.app"

# In CI never auto-fix: that would hide violations that --strict must report.
if [[ -z "${CI:-}" ]]; then
    step "swiftlint --fix"
    swiftlint lint --fix --quiet
fi

step "swiftlint lint --strict"
swiftlint lint --strict --quiet || fail "lint violations above. Fix them (no swiftlint:disable without consent)"

step "swift build"
swift build || fail "build failed"

step "swift test"
mkdir -p build
rm -f build/tests.xml build/tests-swift-testing.xml
swift test --no-parallel --xunit-output build/tests.xml || fail "unit tests failed"

step "test gate"
scripts/test-gate.sh build/tests.xml

echo "check.sh: all green"
