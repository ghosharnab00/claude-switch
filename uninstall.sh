#!/bin/sh
# Removes the menu bar button. cc-same and your chats stay as they are.
pkill -x ClaudeSwitch 2>/dev/null || true
rm -rf "$HOME/Applications/Claude Switch.app"
echo "Claude Switch removed."
echo "To also stop cc-same's background sync, run: cc-same uninstall"
