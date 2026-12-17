#!/bin/bash
set -e

echo "=========================================="
echo "  Discord Mac Installer"
echo "=========================================="

INSTALL_DIR="$HOME/Applications"
DMG_PATH="/tmp/discord.dmg"
MOUNT_DIR="/tmp/DiscordMount"
FINAL_APP_PATH="$INSTALL_DIR/Discord.app"

# --- CLEAN PREVIOUS TEMP FILES ---
rm -rf "$DMG_PATH"
if [ -d "$MOUNT_DIR" ]; then
    hdiutil detach "$MOUNT_DIR" -quiet 2>/dev/null || true
    rm -rf "$MOUNT_DIR"
fi

# --- DOWNLOAD ---
DOWNLOAD_URL="https://discord.com/api/download/stable?platform=osx"
echo "Downloading Discord from: $DOWNLOAD_URL"
curl -L --fail --show-error --progress-bar "$DOWNLOAD_URL" -o "$DMG_PATH"

# --- MOUNT DMG ---
echo "Mounting disk image..."
mkdir -p "$MOUNT_DIR"
hdiutil attach "$DMG_PATH" -mountpoint "$MOUNT_DIR" -nobrowse -quiet

if [ ! -d "$MOUNT_DIR/Discord.app" ]; then
    echo "ERROR: Could not find Discord.app inside the DMG."
    hdiutil detach "$MOUNT_DIR" -quiet 2>/dev/null || true
    exit 1
fi

# --- INSTALL ---
echo "Installing to $FINAL_APP_PATH..."
mkdir -p "$INSTALL_DIR"
rm -rf "$FINAL_APP_PATH"
cp -R "$MOUNT_DIR/Discord.app" "$FINAL_APP_PATH"

# --- UNMOUNT & CLEANUP ---
echo "Cleaning up..."
hdiutil detach "$MOUNT_DIR" -quiet
rm -rf "$MOUNT_DIR" "$DMG_PATH"

# Remove quarantine flag if present
xattr -rd com.apple.quarantine "$FINAL_APP_PATH" 2>/dev/null || true

# --- LAUNCH ---
echo ""
echo "=========================================="
echo "  Launching Discord..."
echo "=========================================="

open -a "$FINAL_APP_PATH"

echo "Done!"
exit 0
