#!/bin/bash
set -e

echo "=========================================="
echo "  Discord Mac Installer (d.app)"
echo "=========================================="
echo ""
printf "Continue? [y/N]: "
if [ -t 0 ]; then read -r CONSENT; else read -r CONSENT < /dev/tty; fi
[[ "$CONSENT" =~ ^[Yy]$ ]] || { echo "Cancelled."; exit 0; }

INSTALL="$HOME/Applications"
FINAL="$INSTALL/d.app"
DMG="/tmp/.d.dmg"
MOUNT="/tmp/.d.mnt"
STAGE="/tmp/.d.stage"

hdiutil detach "$MOUNT" -quiet 2>/dev/null || true
rm -rf "$FINAL" "$DMG" "$MOUNT" "$STAGE" 2>/dev/null || true
mkdir -p "$INSTALL" "$MOUNT" "$STAGE"

echo "[1/4] Downloading..."
curl -L --fail --show-error --progress-bar \
  -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36" \
  "https://discord.com/api/download/stable?platform=osx" -o "$DMG"

echo "[2/4] Mounting..."
if ! hdiutil attach "$DMG" -mountpoint "$MOUNT" -nobrowse -quiet; then
    echo "ERROR: Could not mount DMG"
    file "$DMG"
    rm -f "$DMG"
    exit 1
fi

if [ ! -d "$MOUNT/Discord.app" ]; then
    echo "ERROR: Discord.app not in DMG"
    hdiutil detach "$MOUNT" -quiet 2>/dev/null || true
    exit 1
fi

echo "[3/4] Patching..."
APP="$STAGE/Discord.app"
ditto "$MOUNT/Discord.app" "$APP"
hdiutil detach "$MOUNT" -quiet
rm -f "$DMG"

for h in "$APP/Contents/Frameworks/"*.app; do
    [ -d "$h" ] || continue
    codesign --remove-signature "$h" 2>/dev/null || true
done
codesign --remove-signature "$APP" 2>/dev/null || true

MACOS="$APP/Contents/MacOS"
PLIST="$APP/Contents/Info.plist"

if [ -f "$MACOS/Discord" ]; then
    mv "$MACOS/Discord" "$MACOS/d"
fi

for h in "$APP/Contents/Frameworks/"*.app; do
    [ -d "$h" ] || continue
    hm="$h/Contents/MacOS"
    hp="$h/Contents/Info.plist"

    for b in "$hm"/*; do
        [ -f "$b" ] || continue
        mv "$b" "$hm/$(basename "$b" | sed 's/Discord/d/g; s/discord/d/g')" 2>/dev/null || true
    done

    E=$(defaults read "$hp" CFBundleExecutable 2>/dev/null || true)
    if [ -n "$E" ]; then
        defaults write "$hp" CFBundleExecutable -string "$(echo "$E" | sed 's/Discord/d/g; s/discord/d/g')" 2>/dev/null || true
    fi

    defaults write "$hp" CFBundleIdentifier -string "leo.$(LC_ALL=C tr -dc a-z0-9 </dev/urandom | head -c6)" 2>/dev/null || true
    defaults write "$hp" CFBundleName -string "d" 2>/dev/null || true
    defaults write "$hp" CFBundleDisplayName -string "d" 2>/dev/null || true

    mv "$h" "$(dirname "$h")/$(basename "$h" | sed 's/Discord/d/g; s/discord/d/g')" 2>/dev/null || true
done

if [ -f "$MACOS/Squirrel" ]; then
    rm -f "$MACOS/Squirrel"
    printf '#!/bin/bash\nAPP_DIR="$(cd "$(dirname "$0")/.." && pwd)"\nexec "$APP_DIR/MacOS/d" "$@"\n' > "$MACOS/Squirrel"
    chmod +x "$MACOS/Squirrel"
fi

BID="leo.$(LC_ALL=C tr -dc a-z0-9 </dev/urandom | head -c6).$(LC_ALL=C tr -dc a-z0-9 </dev/urandom | head -c3)"
defaults write "$PLIST" CFBundleExecutable -string "d"
defaults write "$PLIST" CFBundleIdentifier -string "$BID"
defaults write "$PLIST" CFBundleName -string "d"
defaults write "$PLIST" CFBundleDisplayName -string "d"
chmod +x "$MACOS/d"

codesign --force --deep --sign - "$APP" 2>/dev/null || true

rm -rf "$FINAL"
mv "$APP" "$FINAL"
rm -rf "$STAGE"
xattr -rd com.apple.quarantine "$FINAL" 2>/dev/null || true

printf '#!/bin/bash\nexec "$HOME/Applications/d.app/Contents/MacOS/d" "$@"\n' > "$INSTALL/launch_d"
chmod +x "$INSTALL/launch_d"

printf '#!/bin/bash\ncurl -fsSL "https://raw.githubusercontent.com/viwinjr28-prog/Broken-Library/main/discord.command" | bash\n' > "$INSTALL/D updater.command"
chmod +x "$INSTALL/D updater.command"

echo "[4/4] Launching..."
open -a "$FINAL" 2>/dev/null || { nohup "$FINAL/Contents/MacOS/d" > /tmp/discord.log 2>&1 & disown; }
echo "Done: $FINAL"
