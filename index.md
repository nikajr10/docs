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
   five sections, not one. **Small job, small reading** below says which ones for the usual jobs. A large new project reads the file in
   parts from start to end.
3. Always read its **Mistakes that have happened** and **Done means**, near the end.
4. Find a section with `grep -n '^##' docs/backend.md`, and read from that line on. Copy the code there and test it in your
   project: most of it ran in test projects, not every line. Do not write your own version from memory.

**Small job, small reading.** The titles stand in the files as written here. "All" means with its subsections.

| Job | Read |
|---|---|
| **One new endpoint** | `backend.md`: The order of work, The endpoint sheet, Status codes, Responses: one shape everywhere, Rules per field, What every endpoint has, What to test per endpoint. `security.md`: Six questions, The guard, The record: put the owner into the query |
| **One new list or table page** | `backend.md`: Which ones (indexes), Lists and paging (all), No queries in a loop (N+1) (all), Search. `frontend.md`, for the screen: Every screen, Tables and lists (all) |
| **One new page of the site** | `frontend.md`: Structure of a public page, Design tokens first, Every screen, Next.js App Router (all), Speed, Accessibility: WCAG 2.2 AA. `seo.md`: Each page, The metadata function |
| **Small backend** (up to about 6 tables, one server) | `language.md`: Shared standards, NestJS + TypeORM. `backend.md`: The order of work, Tables, Indexes, Lists and paging, No queries in a loop (N+1), Writing: transactions, locks, races, Limits, set once, Rules (migrations), The API contract, Errors, Payloads, API documentation with Swagger, Start, settings, stop, Backend tests. `security.md`: Access: who may do what, Login up to "Guessing, without letting strangers lock people out", CSRF: another site uses the login of our user, Files, Limits, spam and robots |
| **Small site** (up to about 10 pages) | `language.md`: Shared standards, Next.js. `frontend.md`: 1 to 5, 7 to 9, 11 to 13. `seo.md`: Each page, The metadata function, Files for machines |
| **Small CMS** (a few lists, no page sections) | `cms.md`: The idea, What to build, How CMS, API and site talk, The fields, Lists, The screens, Nobody loses work, Upload and storage, Adding something, end to end. The small backend row too |

Add **Mistakes that have happened** and **Done means** of each file. Tick only what the job has, and leave the rest out without a word.

| A small project leaves out | Add it when |
|---|---|
| Bulk actions, the show switch as its own route | Staff do the same thing to many rows, or say that they miss it |
| Upload library, "Replace everywhere", private originals | The same picture is used in several places, or the image editor is built |
| Outbox and jobs | The first email, or the first call that may fail |
| The key table of "Idempotency-Key" | Payments. Until then a unique `request_id` on the row |
| Audit log | Three or more staff, or personal data is exported |
| `FILE_LINK_SECRET`, signed links | Private files |
| Reset links, second step | More than one or two staff accounts. The second step also with money |
| Redis, CDN, second server | The numbers of `backend.md`, "Which tool, and from when" |

Never left out, however small: login limits, roles on each route, validation, paging, migrations, Swagger, and a test for each rule about
money, places or rights.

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
   current branch if it is missing. Never commit to `main`, with one exception: in an empty repository the first commit, this folder and
   the two root files, goes on `main`, or `njr` would have nothing to start from. If switching would carry uncommitted changes you did not make, ask first.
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
