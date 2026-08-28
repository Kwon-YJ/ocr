#!/usr/bin/env bash
set -uo pipefail

# External access setup for OCR server on port 8015
# Detects local IP and attempts UPnP port forwarding on the router.

PORT="${OCR_SERVER_PORT:-8015}"
LOCAL_IP="$(ifconfig | grep 'inet ' | grep -v '127.0.0.1' | awk '{print $2}' | grep '^172\.30\.' | head -n1)"

if [[ -z "$LOCAL_IP" ]]; then
    LOCAL_IP="$(ifconfig | grep 'inet ' | grep -v '127.0.0.1' | awk '{print $2}' | head -n1)"
fi

if [[ -z "$LOCAL_IP" ]]; then
    echo "Failed to detect local IP address."
    exit 1
fi

echo "Detected local IP: $LOCAL_IP"
echo "Target port: $PORT"
echo ""

if ! command -v upnpc >/dev/null 2>&1; then
    echo "miniupnpc is not installed. Install it with:"
    echo "  brew install miniupnpc"
    exit 1
fi

echo "Current UPnP port forwarding list:"
upnpc -m en0 -l || true
echo ""

UPNP_OK=false
echo "Adding UPnP port forwarding: external $PORT -> $LOCAL_IP:$PORT (TCP)"
if upnpc -m en0 -a "$LOCAL_IP" "$PORT" "$PORT" TCP; then
    echo "Port forwarding added successfully."
    UPNP_OK=true
else
    echo "WARNING: Failed to add UPnP port forwarding."
    echo "Possible causes:"
    echo "  - Router UPnP is disabled. Enable it in router admin (http://172.30.1.254)."
    echo "  - VPN/tunnel interface (e.g. Tailscale) is intercepting multicast traffic."
    echo "  - Mac is not connected to the router directly."
    echo ""
    echo "You can still set up manual port forwarding in the router:"
    echo "  external $PORT TCP -> $LOCAL_IP:$PORT"
fi

echo ""
echo "Installing LaunchAgent for automatic port forwarding recovery..."
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
PLIST_PATH="$LAUNCH_AGENTS_DIR/com.user.ocr-server.portforward.plist"
mkdir -p "$LAUNCH_AGENTS_DIR"

cat > "$PLIST_PATH" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.user.ocr-server.portforward</string>
    <key>ProgramArguments</key>
    <array>
        <string>/opt/homebrew/bin/upnpc</string>
        <string>-m</string>
        <string>en0</string>
        <string>-a</string>
        <string>$LOCAL_IP</string>
        <string>$PORT</string>
        <string>$PORT</string>
        <string>TCP</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>StartInterval</key>
    <integer>3600</integer>
    <key>StandardErrorPath</key>
    <string>/tmp/ocr-server-portforward.err</string>
    <key>StandardOutPath</key>
    <string>/tmp/ocr-server-portforward.log</string>
</dict>
</plist>
EOF

launchctl unload "$PLIST_PATH" 2>/dev/null || true
launchctl load "$PLIST_PATH"

echo "LaunchAgent loaded: $PLIST_PATH"
echo ""

PUBLIC_IP="$(curl -s https://ifconfig.me)"
echo "Public IP: $PUBLIC_IP"
echo ""

VENV_PYTHON="$(cd "$(dirname "$0")/.." && pwd)/.venv/bin/python3.11"
echo "To allow macOS firewall traffic, run one of:"
echo "  sudo /usr/libexec/ApplicationFirewall/socketfilterfw --add \"$VENV_PYTHON\""
echo "  sudo /usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate off"
echo ""

if [[ "$UPNP_OK" == true ]]; then
    echo "Test external access with:"
    echo "  curl -X POST http://$PUBLIC_IP:$PORT/ocr -F 'file=@test_images/sample.png'"
else
    echo "After enabling UPnP or manual port forwarding, test with:"
    echo "  curl -X POST http://$PUBLIC_IP:$PORT/ocr -F 'file=@test_images/sample.png'"
fi
