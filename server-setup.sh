#!/bin/bash
set -e

echo "🚀 Installing dependencies on the server..."

# Update base packages
apt update -y
apt upgrade -y
apt install -y ca-certificates curl gnupg git openssh-client build-essential tar wget

# Reset official Docker repository
echo "🔑 Configuring official Docker repository..."
rm -f /etc/apt/sources.list.d/docker.list   # remove broken file if it exists
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
chmod 0644 /etc/apt/keyrings/docker.gpg

# Detect distribution and codename
. /etc/os-release
if [ "$ID" = "ubuntu" ]; then
  CODENAME=${VERSION_CODENAME:-jammy}
else
  # Debian 12 = bookworm, Debian 13 = trixie
  CODENAME=${VERSION_CODENAME:-bookworm}
fi

echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/${ID} ${CODENAME} stable" \
  | tee /etc/apt/sources.list.d/docker.list > /dev/null

apt update -y

# Install Docker and Compose plugin from official repository
echo "🐳 Installing Docker and Docker Compose..."
apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Enable and start Docker
systemctl enable --now docker

# --- Firewall setup with UFW ---
echo "🛡️ Configuring firewall with UFW..."
bash ./ufw.sh

# --- SSH key setup for GitHub ---
SSH_DIR="/root/.ssh"
KEY_FILE="$SSH_DIR/id_ed25519"

if [ ! -f "$KEY_FILE" ]; then
  echo "🔑 Generating SSH key in $SSH_DIR..."
  mkdir -p $SSH_DIR
  chmod 700 $SSH_DIR
  ssh-keygen -t ed25519 -C "github-key" -f $KEY_FILE -N ""
  echo "✅ SSH key generated"
  echo "🔐 Copy this public key into GitHub (Settings → SSH and GPG keys → New SSH key):"
  cat $KEY_FILE.pub
  echo ""
  read -p "⏸️ Press ENTER once you have added the key in GitHub..."
else
  echo "📂 An SSH key already exists at $KEY_FILE, skipping generation"
fi

# Test SSH connection with GitHub (does not stop script if it fails)
echo "🔍 Testing SSH connection with GitHub..."
ssh -T git@github.com || true

# --- Skip cloning, assume we are already inside the repo ---
echo "📂 Using repository already cloned at $(pwd)"

# Set execution permissions for repo scripts
echo "⚙️ Setting execution permissions for scripts..."
find ./ -type f -name "*.sh" -exec chmod +x {} \;

# Generate keys before starting the container
echo "🔑 Generating keys with EasyRSA..."
./scripts/gen-keys-local.sh

# Start the service with Docker Compose
echo "🐳 Starting OpenVPN and reverse proxy with Docker Compose..."
docker compose up -d

echo "✅ OpenVPN deployed on the server"
echo "👉 Use ./clients/create-client.sh <user> to generate .ovpn profiles"
echo "👉 Edit nginx.conf and restart the proxy container to add internal services"

# --- Run No-IP setup script at the end ---
echo "🌐 Running No-IP installation script..."
bash ./noip.sh

echo "✅ Server fully configured with No-IP"
