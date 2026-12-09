#!/usr/bin/env bash
#
# bundle.sh: build a release SebLolUtils.app (universal arm64 + x86_64) and zip it.
# Output: build/SebLolUtils.app and build/SebLolUtils.zip (the .app plus "Read me first.txt" with first-launch steps)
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
stage="$out/zip-root"
readme_name="Read me first.txt"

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
rm -rf "$app" "$zip" "$stage"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
# Menu bar template icons (ADR-021); MenuBarIcon falls back to SF Symbols when they are missing.
cp Resources/MenuBar/MenuBar*.png "$app/Contents/Resources/" || fail "could not copy the menu bar icons"
# MIT notices of code we derived from (cataclysm geometry in Cursor Lock).
cp THIRD_PARTY_NOTICES.md "$app/Contents/Resources/" || fail "could not copy THIRD_PARTY_NOTICES.md"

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
    <key>CFBundleIconFile</key><string>AppIcon</string>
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

# Signing identity: $SIGN_IDENTITY, else the first line of an untracked .signing-identity file, else ad-hoc ("-").
# A stable identity (local self-signed cert or Developer ID) keeps macOS privacy permissions across rebuilds;
# ad-hoc builds get a new code hash each time, so permissions must be removed and re-added after every rebuild.
identity="${SIGN_IDENTITY:-}"
if [[ -z "$identity" && -s .signing-identity ]]; then
    identity="$(head -n 1 .signing-identity)"
fi
identity="${identity:--}"
step "codesign (identity: $identity)"
codesign --force --sign "$identity" --options runtime --timestamp=none "$app" || fail "codesign failed"
codesign --verify --strict --verbose=2 "$app" || fail "codesign --verify --strict rejected $app"

step "zip $zip"
rm -rf "$stage"
mkdir -p "$stage"
ditto "$app" "$stage/$app_name.app" || fail "could not copy $app into $stage"
cat > "$stage/$readme_name" <<'README'
SebLolUtils: first launch
=========================

1. Move SebLolUtils.app to your Applications folder first (running it from Downloads breaks Launch at Login).

2. Open it. macOS warns because the app is not notarized by Apple (that costs USD 99 a year),
   not because anything was detected.

   macOS 15 and later:
   - Double-click SebLolUtils.app and click "Done" on the "Not Opened" dialog.
   - Open System Settings > Privacy & Security, scroll to Security, click "Open Anyway".
   - Click "Open Anyway" again in the dialog and enter your password.

   macOS 14:
   - Right-click (or Control-click) SebLolUtils.app, choose Open, then click Open.

   Or, in Terminal:
     xattr -dr com.apple.quarantine /Applications/SebLolUtils.app

3. A welcome window lists the options. Then look for the mouse icon in the menu bar. No icon?
   - macOS 26 and later: System Settings > Menu Bar, turn SebLolUtils on.
   - A menu bar manager (Ice, Bartender) may hide it; the app still works.
   - Opening the app again while it runs shows the welcome window again.

4. Click the icon and turn on the options you want. Every option is off until you turn it on,
   and quitting the app puts back everything it changed.

5. Permissions: macOS asks only when you turn on an option that needs one.
   - Cursor Lock: Input Monitoring (to see where the pointer moves; it never reads typing).
   - Restore League Cursor (Experimental): Accessibility (to send its one "A" key press).
   - All other options: no permission.
   Allow it in System Settings > Privacy & Security, or click the "Allow ..." row in the menu.
   After an update macOS may forget these grants (the app is ad-hoc signed): if the "Allow ..."
   row comes back, remove SebLolUtils from that list with "-" and allow it again.

6. Restore League Cursor sends a fake key press to the game. Riot's anti-cheat stance on that is
   unknown; read the warning before you turn it on.

More: https://github.com/swojtyna/SebLolUtils
README
(cd "$stage" && ditto -c -k . "../$app_name.zip") || fail "could not create $zip"

lipo -archs "$app/Contents/MacOS/$app_name" | sed 's/^/architectures: /'
echo "bundle.sh: built $app and $zip"
