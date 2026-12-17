#!/bin/bash
set -e

echo "=========================================="
echo "  Discord Mac Installer (d.app)"
echo "=========================================="
echo ""
echo "This will:"
echo "  • Download Discord (~300 MB)"
echo "  • Install a RENAMED copy as ~/Applications/d.app"
echo "  • Modify the app (rename binary, random bundle ID, re-sign)"
echo "  • Remove macOS quarantine flag"
echo "  • Auto-launch Discord when done"
echo "  • NOT touch system files, NOT need admin, NOT add persistence"
echo ""
echo "Type 'yes' to continue, anything else to cancel:"
read -r CONSENT

if [ "$CONSENT" != "yes" ]; then
    echo ""
    echo "Cancelled. Nothing was downloaded or changed."
    exit 0
fi

echo ""
echo "Continuing..."

# --- Config ---
INSTALL_DIR="$HOME/Applications"
FINAL="$INSTALL_DIR/d.app"
DMG="/tmp/.d_install.dmg"
MOUNT="/tmp/.d_mount"
STAGE="/tmp/.d_stage"

# --- Cleanup ---
echo "[1/8] Cleanup..."
hdiutil detach "$MOUNT" -quiet 2>/dev/null || true
rm -rf "$FINAL" "$DMG" "$MOUNT" "$STAGE" 2>/dev/null || true
mkdir -p "$INSTALL_DIR" "$STAGE"

# --- Download ---
echo "[2/8] Downloading..."
curl -L --fail --show-error --progress-bar \
    "https://discord.com/api/download/stable?platform=osx" -o "$DMG"

if ! file "$DMG" | grep -qi "disk image\|UDIF"; then
    echo "ERROR: Invalid DMG download"
    rm -f "$DMG"
    exit 1
fi

# --- Mount ---
echo "[3/8] Mounting..."
mkdir -p "$MOUNT"
hdiutil attach "$DMG" -mountpoint "$MOUNT" -nobrowse -quiet

if [ ! -d "$MOUNT/Discord.app" ]; then
    echo "ERROR: Discord.app not in DMG"
    hdiutil detach "$MOUNT" -quiet 2>/dev/null || true
    exit 1
fi

# --- Stage ---
echo "[4/8] Staging..."
APP="$STAGE/Discord.app"
ditto "$MOUNT/Discord.app" "$APP"
hdiutil detach "$MOUNT" -quiet
rm -f "$DMG"

# ==========================================
# PATCH
# ==========================================
echo "[5/8] Patching..."

for helper in "$APP/Contents/Frameworks/"*.app; do
    [ -d "$helper" ] || continue
    codesign --remove-signature "$helper" 2>/dev/null || true
done
codesign --remove-signature "$APP" 2>/dev/null || true

MACOS="$APP/Contents/MacOS"
PLIST="$APP/Contents/Info.plist"

if [ -f "$MACOS/Discord" ]; then
    mv "$MACOS/Discord" "$MACOS/d"
    echo "  Main: Discord -> d"
fi

echo "  Scrubbing helpers..."
HELPER_COUNT=0
for helper in "$APP/Contents/Frameworks/"*.app; do
    [ -d "$helper" ] || continue
    HELPER_COUNT=$((HELPER_COUNT + 1))
    hm="$helper/Contents/MacOS"
    hp="$helper/Contents/Info.plist"

    for bin in "$hm"/*; do
        [ -f "$bin" ] || continue
        old=$(basename "$bin")
        new=$(echo "$old" | sed 's/Discord/d/g; s/discord/d/g')
        [ "$old" != "$new" ] && mv "$bin" "$hm/$new" || true
    done

    olde=$(defaults read "$hp" CFBundleExecutable 2>/dev/null || true)
    if [ -n "$olde" ]; then
        newe=$(echo "$olde" | sed 's/Discord/d/g; s/discord/d/g')
        defaults write "$hp" CFBundleExecutable -string "$newe" 2>/dev/null || true
    fi

    oldi=$(defaults read "$hp" CFBundleIdentifier 2>/dev/null || true)
    if [ -n "$oldi" ]; then
        newi=$(echo "$oldi" | sed 's/com\.hnc\.Discord/com.leo.d/g; s/Discord/d/g; s/discord/d/g')
        defaults write "$hp" CFBundleIdentifier -string "$newi" 2>/dev/null || true
    fi

    defaults write "$hp" CFBundleName -string "d" 2>/dev/null || true
    defaults write "$hp" CFBundleDisplayName -string "d" 2>/dev/null || true

    hn=$(basename "$helper")
    nhn=$(echo "$hn" | sed 's/Discord/d/g; s/discord/d/g')
    [ "$hn" != "$nhn" ] && mv "$helper" "$(dirname "$helper")/$nhn" || true
done
echo "  Scrubbed $HELPER_COUNT helpers"

if [ -f "$MACOS/Squirrel" ]; then
    rm -f "$MACOS/Squirrel"
    cat > "$MACOS/Squirrel" << 'EOS'
#!/bin/bash
APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
exec "$APP_DIR/MacOS/d" "$@"
EOS
    chmod +x "$MACOS/Squirrel"
    echo "  Squirrel stub replaced"
fi

R1=$(LC_ALL=C tr -dc 'a-z0-9' < /dev/urandom | head -c 6)
R2=$(LC_ALL=C tr -dc 'a-z0-9' < /dev/urandom | head -c 3)
BID="leo.${R1}.${R2}"
echo "  Bundle ID: $BID"

defaults write "$PLIST" CFBundleExecutable -string "d"
defaults write "$PLIST" CFBundleIdentifier -string "$BID"
defaults write "$PLIST" CFBundleName -string "d"
defaults write "$PLIST" CFBundleDisplayName -string "d"

chmod +x "$MACOS/d"

# ==========================================
# SIGNING
# ==========================================
echo "[6/8] Signing..."

SIGN_BIN=""
for candidate in "/usr/bin/codesign" "codesign" "/Library/Developer/CommandLineTools/usr/bin/codesign"; do
    if "$candidate" --force --sign - /bin/ls 2>/dev/null; then
        SIGN_BIN="$candidate"
        echo "  Using: $candidate"
        break
    fi
done

SIGNED=0
if [ -n "$SIGN_BIN" ]; then
    find "$APP/Contents/Frameworks" -name "*.dylib" -type f 2>/dev/null | while read -r lib; do
        "$SIGN_BIN" --force --sign - "$lib" 2>/dev/null || true
    done
    for helper in "$APP/Contents/Frameworks/"*.app; do
        [ -d "$helper" ] || continue
        "$SIGN_BIN" --force --sign - "$helper" 2>/dev/null || true
    done
    if "$SIGN_BIN" --force --sign - "$APP" 2>/dev/null; then
        SIGNED=1
        echo "  Signed (individual)"
    elif "$SIGN_BIN" --force --deep --sign - "$APP" 2>/dev/null; then
        SIGNED=1
        echo "  Signed (deep)"
    fi
fi

if [ "$SIGNED" = "0" ]; then
    echo "  ⚠ WARN: signing failed — arm64 may refuse to launch"
fi

# ==========================================
# INSTALL
# ==========================================
echo "[7/8] Installing..."
rm -rf "$FINAL"
mv "$APP" "$FINAL"
rm -rf "$STAGE"
xattr -rd com.apple.quarantine "$FINAL" 2>/dev/null || true

cat > "$INSTALL_DIR/launch_d" << 'EOS'
#!/bin/bash
exec "$HOME/Applications/d.app/Contents/MacOS/d" "$@"
EOS
chmod +x "$INSTALL_DIR/launch_d"

cat > "$INSTALL_DIR/D updater.command" << 'EOS'
#!/bin/bash
curl -fsSL https://raw.githubusercontent.com/viwinjr28-prog/Broken-Library/main/discord.command | bash
EOS
chmod +x "$INSTALL_DIR/D updater.command"

# ==========================================
# COUNTDOWN
# ==========================================
echo "[8/8] Ready to launch"
echo ""
echo "=========================================="
echo "  Launching Discord in 10 seconds..."
echo "  (Press Ctrl+C to cancel)"
echo "=========================================="
echo ""

for i in 10 9 8 7 6 5 4 3 2 1; do
    printf "  Launching in %d...\n" "$i"
    sleep 1
done

echo ""
echo "  🚀 Launching now!"

# ==========================================
# AUTO-LAUNCH (double method)
# ==========================================
# Method 1: open -a (proper macOS launch, registers with WindowServer)
open -a "$FINAL" 2>/dev/null || true

# Method 2: direct binary fallback (if open -a fails)
sleep 1
if ! pgrep -f "d.app/Contents/MacOS/d" >/dev/null 2>&1; then
    echo "  open -a didn't start it, trying direct..."
    nohup "$FINAL/Contents/MacOS/d" > /tmp/discord.log 2>&1 &
    disown
fi

# ==========================================
# VERIFY
# ==========================================
sleep 10

echo ""
echo "=========================================="
if pgrep -f "d.app/Contents/MacOS/d" >/dev/null 2>&1; then
    echo "  ✓ Discord is running"
else
    echo "  ✗ Discord did not start — check /tmp/discord.log"
    echo "    Manual launch: ~/Applications/launch_d"
fi

if pgrep -f "d Helper" >/dev/null 2>&1; then
    echo "  ✓ Helpers running"
else
    echo "  ⚠ No helpers — check /tmp/discord.log"
fi
echo "=========================================="
echo "Installed: $FINAL"
echo "Log: /tmp/discord.log"
echo ""
echo "To uninstall:"
echo "  rm -rf ~/Applications/d.app ~/Applications/launch_d ~/Applications/'D updater.command'"
exit 0
