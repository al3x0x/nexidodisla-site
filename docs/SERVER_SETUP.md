# Server runbook: Debian 13 on VMware (host `zeus`)

This sets up the home server that runs **nexidodisla.com**. Follow it top to bottom once.
Commands marked `workstation$` run on your laptop; everything else runs on `zeus` as your admin user.

**Target end state**

```
GitHub Actions ──push image──► ghcr.io/al3x0x/nexidodisla-site
                                         ▲ pull every 5 min (systemd timer)
zeus (Debian 13 VM)                      │
 ├─ nexido-site    (nginx, 127.0.0.1:8080)
 └─ nexido-tunnel  (cloudflared) ──outbound only──► Cloudflare ──► https://nexidodisla.com
```

No inbound ports are opened on your router. SSH stays reachable only from your LAN.

---

## 0. VM settings (VMware)

| Setting | Value |
|---|---|
| vCPU / RAM | 2 vCPU / 2 GB (4 GB if you add monitoring or analytics later) |
| Disk | 30 GB, thin provisioned, **VMware Paravirtual (PVSCSI)** controller |
| Network | 1 × **VMXNET3**, bridged, fixed IP via DHCP reservation on your router |
| Debian installer | Software selection: only **SSH server** + **standard system utilities** (no desktop) |

## 1. Base packages and updates

```bash
su -   # if sudo isn't set up yet
apt update && apt full-upgrade -y
apt install -y sudo curl ca-certificates gnupg git ufw fail2ban unattended-upgrades open-vm-tools
usermod -aG sudo <your-user>
exit   # log out and back in so the sudo group applies
```

Turn on automatic security updates:

```bash
sudo dpkg-reconfigure -plow unattended-upgrades   # answer "Yes"
```

## 2. SSH: keys only

```bash
workstation$ ssh-keygen -t ed25519 -C "workstation->zeus"     # skip if you already have a key
workstation$ ssh-copy-id <your-user>@zeus                     # or use the VM's IP
```

Then on zeus:

```bash
sudo tee /etc/ssh/sshd_config.d/10-hardening.conf >/dev/null <<'EOF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
X11Forwarding no
EOF
sudo sshd -t && sudo systemctl reload ssh
```

**Before closing your current session**, open a second terminal and confirm `ssh <your-user>@zeus` still works.

## 3. Firewall

The tunnel is outbound-only, so the only inbound port is SSH from your LAN.

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow from <LAN_SUBNET> to any port 22 proto tcp   # e.g. 192.168.1.0/24, match your network
sudo ufw enable
sudo ufw status verbose
sudo systemctl enable --now fail2ban
```

> Docker-published ports bypass ufw. That's why `compose.yaml` binds the site to `127.0.0.1:8080` only.

## 4. Docker Engine (official repository)

```bash
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list >/dev/null
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo usermod -aG docker <your-user>     # log out/in afterwards
```

Limit container log size globally:

```bash
sudo tee /etc/docker/daemon.json >/dev/null <<'EOF'
{ "log-driver": "json-file", "log-opts": { "max-size": "10m", "max-file": "3" } }
EOF
sudo systemctl restart docker
docker run --rm hello-world
```

## 5. Cloudflare: domain and tunnel

1. In the Cloudflare dashboard, open **nexidodisla.com** (bought through Cloudflare Registrar, so DNS is already there).
2. **SSL/TLS → Edge Certificates:** turn on *Always Use HTTPS*; set *Minimum TLS Version* to 1.2.
3. **Networking → Tunnels → Create a tunnel → Cloudflared.** Name it `zeus`.
   (Older dashboards had this under *Zero Trust → Networks → Tunnels*; direct link:
   `https://dash.cloudflare.com/?to=/:account/tunnels`.)
4. On the install screen choose **Docker** and copy only the token (the long string after `--token`).
   Keep it secret. It goes in `.env` on zeus in step 6. **Don't paste it into chat or commit it.**
   Don't run the install command; `compose.yaml` runs cloudflared. The tunnel shows *Inactive* until step 8.
5. **Published application routes** (formerly "Public hostnames"). The wizard does not ask for these after the
   install screen; add them afterwards: **Networking → Tunnels → `zeus` → Routes tab → Add route → Published application**,
   once per row, then **Add route**:

   | Subdomain | Domain | Path | Service URL |
   |---|---|---|---|
   | *(empty)* | nexidodisla.com | *(empty)* | `http://site:8080` |
   | www | nexidodisla.com | *(empty)* | `http://site:8080` |

   `site` is the compose service name on the shared `web` network, so not `localhost`. If the form shows a separate
   type drop-down, pick **HTTP** and enter `site:8080`. Saving a route creates the proxied DNS record automatically.
6. **Rules → Redirect Rules → Create rule:** "www to apex". Custom filter expression: *Hostname* equals
   `www.nexidodisla.com`. Then: **Dynamic**, expression `concat("https://nexidodisla.com", http.request.uri.path)`,
   status **301**, tick **Preserve query string**, **Deploy**.

> If you looked up the domain before the routes existed, resolvers (including your router) may cache "no such record"
> for up to 30 minutes (the zone's negative TTL). Check with `dig +short @1.1.1.1 nexidodisla.com`, or test without DNS:
> `curl -sI --resolve nexidodisla.com:443:<any Cloudflare IP from that dig> https://nexidodisla.com/`.

## 6. App directory on zeus

```bash
sudo mkdir -p /opt/nexidodisla-site
sudo chown <your-user>: /opt/nexidodisla-site
git clone https://github.com/al3x0x/nexidodisla-site.git /opt/nexidodisla-site
cd /opt/nexidodisla-site
cp .env.example .env && chmod 600 .env
nano .env        # paste TUNNEL_TOKEN=...
```

> If the GitHub repo is private, `git clone` needs a token or SSH deploy key. See step 7.

## 7. Allow zeus to pull the image

After the first successful GitHub Actions run (push to `main`), the image exists at
`ghcr.io/al3x0x/nexidodisla-site`. Choose one:

- **Simplest:** on GitHub, go to your profile → Packages → `nexidodisla-site` → Package settings → change visibility to **Public**.
  The image contains only the public website, so nothing secret is exposed.
- **Keep it private:** create a classic token with only `read:packages`, then on zeus:
  `echo <token> | sudo docker login ghcr.io -u al3x0x --password-stdin`
  (use `sudo` because the deploy timer runs as root.)

## 8. First start

```bash
cd /opt/nexidodisla-site
docker compose pull
docker compose up -d
curl -fsS http://127.0.0.1:8080/healthz          # → ok
docker logs nexido-tunnel 2>&1 | grep -i "registered tunnel connection"
```

Open **https://nexidodisla.com**. It should load with a valid certificate.

## 9. Automatic deploys (systemd timer)

```bash
sudo cp /opt/nexidodisla-site/deploy/nexido-site-update.{service,timer} /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now nexido-site-update.timer
systemctl list-timers | grep nexido
sudo systemctl start nexido-site-update.service && journalctl -u nexido-site-update -n 20 --no-pager
```

From now on: **merge a PR → GitHub builds the image → within ~5 minutes zeus deploys it** and rolls back automatically
if `/healthz` fails. A failed image is remembered in `/opt/nexidodisla-site/.bad-image` and skipped until a newer one is published.

> The timer updates the **container image** only. If a PR changes `compose.yaml` or anything in `deploy/`,
> run `cd /opt/nexidodisla-site && git pull && docker compose up -d` yourself after reviewing it.
> That's deliberate: code merged to `main` never gets to run as root on zeus without you.

---

## Day-to-day operations

| Task | Command |
|---|---|
| Deploy log | `journalctl -u nexido-site-update --since today` |
| Container status | `docker compose -f /opt/nexidodisla-site/compose.yaml ps` |
| Site / tunnel logs | `docker logs --tail 50 nexido-site` · `docker logs --tail 50 nexido-tunnel` |
| Roll back to a specific build | `docker pull ghcr.io/al3x0x/nexidodisla-site:sha-<short>` then `docker tag … :latest && docker compose up -d site` |
| Update cloudflared | `docker compose pull cloudflared && docker compose up -d cloudflared` |
| Disk usage | `docker system df` · `df -h /` |

**Backups:** the GitHub repo *is* the backup. zeus holds only `.env` (the tunnel token, which you can regenerate in Cloudflare).
Rebuilding zeus from scratch is this runbook again, about 20–30 minutes. Take a VMware snapshot before major OS upgrades
and delete it afterwards.

## Verification checklist

- [ ] `ssh` with a password is refused; key login works
- [ ] `sudo ufw status` shows only 22/tcp from the LAN
- [ ] `curl http://127.0.0.1:8080/healthz` returns `ok`
- [ ] https://nexidodisla.com loads; https://www.nexidodisla.com redirects to it
- [ ] `systemctl list-timers` shows `nexido-site-update.timer`
- [ ] Merging a small PR changes the live site within ~10 minutes
- [ ] Optional: add the site to Google Search Console and submit `https://nexidodisla.com/sitemap.xml`
- [ ] Optional: Cloudflare **Email → Email Routing** to forward `me@nexidodisla.com` to your inbox
