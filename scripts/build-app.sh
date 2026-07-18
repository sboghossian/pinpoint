#!/usr/bin/env bash
# Assemble Pinpoint.app from the release binary. Menubar apps need a real bundle
# (Info.plist + LSUIElement) for a clean TCC permission prompt and no Dock icon.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "> building release..."
swift build -c release

APP="Pinpoint.app"
BIN="$(swift build -c release --show-bin-path)/Pinpoint"

echo "> assembling ${APP} ..."
rm -rf "${APP}"
mkdir -p "${APP}/Contents/MacOS" "${APP}/Contents/Resources"
cp "${BIN}" "${APP}/Contents/MacOS/Pinpoint"
cp Resources/Info.plist "${APP}/Contents/Info.plist"

# Strip iCloud/Finder extended attributes — codesign rejects resource forks.
xattr -cr "${APP}"

# Ad-hoc sign so macOS keeps the same TCC identity across rebuilds
# (otherwise Screen Recording permission resets every build).
echo "> ad-hoc signing..."
codesign --force --deep --sign - "${APP}"

echo "OK: built ${APP}"
echo "    run it with:  open ${APP}   (grant Screen Recording on first capture)"
