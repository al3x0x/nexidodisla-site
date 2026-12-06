# Post ideas

Drop rough notes here, one file per idea. Bullet points are fine. The weekly agent turns them into draft
posts and opens a pull request for you to review.

Example: `ideas/data-guard-switchover-checklist.md`

```markdown
---
status: new          # the agent changes this to "drafted"
---
- Checklist I use before every Data Guard switchover
- Verify apply lag, archive gaps, FSFO observer status
- Common gotcha: temp files on the standby
- Want a copy-paste SQL block for the pre-checks
```

Starter topics:
- What a DBA learns building CI/CD for this website
- Infrastructure as code for databases
- Schema changes through CI/CD pipelines
- PostgreSQL privilege and role design on Azure Flexible Server
