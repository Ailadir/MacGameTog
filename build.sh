#!/bin/sh
# Builds GameMode.app (menu-bar only, no Dock icon).
# Usage: ./build.sh            -> ./GameMode.app
#        ./build.sh install    -> also copies it to /Applications
# VERSION=1.2.3 ./build.sh sets the version shown in Finder.
set -e
cd "$(dirname "$0")"
APP=GameMode.app
VERSION=${VERSION:-0.0.0-dev}
export MACOSX_DEPLOYMENT_TARGET=15.0 # oldest macOS the app runs on
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp icons/AppIcon.icns "$APP/Contents/Resources/"
CGO_ENABLED=1 GOARCH=arm64 go build -trimpath -ldflags "-s -w" -o "$APP/Contents/MacOS/gamemode-tray" .
# The systray library's license asks for a copy to ship with the app.
cp "$(go list -m -f '{{.Dir}}' fyne.io/systray)/LICENSE" "$APP/Contents/Resources/systray-LICENSE.txt"
chmod 644 "$APP/Contents/Resources/systray-LICENSE.txt"
cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>GameMode</string>
  <key>CFBundleIdentifier</key><string>local.gamemode.tray</string>
  <key>CFBundleExecutable</key><string>gamemode-tray</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSUIElement</key><true/>
  <key>LSMinimumSystemVersion</key><string>$MACOSX_DEPLOYMENT_TARGET</string>
</dict></plist>
EOF
codesign --force -s - "$APP"
echo "Built $(pwd)/$APP ($VERSION)"
if [ "$1" = "install" ]; then
  rm -rf "/Applications/$APP" && cp -R "$APP" /Applications/
  echo "Installed to /Applications/$APP"
fi
