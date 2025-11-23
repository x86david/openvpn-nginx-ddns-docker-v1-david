#!/bin/bash
set -e

KEY_DIR="/etc/openvpn/keys"
PKI_DIR="$KEY_DIR/pki"
CONF_FILE="/etc/openvpn/server.conf"

REQUIRED_FILES=(
  "$PKI_DIR/ca.crt"
  "$PKI_DIR/issued/server.crt"
  "$PKI_DIR/private/server.key"
  "$PKI_DIR/dh.pem"
  "$KEY_DIR/ta.key"
  "$CONF_FILE"
)

echo "🔍 Checking required keys..."
for FILE in "${REQUIRED_FILES[@]}"; do
  [ -f "$FILE" ] || { echo "❌ Missing: $FILE"; exit 1; }
done

/scripts/vpn-startup.sh

echo "🚀 Starting OpenVPN..."
exec openvpn --config "$CONF_FILE"
