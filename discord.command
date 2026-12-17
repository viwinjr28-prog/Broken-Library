#!/bin/bash
set -e

printf "\nDiscord Installer (d.app)\nInstall and launch? [y/N] "
read -r ans < /dev/tty
[[ "$ans" =~ ^[Yy]$ ]] || { echo "Cancelled."; exit 0; }

INSTALL="$HOME/Applications"
APP="$INSTALL/d.app"
DMG="/tmp/.d.dmg"
MNT="/tmp/.d.mnt"
STAGE="/tmp/.d.stage"

rm -rf "$APP" "$DMG" "$MNT" "$STAGE"
hdiutil detach "$MNT" -quiet 2>/dev/null || true
mkdir -p "$INSTALL" "$MNT" "$STAGE"

echo "Downloading..."
curl -L --fail --progress-bar "https://discord.com/api/download/stable?platform=osx" -o "$DMG"

echo "Mounting..."
hdiutil attach "$DMG" -mountpoint "$MNT" -nobrowse -quiet
[ -d "$MNT/Discord.app" ] || { hdiutil detach "$MNT" -quiet; echo "Bad DMG"; exit 1; }

A="$STAGE/Discord.app"
ditto "$MNT/Discord.app" "$A"
hdiutil detach "$MNT" -quiet
rm -f "$DMG"

echo "Patching..."
for h in "$A/Contents/Frameworks/"*.app; do
    [ -d "$h" ] && codesign --remove-signature "$h" 2>/dev/null || true
done
codesign --remove-signature "$A" 2>/dev/null || true

mv "$A/Contents/MacOS/Discord" "$A/Contents/MacOS/d" 2>/dev/null || true
rm -f "$A/Contents/MacOS/Squirrel"
printf '#!/bin/bash\nexec "$(cd "$(dirname "$0")/.." && pwd)/MacOS/d" "$@"\n' > "$A/Contents/MacOS/Squirrel"
chmod +x "$A/Contents/MacOS/Squirrel" "$A/Contents/MacOS/d"

for h in "$A/Contents/Frameworks/"*.app; do
    [ -d "$h" ] || continue
    for b in "$h/Contents/MacOS/"*; do
        [ -f "$b" ] && mv "$b" "$(dirname "$b")/$(basename "$b" | sed 's/Discord/d/g;s/discord/d/g')"
    done
    P="$h/Contents/Info.plist"
    E=$(defaults read "$P" CFBundleExecutable 2>/dev/null || true)
    [ -n "$E" ] && defaults write "$P" CFBundleExecutable -string "$(echo "$E" | sed 's/Discord/d/g;s/discord/d/g')"
    defaults write "$P" CFBundleIdentifier -string "leo.$(LC_ALL=C tr -dc a-z0-9 </dev/urandom | head -c6)"
    defaults write "$P" CFBundleName -string "d"
    defaults write "$P" CFBundleDisplayName -string "d"
    mv "$h" "$(dirname "$h")/$(basename "$h" | sed 's/Discord/d/g;s/discord/d/g')"
done

P="$A/Contents/Info.plist"
defaults write "$P" CFBundleExecutable -string "d"
defaults write "$P" CFBundleIdentifier -string "leo.$(LC_ALL=C tr -dc a-z0-9 </dev/urandom | head -c6).$(LC_ALL=C tr -dc a-z0-9 </dev/urandom | head -c3)"
defaults write "$P" CFBundleName -string "d"
defaults write "$P" CFBundleDisplayName -string "d"

codesign --force --deep --sign - "$A" 2>/dev/null || codesign --force --sign - "$A"

mv "$A" "$APP"
rm -rf "$STAGE"
xattr -rd com.apple.quarantine "$APP" 2>/dev/null || true

printf '#!/bin/bash\nexec "$HOME/Applications/d.app/Contents/MacOS/d" "$@"\n' > "$INSTALL/launch_d"
chmod +x "$INSTALL/launch_d"

printf "\nLaunching in "
for i in 5 4 3 2 1; do printf "%s " "$i"; sleep 1; done
printf "\n"

open -a "$APP" 2>/dev/null || { nohup "$APP/Contents/MacOS/d" > /tmp/d.log 2>&1 & disown; }
echo "Done: $APP"
