#!/usr/bin/env bash
# KidGuard Agent — one-command installer
# Source: https://github.com/cutekil/kidguard
set -euo pipefail

GH_USER="cutekil"
GH_REPO="kidguard"
RELEASE_URL="https://github.com/$GH_USER/$GH_REPO/releases/latest/download"

INSTALL_DIR="/Applications"
APP_NAME="KidGuard.app"
LAUNCH_AGENT_PLIST="$HOME/Library/LaunchAgents/com.kidguard.agent.plist"
TMP_DIR="$(mktemp -d)"

echo ""
echo "╔══════════════════════════════════════╗"
echo "║      KidGuard Agent Installer        ║"
echo "║      Safe Watching for Ages 3–9      ║"
echo "╚══════════════════════════════════════╝"
echo ""

# ── Download ──────────────────────────────────────────────────
echo "▸ Downloading KidGuard…"
curl -fsSL --progress-bar "$RELEASE_URL/KidGuard.app.zip" \
     -o "$TMP_DIR/KidGuard.app.zip" || {
    echo "✗ Download failed. Check your internet connection and try again."
    exit 1
}

# ── Verify it's a zip ─────────────────────────────────────────
file "$TMP_DIR/KidGuard.app.zip" | grep -q "Zip" || {
    echo "✗ Downloaded file is not a valid zip. Release may not exist yet."
    exit 1
}

# ── Install ───────────────────────────────────────────────────
echo "▸ Installing to /Applications…"
unzip -q "$TMP_DIR/KidGuard.app.zip" -d "$TMP_DIR/"
rm -rf "$INSTALL_DIR/$APP_NAME"
cp -R "$TMP_DIR/$APP_NAME" "$INSTALL_DIR/$APP_NAME"
xattr -dr com.apple.quarantine "$INSTALL_DIR/$APP_NAME" 2>/dev/null || true
rm -rf "$TMP_DIR"
echo "▸ KidGuard.app installed."

# ── LaunchAgent (auto-start at login) ─────────────────────────
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$LAUNCH_AGENT_PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>        <string>com.kidguard.agent</string>
    <key>ProgramArguments</key>
    <array>
        <string>$INSTALL_DIR/$APP_NAME/Contents/MacOS/KidGuardAgent</string>
    </array>
    <key>RunAtLoad</key>    <true/>
    <key>KeepAlive</key>    <true/>
    <key>ThrottleInterval</key> <integer>10</integer>
</dict>
</plist>
PLIST

launchctl unload "$LAUNCH_AGENT_PLIST" 2>/dev/null || true
launchctl load -w "$LAUNCH_AGENT_PLIST"
echo "▸ LaunchAgent installed — KidGuard starts at every login."

# ── Permissions reminder ──────────────────────────────────────
echo ""
echo "════════════════════════════════════════════════════════"
echo "  TWO permissions needed on THIS Mac:"
echo ""
echo "  1. Camera"
echo "     macOS will ask automatically on first launch. Tap OK."
echo ""
echo "  2. Screen Recording  (manual step)"
echo "     System Settings → Privacy & Security → Screen Recording"
echo "     Click +, add KidGuard, enable the toggle."
echo "════════════════════════════════════════════════════════"
echo ""

echo "▸ Launching KidGuard…"
open "$INSTALL_DIR/$APP_NAME"
echo "✓ Done! Look for the 👁 icon in the menu bar."
