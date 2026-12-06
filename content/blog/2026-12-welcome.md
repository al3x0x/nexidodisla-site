---
title: "Hello, world: why a DBA is building his own website"
date: 2026-12-05
description: "Why I'm starting this blog, what I'll write about, and how this site is built."
tags: ["meta", "docker", "ci-cd", "homelab"]
---

After twenty years of keeping other people's databases running, I'm finally putting some of what I've learned
in one place. This blog will cover two things:

1. **Lessons from production.** Data Guard switchovers, RAC quirks, migration checklists, tuning stories, and the
   kind of details that never make it into vendor documentation.
2. **What I'm learning now.** Infrastructure as code, CI/CD for database changes, containers and automation, written
   from the point of view of someone who knows databases deeply and is learning the DevOps side.

## How this site is built

The site itself is my first project in that second category:

```text
Markdown in Git ──► GitHub Actions ──► Docker image (Hugo build + nginx)
                                          │
                                          ▼
              Debian 13 VM in my homelab pulls the new image
                                          │
                                          ▼
                     Cloudflare Tunnel ──► nexidodisla.com
```

- **Hugo** turns Markdown files into a fast static site with no database and no login page to attack.
- **GitHub Actions** builds a container image on every merge and pushes it to GitHub Container Registry.
- **A systemd timer** on my server checks for a new image every few minutes, deploys it, and rolls back if the
  health check fails.
- **Cloudflare Tunnel** publishes the site without opening any ports on my home network.

I'll write up each piece in more detail in upcoming posts. If there's a database topic you'd like me to cover,
[let me know](/contact/).
