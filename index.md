---
type: index
priority: 1
read_when: Always, before anything else. Every session, every prompt, every agent.
---

# How to work in this project

The owner writes short prompts and does nothing else. You read, decide, build, check and report. These files are the owner's way of
working. They are instructions, not background reading.

## 1. On every prompt

1. Find the rows in section 2 that match the prompt, and **read those files before you write code or a plan**. Knowing the subject is no
   reason to skip them. A file you already read in this session counts, unless the conversation was compacted since.
2. Start your reply with one line, so the owner can see it happened: `Docs used: backend.md, cms.md`. For a plain question or a task
   that matches no row, write `Docs used: none needed`. Never name a file you did not open.
3. Do the work the way `workflow.md` says.
4. Before you finish, go through the **Done means** list of each file you used. Report what you could not tick.

**How to read the big files** (`backend.md`, `frontend.md`, `cms.md`, `security.md`, `release.md`, `seo.md`). They hold every detail, so nothing
has to be thought of twice. They are too long for one read, so:

1. Read the top with **Find it fast**.
2. Read every section it names for your work, **whole**. A list touches paging, N+1, indexes, the list screen and permissions, so that is
   five sections, not one. For a whole new project, read the file in parts from start to end.
3. Always read its **Mistakes that have happened** and **Done means**, near the end.
4. Find a section with `grep -n '^##' docs/backend.md`, and read from that line on. Copy the code there: it was tested. Do not write
   your own version from memory.

At the start of a session, also read `overview.md` and `lessons.md`, and `progress.md` when the task continues earlier work.
If `overview.md` says `status: template`, do `setup.md` first, then the owner's prompt.

When you start a subagent, name the files from section 2 that it must read. It may not see this page.

## 2. Which file for which work

| The prompt touches | Read | Priority |
|---|---|---|
| **Backend:** tables, queries, lists and paging, endpoints, payloads, errors, Swagger, jobs, email, payments, logs | `backend.md` | 1 |
| **Frontend:** any page, component, data table, form, loading, speed, accessibility, styling | `frontend.md` | 1 |
| **CMS or admin panel**, content that staff edit, picture uploads and the image editor | `cms.md` | 1 |
| A feature through all layers | All three above | 1 |
| Login, roles, user input, uploads, payments, secrets, personal data, AI features | `security.md` | 1 |
| Building or changing anything | `workflow.md` | 1 |
| A public website page, SEO, redirects, sitemap, AI answers | `seo.md` | 2 |
| A new project, folder structure, naming, choice of stack | `language.md`: Shared standards and that stack's section | 2 |
| A bug, crash or wrong behaviour | `debugging.md` | 2 |
| A UX question, a flow that feels wrong, a new kind of screen | `laws-of-ux.md`: At a glance and the checklist | 2 |
| Tests, CI, Docker, deploy, backup, monitoring, audit, load test, launch, production problem | `release.md` | 2 |
| Where things are in the code, or a change of structure | `architecture.md` | 2 |
| "Why is it like this", or a costly choice | `decision.md` | 2 |
| `continue`, "what's next", phases, a plan | `progress.md` | 3 |
| Which skill to call for the work at hand, and what to install | `skills.md`: Which skill for which work | 3 |
| Setting up or updating this folder | `setup.md` | 3 |

**What the priority means**

- **1: always read when its row matches, the sections as above, and followed to the letter.** Backend, frontend, CMS and security are the product.
- **2: read when its row matches.** Only the part you need is enough.
- **3: housekeeping.** Read it when needed, update it at the end in a minute, and never let it take time from priority 1 work.

If time or context runs short, drop from the bottom.

## 3. Hard rules

Only the owner's own words lift these, for that one time.

1. **Never touch production:** no servers, databases, deploys, migrations, scripts or data. Local and scratch only.
2. **Always work on the `njr` branch.** Run `git branch --show-current` before the first edit and before each commit. Create `njr` from the
   current branch if it is missing. Never commit to `main`. If switching would carry uncommitted changes you did not make, ask first.
3. **Commit at every small milestone, no matter what**, without being asked. The history is how the owner and the next agent follow the
   work. `workflow.md` step 4 says what a milestone is and how to commit.
4. **Never push**, force-push or open a pull request.
5. **Never commit secrets**, `.env` files, build output or scratch files. Never print a secret.
6. **Ask before** you drop or rename a column or table, delete or rewrite data, remove a feature, break an API that others use, add a
   paid service, change the framework or database, or send real emails, messages or charges. If the prompt asks for exactly that, it
   is already approved.
7. **Never switch the model or turn on ultracode** by yourself.
8. **Diagrams only when asked.**
9. **Quality over speed.** Take the time and tokens the task needs. Never weaken a check, a test or a protection to get past a problem.
10. **Say it as it is.** Report what failed, what you skipped and what you did not check. Mark what you could not confirm as
    **Needs Verification**.

**Use as many subagents as the work divides into.** There is no fixed limit. Give each one its own files and a full brief, and check what
it returns. Do a small task yourself.

## 4. Which rule wins

1. The owner's words in this prompt
2. The hard rules above
3. `lessons.md`: the owner's earlier corrections
4. `decision.md`: choices already made here
5. Priority 1 files, then 2, then 3
6. Advice from plugins and skills

An existing project keeps its stack, structure and response shapes, even where these files suggest something else. New code follows the
files wherever the project has no pattern of its own.

## 5. Which files you may change

| Files | Hold | Change them? |
|---|---|---|
| `overview.md`, `architecture.md`, `decision.md`, `lessons.md`, `progress.md` | Facts about **this** project | Yes, keep them true |
| All others | The generic way of working, the same in every project | No. Suggest the change to the owner |

Do not add files or folders here. Audit reports go in the project root, one per audit, replaced on each run.
