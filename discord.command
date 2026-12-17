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
curl -L --fail --progress-bar \
  -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36" \
  "https://discord.com/api/download/stable?platform=osx" -o "$DMG"

echo "[2/4] Mounting..."
hdiutil attach "$DMG" -mountpoint "$MOUNT" -nobrowse -quiet
[ -d "$MOUNT/Discord.app" ] || { echo "ERROR: Invalid DMG"; file "$DMG"; exit 1; }

echo "[3/4] Patching..."
APP="$STAGE/Discord.app"
ditto "$MOUNT/Discord.app" "$APP"
hdiutil detach "$MOUNT" -quiet
rm -f "$DMG"

codesign --remove-signature "$APP" 2>/dev/null || true
MACOS="$APP/Contents/MacOS"
PLIST="$APP/Contents/Info.plist"

[ -f "$MACOS/Discord" ] && mv "$MACOS/Discord" "$MACOS/d"

for h in "$APP/Contents/Frameworks/"*.app; do
    [ -d "$h" ] || continue
    hm="$h/Contents/MacOS"
    hp="$h/Contents/Info.plist"
    for b in "$hm"/*; do
        [ -f "$b" ] || continue
        mv "$b" "$hm/$(basename "$b" | sed 's/Discord/d/g; s/discord/d/g')" 2>/dev/null || true
    done
    E=$(defaults read "$hp" CFBundleExecutable 2>/dev/null || true)
    [ -n "$E" ] && defaults write "$hp" CFBundleExecutable -string "$(echo "$E" | sed 's/Discord/d/g; s/discord/d/g')" 2>/dev/null || true
    defaults write "$hp" CFBundleIdentifier -string "leo.$(LC_ALL=C tr -dc a-z0-9 </dev/urandom | head -c6)" 2>/dev/null || true
    defaults write "$hp" CFBundleName -string "d" 2>/dev/null || true
    defaults write "$hp" CFBundleDisplayName -string "d" 2>/dev/null || true
    mv "$h" "$(dirname "$h")/$(basename "$h" | sed 's/Discord/d/g; s/discord/d/g')" 2>/dev/null || true
done

[ -f "$MACOS/Squirrel" ] && {
    rm -f "$MACOS/Squirrel"
    printf '#!/bin/bash\nAPP_DIR="$(cd "$(dirname "$0")/.." && pwd)"\nexec "$APP_DIR/MacOS/d" "$@"\n' > "$MACOS/Squirrel"
    chmod +x "$MACOS/Squirrel"
}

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

echo "[4/4] Launching..."
open -a "$FINAL" 2>/dev/null || { nohup "$FINAL/Contents/MacOS/d" > /tmp/discord.log 2>&1 & disown; }
echo "Done: $FINAL"
