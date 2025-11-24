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
   git clone git@github.com:x86david/openvpn-nginx-ddns-docker-v1-david.git
   cd openvpn-nginx-ddns-docker-v1-david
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

5. **Create a client profile**  
   Example for client **webserver1**:
   ```bash
   ./clients/create-client.sh webserver1
   ```
   This generates `clients/webserver1/webserver1.ovpn`.  
   Edit the `.ovpn` file to replace the hardcoded IP with your DDNS hostname:
   ```diff
   - remote 127.0.0.1 1194
   + remote x86david.ddns.net 1194
   ```

6. **Configure static IPs for the client**  
   Inside the `ccd/` directory, create a file named after the client (matching the CN used when generating its certificate).  
   Example for **webserver1**:
   ```
   # ccd/webserver1
   ifconfig-push 10.9.0.99 255.255.255.0
   ```
   This ensures `webserver1` always gets IP `10.9.0.99` when connecting.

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
   git clone git@github.com:x86david/openvpn-nginx-ddns-docker-v1-david.git
   cd openvpn-nginx-ddns-docker-v1-david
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

5. Create client:
   ```bash
   ./clients/create-client.sh webserver1
   ```

6. Configure static IP:
   ```bash
   echo "ifconfig-push 10.9.0.99 255.255.255.0" > ccd/webserver1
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

## 🧪 Testing Inside a VM

You can run this setup inside a **virtual machine (VM)** instead of directly on a VPS to test everything locally before deploying. This is very useful for experimenting, but there are a few things to keep in mind:

### Changing VM IPs
- Your VM’s LAN IP may change when you restart it, especially if your router assigns addresses dynamically via DHCP.  
- If the VM’s IP changes, your VPN clients will need to update the `remote` line in their `.ovpn` profile or in the OpenVPN client service configuration.  
- To avoid this, configure a **static IP** for your VM.

### Static IP Configuration
- Assign your VM a static IP address that is **outside the DHCP range** of your LAN router.  
- Example: If your router hands out addresses from `192.168.1.100` to `192.168.1.200`, you could set your VM to `192.168.1.50`.  
- This ensures the VM always has the same IP and your VPN clients don’t need constant updates.

### Traffic Routing Through VPN
- Once connected, **all client traffic passes through the VM VPN**.  
- You can verify this with a traceroute:
  ```bash
  traceroute 8.8.8.8
  ```
  The first hop should be your VPN gateway (`10.9.0.1` in this setup).  
- This confirms that traffic is being tunneled through the VPN.

### Custom VPN Subnet
- By default, the VPN subnet is `10.9.0.0/24` and the gateway is `10.9.0.1`.  
- You can change this to any other private IP range if you prefer, for example:
  - `192.168.200.0/24`
  - `172.20.0.0/16`  
- Just make sure it doesn’t overlap with your LAN or other networks you use.

### Port Forwarding (if testing from outside your LAN)
- If your VM is behind a home router and you want external devices to connect, forward the necessary ports (`1194/udp`, `80/tcp`, `443/tcp`) from your router to the VM’s static IP.  
- Example:  
  - Forward **1194/udp** → VPN service  
  - Forward **80/tcp** → HTTP reverse proxy  
  - Forward **443/tcp** → HTTPS reverse proxy  

---

## ✅ Conclusion

This setup (`openvpn-nginx-ddns-docker-v1-david`) provides:

- A secure **OpenVPN server** with static client IPs  
- An **Nginx reverse proxy** to route traffic to backend services  
- **Dynamic DNS updates** via No‑IP to keep your hostname in sync with your public IP  
- **Firewall rules** to protect your VPS and allow only necessary traffic  
- Flexibility to test in a **VM environment** before deploying to production  

With static IP assignments and reverse proxy rules, you can easily host multiple backend services behind a single VPN gateway and domain name.

---