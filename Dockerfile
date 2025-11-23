# Use Debian stable-slim as base
FROM debian:stable-slim

# Install required packages
RUN apt-get update && apt-get install -y \
    openvpn \
    easy-rsa \
    iproute2 \
    iptables \
    bash \
    coreutils \
    && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /etc/openvpn

# Copy configuration and scripts
COPY server.conf /etc/openvpn/
COPY volume/ /etc/openvpn/keys/
COPY scripts/entrypoint.sh /entrypoint.sh
COPY scripts/vpn-startup.sh /scripts/vpn-startup.sh
COPY scripts/gen-keys-local.sh /scripts/gen-keys-local.sh
COPY clients/create-client.sh /clients/create-client.sh

# Make scripts executable
RUN chmod +x /entrypoint.sh /scripts/*.sh /clients/*.sh

# Expose OpenVPN UDP port
EXPOSE 1194/udp

# Entrypoint script
ENTRYPOINT ["/entrypoint.sh"]
