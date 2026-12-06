# CLAUDE.md: nexidodisla.com

Personal professional site for **Nexido Disla** (Senior Database Engineer, ~20 years Oracle / PostgreSQL /
MySQL / SQL Server). Purpose: resume, case studies, and a blog about production DB work and his move into
cloud, IaC and automation. Read this first; it records the decisions already made.

## Architecture (decided, don't change without asking)

- **Hugo** static site, custom theme in `layouts/` (no external theme or submodule). Plain CSS in
  `static/css/main.css` (dark gray, teal accent, monospace "psql" styling). Vanilla JS only.
- **Content:** `content/` Markdown. **Resume data:** `data/resume.yaml` → `/resume/` (print CSS = "Download PDF").
  **Case studies:** `data/projects.yaml` → `/projects/`. Menu in `hugo.toml`.
- **Container:** multi-stage `Dockerfile` (Hugo build → `nginxinc/nginx-unprivileged`, port 8080, `/healthz`).
- **CI/CD:** `.github/workflows/build.yml`. PRs: build + lychee link check + image build. `main`: push
  `ghcr.io/al3x0x/nexidodisla-site:{latest,sha-xxxxxxx}`.
- **Hosting:** home server **`zeus`**, Debian 13 VM on VMware (2 vCPU / 2 GB / 30 GB). App dir
  `/opt/nexidodisla-site`. `compose.yaml` runs `site` + `cloudflared`.
- **Ingress:** Cloudflare Tunnel (outbound only, no router ports). Domain **nexidodisla.com** via
  Cloudflare Registrar; `www` 301 → apex. TLS at Cloudflare.
- **Deploy:** pull-based. `deploy/update.sh` via `nexido-site-update.timer` (5 min) pulls `:latest`,
  restarts, health-checks, auto-rolls back. It never runs `git pull`; infra file changes are applied by hand.
- **Agents:** scheduled Claude tasks open PRs only (see `docs/AGENTS.md`). Never push to `main`.

## Commands

```bash
hugo server                                  # local preview at http://localhost:1313
hugo --gc --minify --panicOnWarning          # same build CI runs; must pass
docker build -t nexido-site:dev . && docker run --rm -p 8080:8080 nexido-site:dev
TUNNEL_TOKEN=x docker compose config -q      # validate compose
```

On zeus: `journalctl -u nexido-site-update`, `docker compose ps`, `docker logs nexido-tunnel`.
Full setup: `docs/SERVER_SETUP.md`.

## Conventions

- Hugo is pinned to **0.171.1** in both `Dockerfile` and the workflow. Bump both together.
  Hugo ≥0.156 removed `.Site.Data` (use `hugo.Data`); ≥0.158 uses `locale` not `languageCode`.
- Never commit `.env`, tokens, IPs of the home network, or the admin username.
- Contact email is base64 in `hugo.toml` (`params.emailB64`) and decoded by `static/js/main.js`.
  The phone number is intentionally **not** published.
- Content must be factual from `data/resume.yaml` or Nexido's own words; no employer-confidential details.
- CSP in `deploy/nginx.conf` disallows inline scripts. Put JS in `static/js/main.js`.

## Status

- [x] Site, theme, resume, projects, first post
- [x] Dockerfile, compose, CI workflow, deploy timer, runbook
- [ ] zeus provisioned (docs/SERVER_SETUP.md)
- [ ] Domain bought, tunnel created, first deploy verified
- [ ] GHCR package visibility set (public) or `docker login` on zeus
- [ ] Scheduled agent tasks created
