#!/usr/bin/env bash
#
# render-previews.sh: render the menu (one PNG per representative state), the welcome window and the menu bar icons
# into docs/images/.
# The images come from the app's MenuModel and MenuBarIcon (with the PNGs from Resources/MenuBar), drawn offscreen by
# the dev-only MenuPreviews target, so no Screen Recording permission is needed. Re-run after changing menu texts or icons, then commit the PNGs.

set -euo pipefail

cd "$(dirname "$0")/.."

out="${1:-docs/images}"
swift run --quiet MenuPreviews "$out"
