#!/usr/bin/env bash
#
# bundle.sh: build a release SebLolUtils.app (universal arm64 + x86_64) and zip it.
# Output: build/SebLolUtils.app and build/SebLolUtils.zip
# Version: $VERSION env var, else the VERSION file. Build number: $BUILD_NUMBER, else the version.
# ARCHS="arm64" builds a single-arch app (faster local iteration).

set -euo pipefail

cd "$(dirname "$0")/.."

fail() { echo "bundle.sh: $*" >&2; exit 1; }
step() { echo "==> $*"; }

app_name="SebLolUtils"
bundle_id="io.github.swojtyna.SebLolUtils"
min_macos="14.0"
out="build"
app="$out/$app_name.app"
zip="$out/$app_name.zip"

if [[ -z "${VERSION:-}" ]]; then
    [[ -s VERSION ]] || fail "no version: set VERSION=x.y.z or create a VERSION file"
    VERSION="$(tr -d '[:space:]' < VERSION)"
fi
[[ "$VERSION" =~ ^[0-9]+(\.[0-9]+){0,2}([-+][0-9A-Za-z.-]+)?$ ]] || fail "version '$VERSION' is not like 1.2.3"
build_number="${BUILD_NUMBER:-${VERSION%%[-+]*}}"

for tool in swift xcrun vtool codesign plutil ditto; do
    command -v "$tool" >/dev/null 2>&1 || fail "$tool not found; install Xcode command line tools"
done

arch_flags=()
for arch in ${ARCHS:-arm64 x86_64}; do
    arch_flags+=(--arch "$arch")
done

step "swift build -c release ${arch_flags[*]}"
swift build -c release "${arch_flags[@]}" || fail "release build failed"
bin="$(swift build -c release "${arch_flags[@]}" --show-bin-path)/$app_name"
[[ -x "$bin" ]] || fail "built binary not found at $bin"

step "assemble $app (version $VERSION, build $build_number)"
rm -rf "$app" "$zip"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"

# swiftbuild stamps the binary with sdk = deployment target, which makes macOS apply old-SDK compatibility behaviour.
# Restore the real SDK version. Drop this once SwiftPM stamps the SDK correctly (re-check on each Swift release).
sdk_version="$(xcrun --sdk macosx --show-sdk-version)"
vtool -set-build-version macos "$min_macos" "$sdk_version" -replace -output "$app/Contents/MacOS/$app_name" "$bin" \
    || fail "vtool could not set the SDK version on $bin"
chmod +x "$app/Contents/MacOS/$app_name"

cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleDisplayName</key><string>$app_name</string>
    <key>CFBundleExecutable</key><string>$app_name</string>
    <key>CFBundleIdentifier</key><string>$bundle_id</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>CFBundleName</key><string>$app_name</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>${VERSION%%[-+]*}</string>
    <key>SebLolUtilsFullVersion</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>$build_number</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
    <key>LSMinimumSystemVersion</key><string>$min_macos</string>
    <key>LSUIElement</key><true/>
    <key>NSHumanReadableCopyright</key><string>MIT License</string>
</dict>
</plist>
PLIST
plutil -lint "$app/Contents/Info.plist" >/dev/null || fail "generated Info.plist is invalid"

step "ad-hoc codesign"
codesign --force --sign - --options runtime --timestamp=none "$app" || fail "codesign failed"
codesign --verify --strict --verbose=2 "$app" || fail "codesign --verify --strict rejected $app"

step "zip $zip"
ditto -c -k --keepParent "$app" "$zip" || fail "could not create $zip"

lipo -archs "$app/Contents/MacOS/$app_name" | sed 's/^/architectures: /'
echo "bundle.sh: built $app and $zip"
