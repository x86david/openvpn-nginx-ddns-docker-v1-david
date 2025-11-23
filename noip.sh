#!/bin/bash
set -e

echo "🌐 Installing No-IP client from source..."

cd /usr/local/src
wget -q http://www.no-ip.com/client/linux/noip-duc-linux.tar.gz -O noip-duc-linux.tar.gz
tar xf noip-duc-linux.tar.gz
cd noip-2.1.9-1/binaries

ARCH=$(uname -m)
if [ "$ARCH" = "x86_64" ]; then
  cp noip2-x86_64 /usr/local/bin/noip2
else
  cp noip2-i686 /usr/local/bin/noip2
fi
chmod 755 /usr/local/bin/noip2

echo "⚙️ Creating systemd service for noip2..."
cat <<EOF >/etc/systemd/system/noip2.service
[Unit]
Description=No-IP Dynamic DNS Update Client
After=network.target

[Service]
ExecStart=/usr/local/bin/noip2 -c /usr/local/etc/no-ip2.conf
Restart=always

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload

echo "🔑 Launching interactive No-IP configuration..."
# This opens the wizard and the user enters their account details
/usr/local/bin/noip2 -C

echo "▶️ Starting noip2 service..."
systemctl enable --now noip2

echo "✅ No-IP installed, configured, and systemd service active"
