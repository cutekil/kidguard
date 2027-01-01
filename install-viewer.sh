#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  KidGuard Viewer — installer for the parent's Mac (your Mac)
#
#  Run once:  bash install-viewer.sh
# ─────────────────────────────────────────────────────────────
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
DIST="$SCRIPT_DIR/dist"
APP_NAME="KidGuardViewer.app"
INSTALL_DIR="/Applications"

echo "╔══════════════════════════════════════╗"
echo "║    KidGuard Viewer Installer         ║"
echo "║    Runs on YOUR Mac to watch kids    ║"
echo "╚══════════════════════════════════════╝"
echo ""

# Build first if not already built
if [ ! -d "$DIST/$APP_NAME" ]; then
    echo "▸ Building apps (this takes ~1 min)…"
    bash "$SCRIPT_DIR/build.sh"
fi

echo "▸ Installing $APP_NAME…"
cp -R "$DIST/$APP_NAME" "$INSTALL_DIR/$APP_NAME"
xattr -dr com.apple.quarantine "$INSTALL_DIR/$APP_NAME" 2>/dev/null || true

echo "▸ Launching KidGuard Viewer…"
open "$INSTALL_DIR/$APP_NAME"

echo ""
echo "✓ KidGuard Viewer is installed and running."
echo "  It will launch automatically at every login."
echo "  When your child's Mac is on the same network, a"
echo "  window will open automatically showing their screen + camera."
