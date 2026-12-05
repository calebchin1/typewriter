#!/bin/sh
# Builds "Better Keyboard.app" into ./build
set -eu
cd "$(dirname "$0")/.."
swift build -c release
APP="build/Better Keyboard.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/BetterKeyboard "$APP/Contents/MacOS/"
cp Info.plist "$APP/Contents/"
codesign --force --sign - "$APP"
echo "Built $APP"
