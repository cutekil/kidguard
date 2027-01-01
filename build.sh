#!/usr/bin/env bash
# Builds KidGuard.app (agent) and KidGuardViewer.app (viewer),
# signs them with ad-hoc signatures, and drops them into ./dist/.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
DIST="$SCRIPT_DIR/dist"

build_app() {
    local PKG_DIR="$1"     # e.g. Agent/
    local TARGET="$2"      # e.g. KidGuardAgent
    local APP_NAME="$3"    # e.g. KidGuard.app
    local INFO_PLIST="$4"  # e.g. Agent/Resources/Info.plist

    echo ""
    echo "── Building $APP_NAME ──────────────────────────"
    cd "$SCRIPT_DIR/$PKG_DIR"
    swift build -c release --arch arm64 --arch x86_64 2>&1 | tail -5

    local BIN=".build/apple/Products/Release/$TARGET"
    # Fall back to single-arch path if universal build failed
    if [ ! -f "$BIN" ]; then
        BIN=".build/release/$TARGET"
    fi

    local APP_DIR="$DIST/$APP_NAME"
    local MACOS_DIR="$APP_DIR/Contents/MacOS"
    local RES_DIR="$APP_DIR/Contents/Resources"

    rm -rf "$APP_DIR"
    mkdir -p "$MACOS_DIR" "$RES_DIR"

    cp "$BIN" "$MACOS_DIR/$TARGET"
    cp "$SCRIPT_DIR/$INFO_PLIST" "$APP_DIR/Contents/Info.plist"

    # Ad-hoc sign (allows local use without notarisation)
    codesign --force --deep --sign - \
             --entitlements "$SCRIPT_DIR/${PKG_DIR%/}/Entitlements.plist" \
             "$APP_DIR" 2>/dev/null || \
    codesign --force --deep --sign - "$APP_DIR"

    echo "✓ $APP_NAME → dist/$APP_NAME"
    cd "$SCRIPT_DIR"
}

mkdir -p "$DIST"

build_app "Agent"  KidGuardAgent  KidGuard.app        "Agent/Resources/Info.plist"
build_app "Viewer" KidGuardViewer KidGuardViewer.app   "Viewer/Resources/Info.plist"

echo ""
echo "Done. Apps are in ./dist/"
echo "  • KidGuard.app        → install on the child's Mac"
echo "  • KidGuardViewer.app  → install on your Mac"
