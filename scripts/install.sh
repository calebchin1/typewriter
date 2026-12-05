#!/bin/sh
# Installs or updates Better Keyboard in ~/typewriter and opens it.
#   curl -fsSL https://raw.githubusercontent.com/calebchin1/typewriter/main/scripts/install.sh | sh
set -eu

REPO="https://github.com/calebchin1/typewriter.git"
DIR="${BETTER_KEYBOARD_DIR:-$HOME/typewriter}"
BUNDLE_ID="local.betterkeyboard"
APP="$DIR/build/Better Keyboard.app"

say() { printf '\n==> %s\n' "$1"; }

# 1. Apple's Command Line Tools (git and swift).
if ! xcode-select -p >/dev/null 2>&1 || ! command -v swift >/dev/null 2>&1; then
    say "Installing Apple's Command Line Tools"
    xcode-select --install 2>/dev/null || true
    echo "A window has opened. Click Install, wait for it to finish, then run this command again."
    exit 1
fi

# 2. Stop a running copy so it can be replaced.
pkill -x BetterKeyboard 2>/dev/null && sleep 1 || true

# 3. Download or update.
if [ -d "$DIR/.git" ]; then
    say "Updating $DIR"
    git -C "$DIR" pull --ff-only
else
    say "Downloading to $DIR"
    git clone "$REPO" "$DIR"
fi

# 4. Build.
say "Building (takes a minute the first time)"
"$DIR/scripts/build.sh"

# 5. First install: start on the recorded typewriter instead of the synth.
if ! defaults read "$BUNDLE_ID" pack >/dev/null 2>&1; then
    defaults write "$BUNDLE_ID" pack "Real Typewriter"
fi

# 6. Each build is a new ad-hoc signature, so an old Input Monitoring entry no
#    longer matches it. Clear it so macOS asks again cleanly.
tccutil reset ListenEvent "$BUNDLE_ID" >/dev/null 2>&1 || true

# 7. Open the app and the settings page it needs.
say "Opening Better Keyboard"
open "$APP"
sleep 2
open "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent"

cat <<'MSG'

Last step (macOS only lets you do this yourself):
  In the System Settings window that just opened, turn ON "Better Keyboard"
  under Input Monitoring. If macOS offers "Quit & Reopen", click it.

The keyboard icon in the menu bar controls everything (sound pack, volume,
on/off, launch at login). Run this same command again any time to update.
MSG
