# nexidodisla.com

Source for **[nexidodisla.com](https://nexidodisla.com)**, the professional site of Nexido Disla, Senior Database Engineer.

- **Stack:** Hugo → Docker (nginx) → GitHub Container Registry → home server via Cloudflare Tunnel
- **Edit the resume:** `data/resume.yaml`
- **Write a post:** add `content/blog/<yyyy-mm>-<slug>.md`, or drop notes in `ideas/` for the drafting agent
- **Preview locally:** `hugo server`, then open http://localhost:1313
- **Server setup:** [docs/SERVER_SETUP.md](docs/SERVER_SETUP.md) · **Agent workflow:** [docs/AGENTS.md](docs/AGENTS.md)

Every merge to `main` builds a new image, and the server deploys it automatically within a few minutes.
