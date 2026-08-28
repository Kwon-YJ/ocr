#!/usr/bin/env bash
set -euo pipefail

PORT="${OCR_SERVER_PORT:-8015}"
PLIST_PATH="$HOME/Library/LaunchAgents/com.user.ocr-server.portforward.plist"

echo "Unloading LaunchAgent..."
launchctl unload "$PLIST_PATH" 2>/dev/null || true
rm -f "$PLIST_PATH"

echo "Removing UPnP port forwarding for port $PORT..."
upnpc -d "$PORT" TCP || true

echo "Done."
