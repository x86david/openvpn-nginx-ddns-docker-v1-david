#!/bin/bash
echo "🔧 Enabling IP forwarding..."
sysctl -w net.ipv4.ip_forward=1
sysctl -w net.ipv6.conf.all.forwarding=1

EXT_IF=$(ip route | grep default | awk '{print $5}')
iptables -t nat -C POSTROUTING -s 10.9.0.0/24 -o "$EXT_IF" -j MASQUERADE 2>/dev/null || \
iptables -t nat -A POSTROUTING -s 10.9.0.0/24 -o "$EXT_IF" -j MASQUERADE

echo "✅ NAT configured."
