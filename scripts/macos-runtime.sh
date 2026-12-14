#!/bin/sh
# Install the upstream SDL2 runtime for this user.
set -eu
dest="$HOME/Library/Frameworks"
if [ -e "$dest/SDL2.framework" ] || [ -e /Library/Frameworks/SDL2.framework ]; then
    echo 'SDL2.framework is already installed.'
    exit 0
fi
work=$(mktemp -d)
trap 'hdiutil detach "$work/image" >/dev/null 2>&1 || true; rm -f "$work/SDL2.dmg"; rmdir "$work" 2>/dev/null || true' EXIT
curl -fsSL --retry 3 https://github.com/libsdl-org/SDL/releases/download/release-2.32.10/SDL2-2.32.10.dmg -o "$work/SDL2.dmg"
echo "4a7ac31640d70214e848f994be8a12849c0f97918a7e6c2e27a40036166d1a7f  $work/SDL2.dmg" | shasum -a 256 -c -
hdiutil attach -readonly -nobrowse -mountpoint "$work/image" "$work/SDL2.dmg"
mkdir -p "$dest"
ditto "$work/image/SDL2.framework" "$dest/SDL2.framework"
echo 'Run with DYLD_FRAMEWORK_PATH="$HOME/Library/Frameworks" if installed for your user only.'
