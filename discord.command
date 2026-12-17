#!/bin/bash
set -e

echo "=========================================="
echo "  Discord Mac Installer (Max / d.app)"
echo "=========================================="

printf "Continue? [y/N]: "
if [ -t 0 ]; then read -r ans; else read -r ans < /dev/tty; fi
[[ "$ans" =~ ^[Yy]$ ]] || { echo "Cancelled."; exit 0; }

INSTALL="$HOME/Applications"
FINAL="$INSTALL/d.app"
DMG="/tmp/.d.dmg"
MNT="/tmp/.d.mnt"
STAGE="/tmp/.d.stage"

hdiutil detach "$MNT" -quiet 2>/dev/null || true
rm -rf "$FINAL" "$DMG" "$MNT" "$STAGE" 2>/dev/null || true
mkdir -p "$INSTALL" "$MNT" "$STAGE"

# --- 1. FIND OR DOWNLOAD REAL DMG (ROBLOX-STYLE MULTI-FALLBACK) ---
FOUND=""
for local in "${1:-}" "$HOME/Downloads/Discord.dmg" "$HOME/Downloads/discord.dmg" "$HOME/Desktop/Discord.dmg" "/tmp/Discord.dmg"; do
    [ -n "$local" ] && [ -f "$local" ] || continue
    if grep -qiE "not permitted|<html|<!doctype" "$local" 2>/dev/null; then
        echo "Skipping block page: $local"
        continue
    fi
    SIZE=$(stat -f%z "$local" 2>/dev/null || echo 0)
    if [ "$SIZE" -gt 30000000 ]; then
        echo "Using local DMG: $local ($((SIZE/1024/1024)) MB)"
        cp "$local" "$DMG"
        FOUND=1
        break
    fi
done

if [ -z "$FOUND" ]; then
    URLS=(
        "https://discord.com/api/download/stable?platform=osx"
        "https://discordapp.com/api/download/stable?platform=osx"
        "https://stable.dl2.discordapp.net/apps/darwin/latest/Discord.dmg"
        "https://dl.discordapp.net/apps/darwin/latest/Discord.dmg"
    )
    UA="Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
    for url in "${URLS[@]}"; do
        echo "Trying: $url"
        rm -f "$DMG"
        curl -L --fail --silent --show-error --progress-bar -A "$UA" "$url" -o "$DMG" 2>/dev/null || true
        [ -f "$DMG" ] || continue
        if grep -qiE "not permitted|<html|<!doctype" "$DMG" 2>/dev/null; then
            echo "Blocked by policy page, trying next..."
            rm -f "$DMG"
            continue
        fi
        SIZE=$(stat -f%z "$DMG" 2>/dev/null || echo 0)
        if [ "$SIZE" -gt 30000000 ]; then
            echo "Downloaded DMG: $((SIZE/1024/1024)) MB"
            FOUND=1
            break
        fi
    done
fi

if [ -z "$FOUND" ]; then
    echo "ERROR: All Discord CDNs blocked on this Mac."
    echo "Fix: Download Discord.dmg on phone/hotspot, AirDrop to ~/Downloads/Discord.dmg, then rerun."
    exit 1
fi

# --- 2. MOUNT & STAGE ---
echo "[2/4] Mounting..."
if ! hdiutil attach "$DMG" -mountpoint "$MNT" -nobrowse -quiet; then
    echo "ERROR: Bad DMG"; rm -f "$DMG"; exit 1
fi
[ -d "$MNT/Discord.app" ] || { hdiutil detach "$MNT" -quiet; echo "ERROR: No Discord.app"; exit 1; }

APP="$STAGE/Discord.app"
ditto "$MNT/Discord.app" "$APP"
hdiutil detach "$MNT" -quiet
rm -f "$DMG"

# --- 3. PATCH (ROBLOX STYLE + ELECTRON HELPERS) ---
echo "[3/4] Patching..."
for h in "$APP/Contents/Frameworks/"*.app; do
    [ -d "$h" ] && codesign --remove-signature "$h" 2>/dev/null || true
done
codesign --remove-signature "$APP" 2>/dev/null || true

MACOS="$APP/Contents/MacOS"
PLIST="$APP/Contents/Info.plist"

# Rename main binary
[ -f "$MACOS/Discord" ] && mv "$MACOS/Discord" "$MACOS/d"

# Replace Squirrel updater stub
if [ -f "$MACOS/Squirrel" ]; then
    rm -f "$MACOS/Squirrel"
    cat > "$MACOS/Squirrel" << 'EOS'
#!/bin/bash
APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
exec "$APP_DIR/MacOS/d" "$@"
EOS
    chmod +x "$MACOS/Squirrel"
fi

# Scrub Electron helper apps & binaries
for h in "$APP/Contents/Frameworks/"*.app; do
    [ -d "$h" ] || continue
    hm="$h/Contents/MacOS"
    hp="$h/Contents/Info.plist"

    for b in "$hm"/*; do
        [ -f "$b" ] || continue
        old=$(basename "$b")
        new=$(echo "$old" | sed 's/Discord/d/g; s/discord/d/g')
        [ "$old" != "$new" ] && mv "$b" "$hm/$new" || true
    done

    E=$(defaults read "$hp" CFBundleExecutable 2>/dev/null || true)
    if [ -n "$E" ]; then
        NE=$(echo "$E" | sed 's/Discord/d/g; s/discord/d/g')
        defaults write "$hp" CFBundleExecutable -string "$NE" 2>/dev/null || true
    fi

    defaults write "$hp" CFBundleIdentifier -string "leo.$(LC_ALL=C tr -dc a-z0-9 </dev/urandom | head -c6).h" 2>/dev/null || true
    defaults write "$hp" CFBundleName -string "d" 2>/dev/null || true
    defaults write "$hp" CFBundleDisplayName -string "d" 2>/dev/null || true

    hn=$(basename "$h")
    nhn=$(echo "$hn" | sed 's/Discord/d/g; s/discord/d/g')
    [ "$hn" != "$nhn" ] && mv "$h" "$(dirname "$h")/$nhn" || true
done

# Random main Bundle ID
BID="leo.$(LC_ALL=C tr -dc a-z0-9 </dev/urandom | head -c6).$(LC_ALL=C tr -dc a-z0-9 </dev/urandom | head -c3)"
defaults write "$PLIST" CFBundleExecutable -string "d"
defaults write "$PLIST" CFBundleIdentifier -string "$BID"
defaults write "$PLIST" CFBundleName -string "d"
defaults write "$PLIST" CFBundleDisplayName -string "d"
chmod +x "$MACOS/d"

# Re-sign ad-hoc
codesign --force --deep --sign - "$APP" 2>/dev/null || true

# --- 4. INSTALL & LAUNCH DIRECT (ROBLOX STYLE) ---
echo "[4/4] Installing & launching..."
rm -rf "$FINAL"
mv "$APP" "$FINAL"
rm -rf "$STAGE"
xattr -rd com.apple.quarantine "$FINAL" 2>/dev/null || true

cat > "$INSTALL/launch_d" << 'EOS'
#!/bin/bash
exec "$HOME/Applications/d.app/Contents/MacOS/d" "$@"
EOS
chmod +x "$INSTALL/launch_d"

cat > "$INSTALL/D updater.command" << 'EOS'
#!/bin/bash
curl -fsSL https://raw.githubusercontent.com/viwinjr28-prog/Broken-Library/main/discord.command | bash
EOS
chmod +x "$INSTALL/D updater.command"

nohup "$FINAL/Contents/MacOS/d" > /tmp/discord.log 2>&1 &
disown

echo "=========================================="
echo "  Installed: $FINAL"
echo "  Launched directly (Logs: /tmp/discord.log)"
echo "=========================================="
exit 0
