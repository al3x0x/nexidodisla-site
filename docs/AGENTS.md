# Agent workflow

Scheduled Claude tasks keep the site current. They work **only in this GitHub repository**. They have no
access to zeus, Cloudflare or any credentials. Nexido reviews and merges every change.

## Rules for every agent run

1. Never push to `main`. Create a branch `agent/<job>-<yyyy-mm-dd>` and open a pull request.
2. Run `hugo --gc --minify --panicOnWarning` before opening the PR; it must pass.
3. Facts about Nexido come only from `data/resume.yaml`, files in `ideas/`, GitHub issues he wrote, or his
   own instructions. **Never invent experience, employers, numbers or certifications.**
4. Keep employer-confidential details out: no real hostnames, schema or table names, internal
   system names or customer data. Generalize examples (`orders`, `app_db`, `prod-db-01`).
5. One topic per PR, with a short description of what changed and anything Nexido should verify.

## Jobs

| Job | Schedule | Input | Output |
|---|---|---|---|
| **Draft posts** | Weekly | `ideas/*.md` (except README.md) not yet marked `status: drafted`, and GitHub issues labeled `post-idea` | A new `content/blog/<yyyy-mm>-<slug>.md` per idea, plus `status: drafted` added to the idea file. PR title: `Draft post: <title>` |
| **Resume sync** | When Nexido asks | His message ("add cert X", "new role starting…") | Edits to `data/resume.yaml` only. PR title: `Resume: <change>` |
| **Maintenance** | Monthly | Repo state | Bump `HUGO_VERSION` (Dockerfile + workflow) if a new Hugo release builds cleanly; fix broken links; review open Dependabot PRs; summary in the PR body |

## Post format

```markdown
---
title: "Clear, specific title"
date: YYYY-MM-DD          # the day the PR is opened
description: "One sentence for search results and LinkedIn previews."
tags: ["postgresql", "azure", "ha"]   # lowercase, reuse existing tags where possible
---
```

Voice: first person, practical, written by an experienced DBA for other engineers. Lead with the problem,
show the commands or SQL, explain the why, end with takeaways. Aim for 600–1,200 words.
