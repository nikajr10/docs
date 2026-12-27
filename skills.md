---
type: playbook
priority: 3
read_when: Installing skills or plugins, or choosing one for a job.
---

# Skills and plugins

What to install in Claude Code, and when to use it. Every name was checked at its source on 2026-12-27.

**Keep the set small.** Every installed skill takes context in every session, and too many make the agent pick the wrong one. Install the
core on every machine, and the others only for a project that needs them.

## 1. Core: on every machine

| Skill | Use it for | Install |
|---|---|---|
| **security-audit** (Cloudflare) | Reviewing a risky change. A full security audit before launch | See below |
| **ponytail** | Less code, simpler solutions | `claude plugin marketplace add DietrichGebert/ponytail`<br>`claude plugin install ponytail@ponytail` |
| **frontend-design** (Anthropic) | UI that does not look generated | `claude plugin install frontend-design@claude-plugins-official` |
| **playwright** (Microsoft) | Opening the app in a real browser, clicking and taking screenshots | `claude plugin install playwright@claude-plugins-official` |
| **context7** (Upstash) | Current documentation of a library, instead of memory | `claude plugin install context7@claude-plugins-official` |
| **supabase-postgres-best-practices** | Tables, indexes and queries in any Postgres | `npx skills add supabase/agent-skills --skill supabase-postgres-best-practices -g -a claude-code -y` |
| **stop-slop** | Website text and documents without AI phrases | `npx skills add hardikpandya/stop-slop -g -a claude-code -y` |

Cloudflare's own way to install security-audit:

```bash
git clone --depth 1 https://github.com/cloudflare/security-audit-skill.git ~/src/security-audit-skill
mkdir -p ~/.claude/skills
cp -rL ~/src/security-audit-skill/skills/security-audit ~/.claude/skills/security-audit
```

A change review takes minutes. Cloudflare says a **full** audit of a medium project takes 1 to 2.5 hours and 17 to 51 US dollars of usage,
so run a full one only when the owner asks.

**Already in Claude Code, nothing to install:** `/code-review` (bugs in a change), `/security-review` (security of a change), `/simplify`
(cleaner code).

## 2. When the project needs it

| Project has | Skill | Install |
|---|---|---|
| React or Next.js | **vercel-react-best-practices** | `npx skills add vercel-labs/agent-skills --skill vercel-react-best-practices -a claude-code -y` |
| A UI to review | **web-design-guidelines** | `npx skills add vercel-labs/agent-skills --skill web-design-guidelines -a claude-code -y` |
| shadcn/ui | **shadcn** | `npx skills add shadcn-ui/ui --skill shadcn -a claude-code -y` |
| A public website | **seo-audit**, **ai-seo**, **schema** | `npx skills add coreyhaines31/marketingskills --skill seo-audit --skill ai-seo --skill schema -a claude-code -y` |
| Speed or accessibility goals | **web-quality-skills** | `claude plugin marketplace add addyosmani/web-quality-skills`<br>`claude plugin install web-quality-skills@addy-web-quality-skills` |
| Public forms with a captcha | **turnstile-spin** (Cloudflare) | `npx skills add cloudflare/skills --skill turnstile-spin -a claude-code -y` |
| Hosting on Cloudflare | **cloudflare** | `claude plugin install cloudflare@claude-plugins-official` |
| A Supabase backend | **supabase** | `claude plugin install supabase@claude-plugins-official` |
| Designs in Figma | **figma** | `claude plugin install figma@claude-plugins-official` |
| Card payments with Stripe | **stripe** | `claude plugin install stripe@claude-plugins-official` |
| Error tracking with Sentry | **sentry** | `claude plugin install sentry@claude-plugins-official` |
| High security needs | **static-analysis**, **supply-chain-risk-auditor** (Trail of Bits) | `claude plugin marketplace add trailofbits/skills`<br>`claude plugin install static-analysis@trailofbits`<br>`claude plugin install supply-chain-risk-auditor@trailofbits` |
| A diagram the owner asked for | **excalidraw** | `npx skills add ooiyeefei/ccc --skill excalidraw -a claude-code -y` |

## 3. Which one for which job

| Doing | Use |
|---|---|
| A table, migration or slow query | supabase-postgres-best-practices, with `backend.md` |
| Any UI | frontend-design, with `frontend.md`. Then playwright to look at it |
| Login, permissions, uploads, payments | `/security-review` on the change, with `security.md` |
| Finishing a medium or large change | `/code-review`, then fix what is real |
| A library you are not sure about | context7 |
| Text on a website | stop-slop |

## 4. Not worth installing here

| Skip | Why |
|---|---|
| Workflow packs (superpowers, feature-dev) | They bring their own process, which competes with `workflow.md` |
| A second code review plugin | `/code-review` is built in |
| Several design skills at once | They contradict each other. frontend-design is enough |
| Any skill with no known author or no recent updates | A skill can run commands on this computer |

## 5. Rules

- The files in this folder win over a skill's advice.
- A missing skill never stops a task.
- Installing is the owner's choice: do it when they ask, from this list. Anything not listed needs their yes first.
- Before installing, check the exact name and publisher. After it, check that it shows in `claude plugin list` or `npx skills list -g`. Then
  tell the owner to restart Claude Code.
- `npx skills` needs Node 22.20 or newer. `-g` installs for every project. Without it, only for this one.
- To see what is installed: `claude plugin list` and `ls ~/.claude/skills`.
