#!/bin/bash
set -e

USERNAME="$1"
VPN_IP="${VPN_IP:-127.0.0.1}"
VPN_PORT="${VPN_PORT:-1194}"
VPN_PROTO="${VPN_PROTO:-udp}"

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PKI_DIR="$BASE_DIR/volume/pki"
TA_KEY="$BASE_DIR/volume/ta.key"
CLIENT_DIR="$BASE_DIR/clients/$USERNAME"

if [ -z "$USERNAME" ]; then
  echo "❌ Usage: $0 <username>"
  exit 1
fi

mkdir -p "$CLIENT_DIR"

EASYRSA_BIN="/usr/share/easy-rsa/easyrsa"
export EASYRSA_BATCH=1
export EASYRSA_REQ_CN="$USERNAME"
export EASYRSA_PKI="$PKI_DIR"

"$EASYRSA_BIN" build-client-full "$USERNAME" nopass

cp "$PKI_DIR/private/${USERNAME}.key" "$CLIENT_DIR/"
cp "$PKI_DIR/issued/${USERNAME}.crt" "$CLIENT_DIR/"
cp "$PKI_DIR/ca.crt" "$CLIENT_DIR/"

# Base profile with variable expansion
cat > "$CLIENT_DIR/${USERNAME}.ovpn" <<OVPN
client
dev tun
proto $VPN_PROTO
remote $VPN_IP $VPN_PORT
nobind
persist-key
persist-tun

data-ciphers AES-256-GCM:AES-128-GCM:CHACHA20-POLY1305
data-ciphers-fallback AES-256-GCM
auth SHA256

remote-cert-tls server
verify-x509-name OpenVPN-Server name

redirect-gateway def1
dhcp-option DNS 1.1.1.1
dhcp-option DNS 8.8.8.8
OVPN

{
  echo "<ca>"
  cat "$CLIENT_DIR/ca.crt"
  echo "</ca>"
  echo "<cert>"
  cat "$CLIENT_DIR/${USERNAME}.crt"
  echo "</cert>"
  echo "<key>"
  cat "$CLIENT_DIR/${USERNAME}.key"
  echo "</key>"
} >> "$CLIENT_DIR/${USERNAME}.ovpn"

if [ -f "$TA_KEY" ]; then
  echo "<tls-crypt>" >> "$CLIENT_DIR/${USERNAME}.ovpn"
  cat "$TA_KEY" >> "$CLIENT_DIR/${USERNAME}.ovpn"
  echo "</tls-crypt>" >> "$CLIENT_DIR/${USERNAME}.ovpn"
fi

echo "✅ OVPN profile for '$USERNAME' created at $CLIENT_DIR/${USERNAME}.ovpn"
