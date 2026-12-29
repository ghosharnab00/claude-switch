#!/bin/sh
# Installs cc-same (if you do not have it) and the Claude Switch menu bar button.
set -eu
cd "$(dirname "$0")"

CC_SAME_VERSION="0.1.16"
APP="$HOME/Applications/Claude Switch.app"

fail() { echo "Error: $*" >&2; exit 1; }

[ "$(uname -s)" = "Darwin" ] || fail "Claude Switch is for macOS."
[ -d /Applications/Claude.app ] || echo "Note: /Applications/Claude.app not found. Install the Claude desktop app before switching."
xcode-select -p >/dev/null 2>&1 || fail "Apple's Command Line Tools are needed. Run: xcode-select --install"

CC_SAME=""
for c in "$HOME/.local/bin/cc-same" "$HOME/.cargo/bin/cc-same" /opt/homebrew/bin/cc-same /usr/local/bin/cc-same; do
  if [ -x "$c" ]; then CC_SAME="$c"; break; fi
done

if [ -z "$CC_SAME" ]; then
  case "$(uname -m)" in
    arm64)  ARCH="arm64"; SHA="fd80a8f922b134cb75a7ca26eff9dfe8574ac5471499499194282f65d7474cba" ;;
    x86_64) ARCH="x64";   SHA="3a5885a536ff01f227a16092d09065a1edf4cbdfccb662a0a4b9e6bdd3f032a6" ;;
    *) fail "Unsupported processor: $(uname -m)" ;;
  esac
  TMP="$(mktemp -d)"
  trap 'rm -rf "$TMP"' EXIT
  URL="https://github.com/songkeys/cc-same/releases/download/v$CC_SAME_VERSION/cc-same-cli-$CC_SAME_VERSION-macos-$ARCH.tar.gz"
  echo "Downloading cc-same $CC_SAME_VERSION by Songkeys (MIT license) from $URL"
  curl -fsSL -o "$TMP/cc-same.tar.gz" "$URL"
  echo "$SHA  $TMP/cc-same.tar.gz" | shasum -a 256 -c - >/dev/null || fail "The download does not match the expected checksum. Nothing was installed."
  mkdir "$TMP/x"
  tar -xzf "$TMP/cc-same.tar.gz" -C "$TMP/x"
  BIN="$(find "$TMP/x" -type f -name cc-same | head -n 1)"
  [ -n "$BIN" ] || fail "cc-same was not inside the download."
  mkdir -p "$HOME/.local/bin"
  CC_SAME="$HOME/.local/bin/cc-same"
  cp "$BIN" "$CC_SAME"
  chmod 755 "$CC_SAME"
fi

echo "Building Claude Switch..."
mkdir -p "$APP/Contents/MacOS"
swiftc -O ClaudeSwitch.swift -o "$APP/Contents/MacOS/ClaudeSwitch"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>io.github.ghosharnab00.claude-switch</string>
  <key>CFBundleName</key><string>Claude Switch</string>
  <key>CFBundleExecutable</key><string>ClaudeSwitch</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$APP"

SYNC_AGENT="$HOME/Library/LaunchAgents/io.github.songkeys.cc-same.plist"
if [ ! -f "$SYNC_AGENT" ]; then
  echo "Setting up cc-same background sync. It lists what it will do: type y and press Return to accept."
  "$CC_SAME" install || true
fi

pkill -x ClaudeSwitch 2>/dev/null || true
open "$APP"
echo "Done. Look for the person icon in your menu bar."
if [ ! -f "$SYNC_AGENT" ]; then
  echo "Note: chats are NOT syncing yet. Turn it on with: \"$CC_SAME\" install"
fi
