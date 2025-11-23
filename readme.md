# OpenVPN + Reverse Proxy Server Setup

This repository automates deployment of an OpenVPN server with static client IPs, an Nginx reverse proxy, and dynamic DNS updates via No‑IP.

---

## 📦 Prerequisites
- A Debian/Ubuntu VPS (tested on Debian 12/13, Ubuntu 22.04)
- Root access
- A [No‑IP](https://www.noip.com/) account for dynamic DNS
- Optional: your own domain (to create clean subdomains)

---

## 🚀 Workflow Overview

1. **Clone the repository** onto your VPS:
   ```bash
   git clone git@github.com:x86david/openvpn-docker.git
   cd openvpn-docker
   ```

2. **Make all scripts executable**:
   ```bash
   find ./ -type f -name "*.sh" -exec chmod +x {} \;
   ```

3. **Generate server keys** (done once per server):
   ```bash
   ./scripts/gen-keys-local.sh
   ```
   This creates the PKI under `./volume/pki` and generates server certificates.  
   ⚠️ In production, generate keys directly on the server to avoid committing private keys to a public repo.

4. **Run the server setup script**:
   ```bash
   ./server-setup.sh
   ```
   This script:
   - Installs Docker + Compose
   - Configures firewall rules (`ufw.sh`)
   - Generates keys if missing
   - Starts OpenVPN and Nginx via Docker Compose
   - Installs and configures No‑IP (`noip.sh`)

5. **Configure static IPs for clients**  
   Inside the `ccd/` directory, create a file named after the client (matching the CN used when generating its certificate).  
   Example for client **webserver1**:
   ```
   # ccd/webserver1
   ifconfig-push 10.9.0.99 255.255.255.0
   ```
   This ensures `webserver1` always gets IP `10.9.0.99` when connecting.

6. **Create client profiles**:
   ```bash
   ./clients/create-client.sh alice
   ```
   This generates `clients/alice/alice.ovpn`.  
   Edit the `.ovpn` file to replace the hardcoded IP with your DDNS hostname:
   ```diff
   - remote 127.0.0.1 1194
   + remote x86david.ddns.net 1194
   ```

7. **Distribute `.ovpn` files** to client devices.

---

## 🌐 Reverse Proxy Setup

- Edit `nginx.conf` to add backend services. Example:

```nginx
http {
    server {
        listen 80;
        server_name x86david.ddns.net;

        location / {
            proxy_pass http://10.9.0.99:80;   # webserver1
        }
    }

    server {
        listen 80;
        server_name webserver2.x86david.com;

        location / {
            proxy_pass http://10.9.0.100:80;  # webserver2
        }
    }
}
```

- Restart the proxy container:
  ```bash
  docker restart vpn-proxy
  ```

---

## 🔑 Static IPs for Clients (CCD)

- Each client can be assigned a static VPN IP using the **CCD (Client Config Directory)**.  
- File name = client common name (CN).  
- Example:
  ```
  ccd/webserver1 → ifconfig-push 10.9.0.99 255.255.255.0
  ccd/webserver2 → ifconfig-push 10.9.0.100 255.255.255.0
  ```
- Nginx then proxies requests to these fixed IPs.

---

## 🛡️ Firewall Rules

The `ufw.sh` script:
- Enables IP forwarding
- Flushes old rules
- Sets NAT for VPN + Docker
- Allows inbound:
  - SSH (22/tcp)
  - VPN (1194/udp)
  - HTTP (80/tcp)
  - HTTPS (443/tcp)

Rules are saved with `netfilter-persistent`.

---

## ☁️ Cloud Deployment Notes

If deploying to **Vultr** or **Google Cloud Compute Engine**, you must also open the necessary ports in the cloud provider’s firewall/security group:

- **22/tcp** → SSH access
- **80/tcp** → HTTP (reverse proxy)
- **443/tcp** → HTTPS (reverse proxy, optional)
- **1194/udp** → OpenVPN

Example (GCP):
```bash
gcloud compute firewall-rules create allow-vpn \
  --allow tcp:22,tcp:80,tcp:443,udp:1194 \
  --network default
```

Example (Vultr):
- Go to **Server → Firewall Group**
- Add inbound rules for ports 22, 80, 443 (TCP) and 1194 (UDP)

---

## 📂 Repository Structure
```
.
├── ccd/                  # Client config directory (static IPs)
│   └── webserver1        # Example: ifconfig-push 10.9.0.99 255.255.255.0
├── clients/              # Client creation scripts + profiles
├── docker-compose.yaml   # Compose services (OpenVPN + Nginx)
├── Dockerfile            # OpenVPN server image
├── nginx.conf            # Reverse proxy config
├── scripts/              # Helper scripts (keys, startup, entrypoint)
├── server.conf           # OpenVPN server config
├── server-setup.sh       # Main setup script
├── ufw.sh                # Firewall setup
├── noip.sh               # No-IP client installer
├── volume/               # Keys and PKI storage
└── .env                  # Environment variables (VPN_PORT, VPN_PROTO, VPN_IP)
```

---

## 👉 Typical Workflow

1. Clone the repo:
   ```bash
   git clone git@github.com:x86david/openvpn-docker.git
   cd openvpn-docker
   ```

2. Make scripts executable:
   ```bash
   find ./ -type f -name "*.sh" -exec chmod +x {} \;
   ```

3. Generate server keys:
   ```bash
   ./scripts/gen-keys-local.sh
   ```

4. Run server setup:
   ```bash
   ./server-setup.sh
   ```

5. Configure static IPs in `ccd/`:
   ```
   echo "ifconfig-push 10.9.0.99 255.255.255.0" > ccd/webserver1
   ```

6. Create clients:
   ```bash
   ./clients/create-client.sh bob
   ```

7. Edit `.ovpn` to use your DDNS hostname:
   ```diff
   - remote 127.0.0.1 1194
   + remote x86david.ddns.net 1194
   ```

8. Add Nginx proxy rules for each client IP.

9. Ensure cloud firewall allows ports 22, 80, 443, 1194.

---

## 🛡️ Security Notes
- Never commit private keys (`volume/pki/private/*`) to a public repo.
- Generate keys on the server, not locally, for production.
- Use Let’s Encrypt to enable HTTPS (`443`) for your proxy.
- For multiple SFTP backends, use different ports or user accounts — SSH cannot multiplex by hostname.

---
