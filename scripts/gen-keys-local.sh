#!/bin/bash
set -e

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
KEYS_DIR="$BASE_DIR/volume"
PKI_DIR="$KEYS_DIR/pki"
EASYRSA_BIN="/usr/share/easy-rsa/easyrsa"
TA_KEY_PATH="$KEYS_DIR/ta.key"

echo "🔧 Generating keys in: $KEYS_DIR"
echo "BASE_DIR=$BASE_DIR"
echo "PKI_DIR=$PKI_DIR"

mkdir -p "$PKI_DIR"
cd "$KEYS_DIR"

[ -f "$TA_KEY_PATH" ] || openvpn --genkey --secret "$TA_KEY_PATH"

export EASYRSA_BATCH=1
export EASYRSA_REQ_CN="OpenVPN-Server"

[ -d "$PKI_DIR/private" ] || "$EASYRSA_BIN" init-pki
[ -f "$PKI_DIR/ca.crt" ] || "$EASYRSA_BIN" build-ca nopass
[ -f "$PKI_DIR/issued/server.crt" ] || "$EASYRSA_BIN" build-server-full server nopass
[ -f "$PKI_DIR/dh.pem" ] || "$EASYRSA_BIN" gen-dh

chown "$(id -un)":"$(id -gn)" -R "$KEYS_DIR" || true

echo "✅ Server keys generated in $KEYS_DIR"
