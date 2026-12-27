---
type: playbook
priority: 2
read_when: The owner asks for an audit, a review, a cleanup, a system or load test, CI, Docker, a launch check or a release, or production has a problem.
---

# Tests, audits, launch and release

How a project is proven, shipped, watched and repaired. Nothing here starts by itself: the owner asks for it.

**Agents never deploy.** They write the files, prove them locally and hand over the exact commands. The owner runs everything that touches
a server, a live database, DNS or a paid account. The files below use the example name `shop`: replace it everywhere.

**Find it fast**

| Looking for | Section |
|---|---|
| An audit or a review, and its report | 1 |
| Which tests to write, test data, bad input, races, failures | 2 |
| Load test, N+1 under load, memory leaks | 3 |
| Cleaning or speeding up a whole project without changing it | 4 |
| CI pipeline | 5 |
| Branches, environments, env files | 6 |
| Dockerfile and compose | 7 |
| Server, nginx, limits, certificates | 8 |
| Deploy with no downtime, going back | 9 |
| Backup and restore | 10 |
| Logs, monitoring, alarms | 11 |
| Launch checklist, first week | 12 |
| Release note | 13 |
| Production is broken | 14 |
| Weekly to yearly work, cost, runbook, handover | 15 |

## 1. Audits

### 1.1 Which one

| The owner asks for | Do this | Report in the project root |
|---|---|---|
| Security audit | The **security-audit** skill (`skills.md`), and every rule in `security.md` | `Security-Report.md` |
| Backend or API review | Every rule in `backend.md` and `security.md`, table by table and endpoint by endpoint | `Backend-Report.md` |
| Frontend or UX review | `frontend.md` and the checklist of `laws-of-ux.md`, on every screen | `Frontend-Report.md` |
| CMS review | `cms.md`, and the task test: do ten real staff jobs in it | `CMS-Report.md` |
| Code quality or cleanup | `/code-review` and `/simplify`, module by module, and section 4 | `Code-Report.md` |
| SEO review | `seo.md`, on the public HTML | `SEO-Report.md` |
| Load, worst case, system test | Sections 2 and 3 | `Load-Report.md` |

### 1.2 How

1. **List everything first:** each route, table, screen, job or file, with a count. That list is what you tick off. Nothing is skipped
   silently.
2. Large project: split the list between subagents by module, and check their findings yourself. A finding you cannot repeat is dropped.
3. Findings come from code you read or a test you ran, with `file:line`. Mark the rest **Needs Verification**.
4. An audit reports. It changes code only when the owner asked for fixes too.
5. One report per kind, replaced on each run. Write it as you go, so a stopped session loses nothing. A report with open security holes is
   not committed.
6. The reader of the code should not be its writer: use a fresh session or a subagent that gets the code, not your opinion.

### 1.3 The report

```markdown
# <Kind> report, <date>, commit <short hash>

**Verdict:** <three sentences: ready or not, the worst thing, the general state>
**Counted:** <n routes, n tables, n screens>. Checked <n>, not checked <n, and why>

## Top five
## Findings
### <ID>. <what is wrong, in one line>
**Severity:** Critical | High | Medium | Low   **Where:** `file:line`
**What happens:** <steps, expected, actual>
**Fix:** <the smallest correct change>   **Effort:** <S, M, L>

## Good, keep it
## Not checked, and why
```

| Severity | Means | When |
|---|---|---|
| Critical | Data loss, a way in, money wrong, the main job impossible | Before anything else. Blocks a launch |
| High | Many users hit it, or one user sees another's data | Before the launch |
| Medium | Annoying, slow, or will break when the data grows | In the next weeks |
| Low | Naming, tidiness, wording | When the file is open anyway |

### 1.4 What each audit walks through

The rules are in the other files. This is what gets counted and tried.

| Audit | List | Try on each item |
|---|---|---|
| Backend | All routes (from Swagger or the router log), tables, jobs, webhooks | No login, wrong role, somebody else's id, a bad body, `limit=1000`, page 999, queries per request, the index behind the filter, an entity returned raw |
| Frontend | All screens x 360, 768 and 1440 px | Loading, empty, error, one row, 1,000 rows, a very long text, keyboard only, a refresh, the back button, console errors |
| CMS | All content types x list, create, edit, delete, reorder, publish | Shown on the site at once, unsaved changes, two people at once, a picture of 20 MB, an editor without rights |
| Code | All modules by size, most changed first (`git log --format= --name-only \| sort \| uniq -c \| sort -rn`) | Section 4.3 |
| SEO | One address of each page type, and all in the sitemap | `seo.md`, "Prove it" |
| Operations | Server, domain, backups, alarms, accounts | Sections 8 to 12 and 15 |

## 2. System test

Local, or on staging when the owner names it. Made-up data only. Real email, SMS and payments stay off: a mailbox that delivers nothing, and
the test keys of the payment service.

### 2.1 Which tests a project has

| Kind | Tool | What | How many |
|---|---|---|---|
| Types and lint | `tsc`, ESLint | Everything | Always, first |
| Unit | Vitest or Jest | Pure rules: prices, dates, permissions, state changes, parsing | One per rule and per edge. Runs in ms |
| API | The same with Supertest, on a **real PostgreSQL** | Each endpoint: success, bad body, no login, wrong role, other's record | Most of all tests: 5 to 8 per endpoint |
| Component | React Testing Library | Forms and tables with logic. Not looks | Few |
| End to end | Playwright | Only the paths that earn money or stop staff working | 5 to 15 for the whole product |
| Load | k6 | The three busiest reads and the busiest write | Before a launch |

How to write them: `backend.md`, "Backend tests", and `frontend.md`, "Tests and proof".

- **Must have a test:** money, permissions, double booking, state changes, webhooks, imports, deleting, every fixed bug.
- **Needs none:** getters, framework code, layout, a constant.
- See each new test fail once. A test that cannot fail proves nothing.
- Coverage is a hint, not a goal. Look at which **rules** have no test.
- Reading a diff made by an agent: search for `skip`, `only`, `todo`, a removed `expect`, a widened number, a mock of the thing under test.
- A test that is sometimes red is a bug in the test or a real race. Find it (`debugging.md`). Never "run it again".
- The end-to-end set: sign up, log in, reset the password, the main purchase or booking, pay, cancel, send a form, publish content and see
  it on the site.

### 2.2 Test data

- One test database per run, made by the migrations, never by `synchronize`.
- Small builders with defaults: `addTour({ price: '0' })`. A test shows only the values it is about.
- Fixed clock and fixed seed. Run the suite once with `TZ=Asia/Kathmandu` and once with `TZ=America/New_York`: a date that moves shows at
  once.
- Seeds are safe to run twice, and refuse to run when `APP_ENV=production`.
- Never a copy of production. When there is no other way, the owner makes one with names, emails, phones and tokens replaced.
- Emails end in `@example.com`, phones use reserved test numbers.
- **Speed needs mass:** 10,000 to 100,000 rows. `generate_series` makes them in seconds:

```sql
INSERT INTO tours (title, slug, is_active, created_at)
SELECT 'Tour ' || n || ' ' || repeat('x', (random() * 60)::int), 'tour-' || n, n % 10 <> 0, now() - n * interval '1 minute'
FROM generate_series(1, 20000) AS n;
INSERT INTO reviews (tour_id, body)
SELECT id, repeat('Good trip. ', 20) FROM tours CROSS JOIN generate_series(1, 5);
ANALYZE;
```

### 2.3 Everybody does everything once

Make this table for the project, and fill it by doing it, through the API and through the screen:

| Job | Visitor | Customer | Editor | Admin | Screen, API and database agree |
|---|---|---|---|---|---|
| Read a hidden record by its address | 404 | 404 | 200 | 200 | |
| Change another customer's booking | 401 | 404 | by rule | 200 | |
| Create, edit, delete, restore | | | | | |
| Submit, approve, reject, then the related data | | | | | |

Also: an account without any role, a blocked account that is still logged in, a role that was taken away a minute ago.

### 2.4 Bad input

Send each to every write endpoint. Expected: 400 with a clear message for the field, or stored exactly. Never 500, never cut off silently.

| Kind | Values |
|---|---|
| Missing | no body, `{}`, `null`, `""`, `"   "`, `[]`, a missing field, an unknown field |
| Wrong type | `"5"` for 5, `[1]` for 1, `{}` for text, `"false"` for false |
| Numbers | `-1`, `0`, `0.1`, `1e309`, `NaN`, `2147483648`, `9007199254740993`, a price with 3 decimals, a quantity of 1,000,000 |
| Text | 1 character, limit, limit + 1, 1 MB; `O'Brien`; `<script>alert(1)</script>`; `"><img src=x onerror=alert(1)>`; `../../etc/passwd`; `{{7*7}}`; `%`, `_` and `\` in a search |
| Unicode | `नेपाल`, `مرحبا` (right to left), an emoji of several code points, zero-width space, `\u0000` (Postgres refuses it: it must be a 400) |
| Dates | `2026-02-29`, `2028-02-29`, `2026-13-01`, year 0001 and 9999, end before start, 23:59 and 00:00 in the business's zone, the night the clocks change |
| Ids | not a UUID, a UUID that does not exist, a deleted one, one of another user |
| Lists | `page=0`, `page=-1`, `page=999999`, `limit=0`, `limit=100000`, an unknown `sort`, the same filter twice (`?status=a&status=b`) |
| Requests | broken JSON, JSON nested 1,000 deep, 5 MB of JSON, a wrong `Content-Type`, a wrong method |
| Files | 0 bytes, too large, a wrong extension, HTML named `.jpg`, SVG with a script, 20,000 x 20,000 px, a name with `../` or 300 characters |
| Session | none, expired, changed by one letter, of a deleted user |
| State | approve twice, edit after closing, pay a cancelled order, delete and then save |

Check without tools: `curl -s -o /dev/null -w '%{http_code}\n' -X POST -H 'content-type: application/json' -d '{' <url>` must say 400.

### 2.5 Timing and races

| Case | Expected |
|---|---|
| Two clicks on Save within 100 ms | One record |
| The same request twice with the same `Idempotency-Key` | The same answer, done once |
| 20 people take the last seat at the same moment | One 201, nineteen 409 |
| Two staff save the same record | The second is told (409). Nothing is lost silently |
| Two uses of one voucher, balance or reset link | One succeeds |
| The same webhook twice, late, out of order, with a wrong signature | Done once, right state, wrong signature refused |
| A job that runs twice, or on two copies of the API | One effect |
| Back, refresh and a second tab in a form of several steps | Nothing lost, nothing sent twice |
| The session ends while a form is open | Log in again, and the text is still there |
| Reordering while somebody else adds a row | Both kept |

`race.mjs`, for the last seat and the double submit:

```js
// node race.mjs <url> <json body> [how many=20] [cookie]     Run it against localhost only.
const [url, body, n = '20', cookie = ''] = process.argv.slice(2);
if (!['localhost', '127.0.0.1'].includes(new URL(url).hostname)) throw new Error('Localhost only');
const send = (i) =>
  fetch(url, {
    method: 'POST',
    headers: { 'content-type': 'application/json', cookie, origin: 'http://localhost:3000' },
    body: body.replaceAll('{i}', i), // {i} makes each request a different person
    signal: AbortSignal.timeout(15_000),
  }).then((r) => r.status, (e) => e.name);
const answers = await Promise.all(Array.from({ length: Number(n) }, (_, i) => send(i)));
const count = {};
for (const status of answers) count[status] = (count[status] ?? 0) + 1;
console.log(count);
```

`node race.mjs http://localhost:8000/api/v1/bookings '{"tripId":"…","email":"guest{i}@example.com"}'`. Tried on a check-then-save without a
lock, it sold one seat 20 times: `{ '201': 20 }`. With the check and the save in one step: `{ '201': 1, '409': 19 }`. Count the rows in the
database too: they are the truth, not the answers. The locks are in `backend.md`, "Writing: transactions, locks, races".

### 2.6 Things that break

Locally, one at a time. For each: what does the user see, is the data right, does it recover alone?

| Break it | How | Expected |
|---|---|---|
| Database gone | `docker compose -f compose.dev.yaml stop db` during use, then start it | 503 with a normal message, `/health/ready` says 503, no crash. Works again without a restart |
| Database slow | `BEGIN; LOCK TABLE tours;` in psql, and leave it | Timeout after the set limit. Other pages still work |
| API gone | Stop it, open the site | Kept pages stay. The rest shows an error page, never a "not found" that gets cached |
| Email or payment service down | Point it at a closed port | The booking is saved, the mail waits and is tried again, staff see it |
| Outside service slow | Point it at a server that never answers | Cut off after 5 s |
| Killed during a request or a job | `kill -9`, then start | No half-written data. The job runs again, once |
| Normal stop | `kill <pid>` during a 3 s request | The request finishes, then the process ends |
| Disk full or storage gone | An uploads folder without write rights | A clear message, no row that points to a missing file |
| Missing or wrong env value | Remove one, start | It refuses to start and names the value |
| Login cannot be checked (session store down) | Stop it | Nobody gets in. It never opens the door |

### 2.7 On the screen

At 360 px and 1440 px, once with "Slow 4G" and once offline: send forms empty, half filled and wrong. Click the button many times. Open an
address the role may not see. Use texts of 1 and 300 letters, lists of 0, 1 and 1,000. Zoom to 200 %. Open and close the heaviest page 20
times: memory in the browser's Performance monitor returns to about the same level. The console stays empty.

### 2.8 Afterwards

1. Write what failed, with the steps to repeat it, into the report. Fix nothing unless the owner asked.
2. Keep tests that belong to the project. Remove the rest: test rows, files, packages, containers and servers **you** started.
3. `git status` equals the state before you started, plus the report.

## 3. Load test

### 3.1 Targets

For one small server (2 processors, 4 GB) with everything on it. Starting values: change them when the owner has better numbers.

| Measure | Normal: 20 requests a second | Peak: 200 a second for a minute |
|---|---|---|
| Errors | 0 | under 1 % |
| 95 of 100 list or detail requests (p95) | under 300 ms | under 500 ms |
| p99 | under 800 ms | under 1.5 s |
| Database queries per request, on a public list | at most 5 | the same |
| Database connections | under half the pool | never waiting for one |
| Processor, memory | under 50 %, flat | under 90 %, back to normal in 2 minutes |

Twenty requests a second is about 1,000 people on the site at once, one click every 50 seconds. For your own number: visitors a day, a third
of them in the busiest hour, times 10 requests each, divided by 3,600. Then test ten times that.

### 3.2 The script

`load.js` for k6. The load arrives at a fixed rate, as real visitors do: a slow server does not get fewer of them.

```js
import { check, sleep } from 'k6';
import http from 'k6/http';
import { Trend } from 'k6/metrics';

const API = __ENV.API || 'http://localhost:8000';
const queries = new Trend('queries_per_request');

const PROFILE = __ENV.PROFILE || 'smoke';
const PROFILES = {
  smoke: { executor: 'constant-vus', vus: 1, duration: '10s' },
  normal: { executor: 'constant-arrival-rate', rate: 20, timeUnit: '1s', duration: '2m', preAllocatedVUs: 50 },
  peak: {
    executor: 'ramping-arrival-rate', startRate: 20, timeUnit: '1s', preAllocatedVUs: 200, maxVUs: 500,
    stages: [{ target: 20, duration: '20s' }, { target: 200, duration: '10s' }, { target: 200, duration: '1m' }, { target: 20, duration: '20s' }],
  },
  stress: {
    executor: 'ramping-arrival-rate', startRate: 50, timeUnit: '1s', preAllocatedVUs: 200, maxVUs: 2000,
    stages: [{ target: 2000, duration: '3m' }],
  },
  soak: { executor: 'constant-arrival-rate', rate: 20, timeUnit: '1s', duration: '1h', preAllocatedVUs: 50 },
};

export const options = {
  scenarios: { main: PROFILES[PROFILE] },
  thresholds: {
    http_req_failed: [{ threshold: 'rate<0.01', abortOnFail: PROFILE === 'stress', delayAbortEval: '10s' }],
    'http_req_duration{name:list}': PROFILE === 'peak' ? ['p(95)<500', 'p(99)<1500'] : ['p(95)<300', 'p(99)<800'], // section 3.1
    queries_per_request: ['max<=5'],
    dropped_iterations: ['count==0'],
  },
};

export default function () {
  const page = 1 + Math.floor(Math.random() * 50);
  const res = http.get(`${API}/api/v1/tours/${__ENV.ROUTE || 'public'}?page=${page}&limit=20`, { tags: { name: 'list' } });
  const count = res.headers['X-Query-Count'];
  if (count !== undefined) queries.add(Number(count));
  check(res, {
    'status is 200': (r) => r.status === 200,
    'has 20 rows': (r) => r.status === 200 && r.json('data').length === 20,
  });
  if (PROFILE === 'smoke') sleep(1);
}
```

```bash
k6 run load.js                          # smoke: does the script itself work
k6 run -e PROFILE=normal load.js        # then peak, stress, soak
npx autocannon -c 50 -d 10 http://localhost:8000/api/v1/tours/public    # a quick look, without a script
```

- `X-Query-Count` comes from the counter in `backend.md`, "The test that catches it". Switch it on for this run only.
- k6 leaves with a code other than 0 when a limit is crossed. An error inside the script does **not** always do that: read the output of the
  smoke run first.
- Use a production build, `NODE_ENV=production`, mass data (section 2.2) and random pages. The same page again only tests the cache.
- Rate limits stop the test at once, since all requests come from one address. Raise them by env value for the run. Test the limits apart.
- Also load the busiest **write** (booking, form) with 5 a second, then count the rows.
- k6 on the same machine takes power from the server. Good enough to compare before and after. For real numbers use another machine.
- Never against production or a server of somebody else.

### 3.3 Finding the slow part

**N+1 under load:** on a list with a query per row this test stopped with `queries_per_request max=22`, limit 5, while the page still
answered in 10 ms. Small data hides it. The count does not.

`SELECT pg_stat_statements_reset()` before the run. After it, run the query of `backend.md`, "Budgets, and finding what is slow", and those
of "Finding what is missing or unused".

- `calls` far above the number of requests: a query in a loop. Its mean time looks harmless.
- High `mean_ms`: read it with `EXPLAIN (ANALYZE, BUFFERS)`, then add the index or change the query.
- `rows / calls` in the hundreds: a list without a limit.

| You see | Usually |
|---|---|
| Processor of the API at 100 %, database quiet | JSON of large answers, password hashing, pictures, a loop over all rows |
| Processor of the database at 100 % | N+1 or a missing index |
| Both quiet, requests wait | Pool too small, a lock, an outside service without a time limit |
| Fast at first, then slower | A list in memory that grows, a table without an index, connections not given back |
| 502 at random | The API closes idle connections sooner than nginx (section 8.2) |
| 429 | Your own rate limit |

Repair in this order: remove the loop, select less, index, rewrite, cache, a bigger server. Measure again after each one.

### 3.4 Soak and memory

An hour at normal load (`PROFILE=soak`), and write down the memory each minute:

```bash
while sleep 60; do date +%T; ps -o rss= -p <pid>; done
```

It climbs in the first minutes and then stays level: healthy. It climbs the whole hour: a leak. Then take two pictures of the memory and
compare them:

```bash
node --heapsnapshot-signal=SIGUSR2 dist/main.js
kill -USR2 <pid>         # after 5 minutes, and again after 30
```

Open both in Chrome DevTools, Memory, "Comparison", sort by "# Delta". Usual finds: a `Map` used as a cache without a limit, listeners added
per request, a timer that is never cleared, a request object kept in an array.

In NestJS this needs `app.enableShutdownHooks([ShutdownSignal.SIGTERM, ShutdownSignal.SIGINT])`. Without the list Nest listens to **every**
signal, and the one for the memory picture stops the API (tested in Nest 12). A picture holds passwords and personal data: it never leaves
the machine.

### 3.5 Report

A table with the profile, requests a second, p50, p95, p99, errors, queries per request, memory and connections. Then the breaking point (the
rate where errors pass 1 %), what broke first, and how far that is from the expected peak.

## 4. Clean up or speed up a whole project

The product does the same and looks the same afterwards. Only the inside changes.

### 4.1 What stays exactly as it is

- Every screen, text, animation and flow. Every address, slug, query name and redirect.
- Every endpoint, field name, status code and error shape. Other programs may use them.
- Every feature, also those that look unused. Every validation, permission check and error message.
- A bug you find is reported, not repaired in the same commit. A change that would break something is written down, not made.

When goals collide: correct, then compatible, then readable, then easy to change, then fast. Never clever.

### 4.2 Order of work

1. **Read.** Apps, modules, tables, jobs, env values, deploy. Write what is missing into `architecture.md`.
2. **Baseline.** Run install, lint, types, tests and build. Write down the results and each failure that was there before you.
3. **Measure** (section 4.4) and take screenshots of every page at 360 and 1440 px.
4. **Safety net.** Money, permissions and main flows without a test get one now, on the old code. For an API, save the answers of the main
   endpoints as JSON, to compare later.
5. **Plan** as a table: what, where, why, risk, which test protects it. More than a day of work goes to the owner first.
6. **Safe things first:** unused imports, dead variables, debug output, formatting, in their own commit.
7. **Dead code**, with proof (4.5).
8. **Duplicates:** one function or component, then move the users over one by one.
9. **Speed:** only what the measurement showed.
10. **Structure:** split files, move modules. A move is its own commit without other changes, so git still sees the history.
11. **Prove it** (4.6), after every step and at the end.

One module at a time, one commit per step, never left half finished.

### 4.3 What to look for

| Subject | Limit or rule |
|---|---|
| File length | Over 300 lines: look. Over 400: split, unless it is one table, one list or a generated file |
| Function length | Over 50 lines: look. Component over 150 |
| Nesting | At most 3 levels. Leave early instead |
| Parameters | At most 3, then an object |
| Names | Say what it is: `getActiveBookings`, not `getData2`, `handleData`, `processItem`. Yes/no names start with `is`, `has`, `can` |
| Comments | Only why. Remove those that repeat the line below |
| Numbers and texts with a meaning | A named constant, once |
| Types | No `any`, `@ts-ignore`, `as unknown as X` without a written reason. Shared types defined once |
| Errors | No empty `catch`. No `catch` that returns an empty list |
| Layers | No database in a controller, no rule in a component, no `fetch` in a component |
| Shared parts | No button, input, dialog, table, loader or empty state built by hand where a shared one exists (`frontend.md`) |
| Circular imports | None: `npx madge --circular --extensions ts,tsx src` |
| Extra layers | A wrapper, factory or interface with one user: remove it |
| Same job, two ways | Choose the better one, move all to it |
| Loops | A query or call per row: `backend.md`, "No queries in a loop (N+1)". `find` inside `map` over long lists: a `Map` |
| Frontend | The same request twice, a large library for one function, a client component without need (`frontend.md`, "Speed") |
| Leftovers | `console.log`, `TODO` without a task, commented code, `localhost` in the code, test accounts, mock or fallback data that hides a failure |

### 4.4 Numbers before and after

| Measure | Command |
|---|---|
| Largest files | `git ls-files '*.ts' '*.tsx' \| xargs wc -l \| sort -rn \| head -20` |
| Unused files, exports, packages | `npx knip` |
| Copied code | `npx jscpd --min-lines 8 --ignore "**/node_modules/**,**/dist/**,**/.next/**" .` |
| Known holes in packages, old packages | `pnpm audit --prod`, `pnpm outdated -r` |
| JavaScript and page speed | `frontend.md`, "Measure" |
| Queries per request, slow queries | Section 3.3 |
| Time of the build and of the tests | `time pnpm build`, `time pnpm test` |

### 4.5 Proof that code is dead

A search with no result is not proof. Something may use it by name. Look at all of these:

- [ ] Imports, also `import()` and files that only export again
- [ ] Files that the framework finds by their name: `page.tsx`, `route.ts`, `proxy.ts`, entities, migrations, `*.module.ts`
- [ ] Classes used by decorators or dependency injection
- [ ] The name as text: routes, section keys, permission names, jobs, events, email templates
- [ ] Values in the **database** that name it: section types, setting keys, menu links
- [ ] `package.json` scripts, Dockerfile, compose, CI, cron, server config
- [ ] Other programs: CMS, site, mobile app, somebody's integration. For a route, the owner looks at the access log of the last 30 days

| Label | Then |
|---|---|
| Safe to remove | Nothing uses it, all boxes ticked. Remove it, in its own commit |
| Safe to change | A test protects it |
| Careful | Perhaps used by name. Log its use for a release, then decide |
| Leave it | High risk, little gain. Write that down |

Database columns and tables: a separate, later release (`backend.md`, "Changing something that is in use"), after the owner's yes.

### 4.6 It is still the same

- [ ] Lint, types, tests and build: nothing fails that did not fail before
- [ ] Saved API answers equal the new ones (`diff <(jq -S . old.json) <(jq -S . new.json)`)
- [ ] The list of routes is the same, and `migration:check` (section 5) finds no change
- [ ] Screenshots of all pages, old next to new
- [ ] The main journeys done by hand once, with the console open
- [ ] The full diff read: no lost validation, check, field or text
- [ ] The report shows before and after for each number, such as "list of bookings: 101 queries, now 2"

## 5. CI

`.github/workflows/ci.yml` runs on each push and pull request. Checked with `actionlint`. The migration, audit and build commands were run
on a sample project, the workflow itself not on GitHub.

```yaml
name: ci
on:
  pull_request:
  push:
    branches: [main, njr]
permissions:
  contents: read                  # the token can read, nothing else
concurrency:
  group: ci-${{ github.ref }}
  cancel-in-progress: true        # a newer push stops the older run
jobs:
  check:
    runs-on: ubuntu-24.04
    timeout-minutes: 20
    services:
      postgres:
        image: postgres:18-alpine   # the same major version as production
        env: { POSTGRES_USER: test, POSTGRES_PASSWORD: test, POSTGRES_DB: test }
        ports: ['5432:5432']
        options: >-
          --health-cmd "pg_isready -U test -d test" --health-interval 5s --health-timeout 5s --health-retries 10
    env:                            # test values only. No real secret belongs here
      APP_ENV: local                # what the API asks for at its start: backend.md, "Env variables"
      DATABASE_URL: postgres://test:test@localhost:5432/test
      FRONTEND_URL: http://localhost:3000
      CMS_URL: http://localhost:5173
      SITE_INTERNAL_URL: http://localhost:3000
      BUSINESS_TIME_ZONE: Asia/Kathmandu
      NEXT_PUBLIC_SITE_URL: https://example.com
      NEXT_PUBLIC_API_URL: http://localhost:8000
      VITE_API_URL: http://localhost:8000
      VITE_SITE_URL: https://example.com
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with:
          persist-credentials: false
          fetch-depth: 0            # the secrets scan reads the whole history
      - uses: pnpm/action-setup@73e46992e05b19abd31f2f3c20e0e7370d762115 # v6.1.1, version from package.json
      - uses: actions/setup-node@8fccf151e3ba8038c300f83b40c8fd1e94f9c5ce # v7.2.0
        with:
          node-version-file: .nvmrc
          cache: pnpm
      - name: Secrets scan
        run: docker run --rm -v "$PWD:/repo:ro" ghcr.io/gitleaks/gitleaks:v8.30.1 git /repo --redact --no-banner
      - name: Secrets for this run only
        run: for name in FILE_LINK_SECRET INTERNAL_API_TOKEN REVALIDATE_SECRET; do echo "$name=$(openssl rand -hex 32)" >> "$GITHUB_ENV"; done
      - run: pnpm install --frozen-lockfile
      - run: pnpm audit --prod --audit-level high
      - run: pnpm lint
      - run: pnpm --filter "./packages/**" build
      - run: pnpm typecheck
      - run: pnpm --filter @shop/backend --filter @shop/cms build
      - name: Migrations go up, down and up again, and match the entities
        working-directory: backend
        run: |
          pnpm migration:run
          pnpm migration:revert
          pnpm migration:run
          pnpm migration:check
      - run: pnpm test
      - name: Site build against the running API
        run: |
          NODE_ENV=production PORT=8000 node backend/dist/main.js > api.log 2>&1 &
          curl -fsS --retry 20 --retry-delay 1 --retry-all-errors http://localhost:8000/api/v1/health/ready
          pnpm --filter @shop/frontend build
      - name: API log when something failed
        if: failure()
        run: tail -n 100 api.log || true
```

- `migration:check` in `backend/package.json` fails when an entity was changed without a migration:
  `typeorm migration:generate -d dist/database/data-source.js --check --dryrun src/database/migrations/Drift`. Tested: 0 when equal, 1 when a
  column is missing.
- **Actions are pinned to the full commit id**, with the version as a comment. A tag can be moved to bad code, a commit id cannot. Update
  them each quarter: `git ls-remote https://github.com/actions/checkout`.
- Never put `${{ github.event.pull_request.title }}`, a branch name or a comment straight into `run:`. It is text by a stranger, and it
  runs. Pass it through `env:` and write `"$TITLE"`.
- `NODE_ENV` stands only on the line that starts the API. For the whole job, `production` would leave out the development packages.
- A new required name in the API's env schema is added here too, or the API does not start and the site build fails.
- **Copies and dead code:** once they are at zero, add `npx knip` and `npx jscpd --threshold 3 --min-lines 8 --ignore "**/node_modules/**,**/dist/**,**/.next/**" .`
  as steps. They fail from then on. In an old project start with the number of today and lower it.
- CI has no production secrets and does not deploy. When it should, later: a GitHub Environment with a required reviewer.
- A leaked key found by the scan is changed at the service at once (`security.md`, "Finding and changing").
- Under 10 minutes. Longer: split into jobs, or run the browser tests only on pull requests to `main`.
- Locally, before each commit, the same commands without the build. A git hook with `gitleaks git --staged` stops keys before they are in
  the history. Install gitleaks from its GitHub releases or Homebrew.

The owner sets this in GitHub once: branch protection on `main` (pull request, the `check` job must pass, no force push), secret scanning
with push protection, Dependabot security updates, two-factor login for everybody.

## 6. Branches, environments and config

| | Local | Staging | Production |
|---|---|---|---|
| Who | Agents and developers | The owner and the client | Everybody |
| Branch | `njr` | `njr` or `main`, chosen by the owner | `main`, a commit that passed CI |
| `APP_ENV` | `local` | `staging` | `production` |
| Data | Seeds | Seeds or made-up content | Real |
| Email, SMS, payments | Mailpit, test keys | Only to the owner's address (`MAIL_REDIRECT_TO`), test keys | Live |
| Seen by search engines | No | Password in front **and** noindex | Yes |
| Secrets | Own | Own | Own. Never on a developer's machine, never in an agent's session |

- Work on `njr`. The owner merges into `main` and tags each release: `v2026.03.14`. Long-lived extra branches drift apart: none.
- **Nothing is shared between environments:** no database, bucket, key, queue or webhook address. In known cases an agent that worked on
  staging found a key in some other file, and it opened production.
- Small project: staging may be left out. Then the owner looks at the production build on a local machine before a release.
- Same versions everywhere: Node, PostgreSQL major, nginx.

**Agents and dangerous commands.** A written "please do not" is followed usually, a block always:

- Deny rules in `.claude/settings.json` for `git push`, `ssh`, `docker compose down -v`, `rm -rf`, `DROP DATABASE`. The owner adds them.
- No "skip permissions" mode outside a machine that may be thrown away.
- Keys for MCP servers and tools come from env references, never written into a config file that is committed.
- An agent that needs to look at real data gets an account that can only read, for that one time, from the owner.

**Env files.** Checking them in code: `backend.md`, "Env variables".

- `.env.example` in git with **every** key, a comment, and no real value. `.env` never.
- **`NEXT_PUBLIC_` and `VITE_` values are written into the JavaScript during the build.** They are public, and one image fits only one
  environment. A changed value needs a new build.
- Search the finished bundle: `grep -rnoE '(sk_live|AKIA|BEGIN [A-Z ]*PRIVATE KEY|postgres://)' frontend/.next/static cms/dist` finds nothing.
- On the server: `chmod 600 .env`, owned by the deploy user. A copy lives in the owner's password manager, not in a chat.
- Make a secret with `openssl rand -hex 32`. Base64 has `/` and `+` in it, and they break a password inside `DATABASE_URL`. Limit each outside key by domain, server address, rights and spending.
- The runbook says where each secret is made, who owns it and how to change it. Never the value.

## 7. Docker

### 7.1 One Dockerfile, three apps

For a pnpm workspace with `backend/`, `frontend/`, `cms/` and `packages/`. Linted with hadolint, and each build step was run by itself
without Docker. The full image build was not: do it once per project before the first release.

```dockerfile
# syntax=docker/dockerfile:1
# One file for the whole workspace, one target per app: api, site, cms. Context: the repo root.

FROM node:24-alpine AS base
ENV COREPACK_ENABLE_DOWNLOAD_PROMPT=0 NEXT_TELEMETRY_DISABLED=1 CI=1
WORKDIR /repo
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml tsconfig.base.json ./
RUN corepack enable pnpm && corepack install

# Only the manifests first, so a code change does not install everything again.
FROM base AS deps
COPY backend/package.json backend/
COPY frontend/package.json frontend/
COPY cms/package.json cms/
COPY packages/shared/package.json packages/shared/
RUN --mount=type=cache,id=pnpm,target=/pnpm/store \
    pnpm install --frozen-lockfile --store-dir /pnpm/store
COPY packages packages
RUN pnpm --filter "./packages/**" build

# ---------------- API (NestJS) ----------------
FROM deps AS api-build
COPY backend backend
RUN --mount=type=cache,id=pnpm,target=/pnpm/store \
    pnpm --filter @shop/backend build \
 && pnpm --filter @shop/backend deploy --prod --store-dir /pnpm/store /out

FROM node:24-alpine AS api
ENV NODE_ENV=production PORT=8000 UPLOADS_DIR=/data/uploads PRIVATE_DIR=/data/private
WORKDIR /app
# The code belongs to root, so the running app cannot change it.
COPY --from=api-build /out/node_modules ./node_modules
COPY --from=api-build /out/dist ./dist
COPY --from=api-build /out/package.json ./
# A new named volume copies this ownership when it is first mounted.
RUN mkdir -p /data/uploads /data/private && chown -R node:node /data
USER node
EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --start-interval=2s --retries=3 \
  CMD ["wget", "-qO", "/dev/null", "http://127.0.0.1:8000/api/v1/health/live"]
CMD ["node", "dist/main.js"]

# ---------------- Site (Next.js) ----------------
FROM deps AS site-build
# Public values only. They are written into the bundle and stay in the image history.
ARG NEXT_PUBLIC_SITE_URL
ARG NEXT_PUBLIC_API_URL
# Where the build itself reads the API, when that is not the public address.
ARG API_INTERNAL_URL=
COPY frontend frontend
# The token that frees our own site from the API's rate limit. It exists only while this line runs: no ARG, no ENV, not in a layer.
RUN --mount=type=secret,id=internal_api_token,required=true \
    test -n "$NEXT_PUBLIC_SITE_URL" && test -n "$NEXT_PUBLIC_API_URL" \
 && INTERNAL_API_TOKEN="$(cat /run/secrets/internal_api_token)" pnpm --filter @shop/frontend build

FROM node:24-alpine AS site
# KEEP_ALIVE_TIMEOUT: longer than the 60 s of nginx, or a visitor gets a 502 now and then.
ENV NODE_ENV=production NEXT_TELEMETRY_DISABLED=1 HOSTNAME=0.0.0.0 PORT=3000 KEEP_ALIVE_TIMEOUT=65000
WORKDIR /app
COPY --from=site-build /repo/frontend/.next/standalone ./
COPY --from=site-build /repo/frontend/.next/static ./frontend/.next/static
COPY --from=site-build /repo/frontend/public ./frontend/public
# Next writes refreshed pages and resized pictures here.
RUN mkdir -p frontend/.next/cache && chown -R node:node frontend/.next
USER node
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --start-interval=2s --retries=3 \
  CMD ["wget", "-qO", "/dev/null", "http://127.0.0.1:3000/robots.txt"]
CMD ["node", "frontend/server.js"]

# ---------------- CMS (Vite, static files) ----------------
FROM deps AS cms-build
ARG VITE_API_URL
ARG VITE_SITE_URL
COPY cms cms
RUN test -n "$VITE_API_URL" && test -n "$VITE_SITE_URL" && pnpm --filter @shop/cms build \
 && sed -e "s#__API__#${VITE_API_URL}#g" -e "s#__SITE__#${VITE_SITE_URL}#g" cms/nginx.conf > /tmp/nginx.conf

FROM nginxinc/nginx-unprivileged:1.30-alpine AS cms
COPY --from=cms-build /tmp/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=cms-build /repo/cms/dist /usr/share/nginx/html
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
  CMD ["wget", "-qO", "/dev/null", "http://127.0.0.1:8080/"]
```

- `output: 'standalone'` in `next.config.ts`, and in a workspace also `outputFileTracingRoot` with the root folder. Standalone leaves out
  `public` and `.next/static`: that is why they are copied.
- **`HOSTNAME=0.0.0.0` stays.** With `127.0.0.1` a rewrite in `proxy.ts` made Next.js call itself in a loop, and each unknown page was a 500
  (tested in 16.5).
- **The build of the site needs `INTERNAL_API_TOKEN`.** The API allows 300 requests a minute for one address, and a build that makes a few hundred
  pages goes over it. The token goes in as a **build secret**: it is a file for the length of one `RUN` line. As `ARG` or `ENV` it would be
  readable with `docker history`. Compose takes it from `.env`. With
  plain `docker build` the option is `--secret id=internal_api_token,env=INTERNAL_API_TOKEN`.
- The token stays on the server: never `NEXT_PUBLIC_`, only in files with `import 'server-only'` and in `proxy.ts`. A build of 24 reads sent it
  each time, and it was in no file of `.next` (tested, without Docker). Check the image once, in a shell that has both values:
  `docker run --rm --entrypoint grep shop-site:$TAG -rlF "$INTERNAL_API_TOKEN" /app` finds nothing.
- `pnpm deploy` gives the API a folder with only its own production packages, the shared package included.
- Pin the major version (`node:24-alpine`), rebuild monthly for security updates. Only Node versions that are marked LTS.
- A project with native packages that fail on Alpine uses `node:24-slim`.
- Never `ENV` or `ARG` for a secret: it stays readable in the image. Use env values at the start, or `RUN --mount=type=secret`.
- Install scripts of packages stay off, and new versions wait some days: `security.md`, "Packages and CI".

`.dockerignore`:

```text
# Never an env file: next build and vite build would load it, and standalone output would copy it into the image
**/.env
**/.env.*
!**/.env.example
**/node_modules
**/dist
**/.next
**/.turbo
**/coverage
**/*.tsbuildinfo
**/.DS_Store
**/*.md
.git
.github
docs
# Runtime data, by its full path. A bare "uploads" would also drop src/modules/uploads
/backend/uploads
/backend/private
```

`cms/nginx.conf`, inside the CMS image. The values of the policy follow `security.md`, "Content Security Policy":

```nginx
server {
  listen 8080;
  server_tokens off;
  absolute_redirect off;            # redirects keep the outside host, not :8080
  root /usr/share/nginx/html;
  client_max_body_size 1k;          # static files only

  gzip on;
  gzip_vary on;
  gzip_min_length 1024;
  gzip_types text/css application/javascript application/json image/svg+xml;

  # A location with its own add_header drops all of these, so no location below has one.
  add_header Content-Security-Policy "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' blob: data: __API__ __SITE__; connect-src 'self' __API__; frame-src __SITE__; object-src 'none'; base-uri 'none'; form-action 'self'; frame-ancestors 'none'" always;
  add_header X-Content-Type-Options nosniff always;
  add_header X-Frame-Options DENY always;
  add_header X-Robots-Tag "noindex, nofollow" always;
  add_header Referrer-Policy strict-origin-when-cross-origin always;
  add_header Permissions-Policy "camera=(), microphone=(), geolocation=()" always;
  add_header Strict-Transport-Security "max-age=300" always;   # goes up in steps: security.md, "HTTPS and HSTS, in steps"

  # The file names change with their content. A missing one is a 404, never the app.
  location /assets/ {
    expires max;
    try_files $uri =404;
  }
  location ~ (/\.|\.map$) { return 404; }
  # The app itself is never kept, so a release shows at the next load.
  location / {
    expires -1;
    try_files $uri /index.html;
  }
}
```

**Check without a Docker daemon:** `hadolint Dockerfile`, `docker compose config -q`, and the build commands by hand on a copy of the
repository that has no `node_modules`.

### 7.2 Local: `compose.dev.yaml`

```yaml
# Local only: the database and a mailbox that delivers nothing. The apps run with `pnpm dev`.
name: shop-dev
services:
  db:
    image: postgres:18-alpine          # the same major version as production
    environment: { POSTGRES_USER: shop, POSTGRES_PASSWORD: shop, POSTGRES_DB: shop }
    ports: ['127.0.0.1:5436:5432']     # another port than 5432, so projects do not collide
    volumes: ['db:/var/lib/postgresql']
    command: [postgres, -c, shared_preload_libraries=pg_stat_statements, -c, log_min_duration_statement=100]
  mail:
    image: axllent/mailpit:v1.35       # SMTP on 1025, the mailbox on http://localhost:8025
    ports: ['127.0.0.1:1025:1025', '127.0.0.1:8025:8025']
volumes:
  db:
```

PostgreSQL 18 images keep data under `/var/lib/postgresql`. Up to 17 it was `/var/lib/postgresql/data`. With the wrong path everything is
gone when the container is made again.

### 7.3 Production: `compose.yaml`

```yaml
# Production. HTTPS and the domains belong to nginx on the host. Values come from .env beside this file (mode 600, not in git).
name: shop

x-app: &app
  restart: unless-stopped
  init: true                                    # passes signals on and cleans up child processes
  cap_drop: [ALL]
  security_opt: ['no-new-privileges:true']
  logging: &logging
    driver: json-file
    options: { max-size: 10m, max-file: '5' }   # without this, logs fill the disk

x-api: &api
  <<: *app
  image: shop-api:${TAG:?set TAG}
  build: { context: ., target: api }
  env_file: .env
  environment: &api-env
    DATABASE_URL: postgres://app_user:${APP_DB_PASSWORD:?set APP_DB_PASSWORD}@db:5432/shop   # may read and write rows, nothing else
    DB_PASSWORD: ''                             # the owner's password in .env does not reach the app
    FRONTEND_URL: ${SITE_URL:?set SITE_URL}
    APP_VERSION: ${TAG}
  depends_on:
    db: { condition: service_healthy }
  read_only: true
  tmpfs: [/tmp]
  volumes: ['uploads:/data/uploads', 'private:/data/private']
  networks: [data, web]
  stop_grace_period: 30s                        # time to finish running requests
  mem_limit: 768m

x-site: &site
  <<: *app
  image: shop-site:${TAG:?set TAG}
  build:
    context: .
    target: site
    network: host                               # the build reads the running API to prerender pages
    args:
      NEXT_PUBLIC_SITE_URL: ${SITE_URL:?set SITE_URL}
      NEXT_PUBLIC_API_URL: ${API_URL:?set API_URL}
      API_INTERNAL_URL: ${BUILD_API_URL:-}      # deploy.sh points this at the new API
    secrets: [internal_api_token]
  environment: &site-env
    REVALIDATE_SECRET: ${REVALIDATE_SECRET:?set REVALIDATE_SECRET}
    INTERNAL_API_TOKEN: ${INTERNAL_API_TOKEN:?set INTERNAL_API_TOKEN}
  networks: [web]
  stop_grace_period: 30s
  mem_limit: 768m

services:
  db:
    image: postgres:18-alpine
    restart: unless-stopped
    environment:
      POSTGRES_USER: shop
      POSTGRES_DB: shop
      POSTGRES_PASSWORD: ${DB_PASSWORD:?set DB_PASSWORD}
      APP_DB_PASSWORD: ${APP_DB_PASSWORD}
    command: [postgres, -c, shared_preload_libraries=pg_stat_statements, -c, log_min_duration_statement=500]
    volumes: ['db:/var/lib/postgresql', './db-init.sh:/docker-entrypoint-initdb.d/app-user.sh:ro']
    networks: [data]                            # no ports: only the API reaches it
    healthcheck:
      test: ['CMD-SHELL', 'pg_isready -U shop -d shop']
      interval: 10s
      timeout: 5s
      retries: 10
      start_period: 30s
    stop_grace_period: 60s
    shm_size: 256m
    mem_limit: 1g
    logging: *logging

  # Runs once per release, and is the only one that logs in as the owner of the tables.
  migrate:
    <<: *api
    profiles: [tools]
    restart: 'no'
    environment: { <<: *api-env, DATABASE_URL: 'postgres://shop:${DB_PASSWORD}@db:5432/shop' }
    command: [node, node_modules/typeorm/cli.js, 'migration:run', -d, dist/database/data-source.js]

  # Two slots per app. One is live, the other takes the next release (deploy.sh).
  api-blue:
    <<: *api
    ports: ['127.0.0.1:8001:8000']
    environment: { <<: *api-env, SITE_INTERNAL_URL: 'http://site-blue:3000' }
  api-green:
    <<: *api
    profiles: [green]
    ports: ['127.0.0.1:8002:8000']
    environment: { <<: *api-env, SITE_INTERNAL_URL: 'http://site-green:3000' }
  site-blue:
    <<: *site
    ports: ['127.0.0.1:3001:3000']
    environment: { <<: *site-env, API_INTERNAL_URL: 'http://api-blue:8000' }
  site-green:
    <<: *site
    profiles: [green]
    ports: ['127.0.0.1:3002:3000']
    environment: { <<: *site-env, API_INTERNAL_URL: 'http://api-green:8000' }

  cms:
    <<: *app
    image: shop-cms:${TAG:?set TAG}
    build:
      context: .
      target: cms
      args: { VITE_API_URL: '${API_URL}', VITE_SITE_URL: '${SITE_URL}' }
    read_only: true
    tmpfs: [/tmp]
    ports: ['127.0.0.1:3003:8080']
    networks: [web]
    mem_limit: 64m

secrets:
  internal_api_token: { environment: INTERNAL_API_TOKEN }   # for the build of the site only

networks:
  data: { internal: true }                      # no way out to the internet
  web: {}

volumes:
  db:
  uploads:
  private:
```

`db-init.sh` makes the second database user (`security.md`, "Two users"). The app cannot drop or change a table with it. Tested on PostgreSQL 18:

```sh
#!/bin/sh
# The Postgres image runs this once, when the volume is new. On a database that exists already:
# docker compose exec db sh /docker-entrypoint-initdb.d/app-user.sh
set -eu
psql -v ON_ERROR_STOP=1 -v pw="$APP_DB_PASSWORD" -U "$POSTGRES_USER" -d "$POSTGRES_DB" <<'SQL'
CREATE ROLE app_user LOGIN PASSWORD :'pw';
ALTER ROLE app_user SET statement_timeout = '15s';
REVOKE ALL ON DATABASE :"DBNAME" FROM PUBLIC;
GRANT CONNECT ON DATABASE :"DBNAME" TO app_user;
GRANT USAGE ON SCHEMA public TO app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO app_user;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO app_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO app_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT USAGE, SELECT ON SEQUENCES TO app_user;
SQL
```

`.env` on the server. The names are those of `backend.md`, "Env variables", and the API does not start when a required one is missing:

```bash
# .env on the server, beside compose.yaml, mode 600. Origins without a slash at the end.
# Not in here: NODE_ENV, PORT, UPLOADS_DIR, PRIVATE_DIR (the image sets them), DATABASE_URL, FRONTEND_URL (compose.yaml makes them).
SITE_URL=https://example.com
API_URL=https://api.example.com
CMS_URL=https://cms.example.com
APP_ENV=production
BUSINESS_TIME_ZONE=Asia/Kathmandu
TRUST_PROXY_HOPS=1
SWAGGER_ENABLED=false
# Database: only letters and digits, because they stand inside an address. Each: openssl rand -hex 32
DB_PASSWORD=
APP_DB_PASSWORD=
# Our own secrets, all different. Each: openssl rand -hex 32
# FILE_LINK_SECRET= only with private files
INTERNAL_API_TOKEN=
REVALIDATE_SECRET=
# From the services. A value with a $ in it stands in single quotes
SMTP_URL=
MAIL_FROM=
PAYMENT_WEBHOOK_SECRET=
# Only when the project has it: FIELD_KEYS (encrypted columns), MAIL_REDIRECT_TO (staging), DRAIN_MS (a second server)
```

- **`NODE_ENV` comes from the image, never from `.env`.** Staging has `NODE_ENV=production` too, with `APP_ENV=staging`.
- **Each `docker compose` command needs `TAG`**, also `ps` and `logs`: it stops with "set TAG" without it. On the server first
  `cd` into the folder and `export $(cat current)`.
- **Ports only on `127.0.0.1`.** Docker writes its own firewall rules, so `ports: ['5432:5432']` is open to the world even with `ufw` on.
- During a deploy both slots run. Limits add up to less than the memory plus swap, and the database must be the last to be killed.
- A PostgreSQL major version cannot open the files of the older one. Going from 17 to 18 is a dump, a new volume and a restore.
- `restart: unless-stopped` brings all back after a reboot. Try it before the launch.

## 8. The server

What must be closed is in `security.md`, "Server and deploy". This is how it is set up.

### 8.1 Setup, once

`server-setup.sh`, kept in the repository, so a lost server is an hour of work and not a week. Checked with shellcheck, **not run**: the
owner tries it on an empty server first.

```bash
#!/usr/bin/env bash
# Once, as root, on a new Ubuntu or Debian server. Your own SSH key must already be on it. Safe to run again.
set -Eeuo pipefail
export DEBIAN_FRONTEND=noninteractive
USER_NAME=${1:?name of the deploy user}

apt-get update && apt-get -y upgrade
apt-get -y install nginx ufw unattended-upgrades restic git curl fail2ban certbot chrony

id "$USER_NAME" 2>/dev/null || adduser --disabled-password --gecos '' "$USER_NAME"
# Root cannot log in any more below, and this user has no password: without this line nobody can become root.
echo "$USER_NAME ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/90-deploy
chmod 440 /etc/sudoers.d/90-deploy
visudo -c
install -d -m 700 -o "$USER_NAME" -g "$USER_NAME" "/home/$USER_NAME/.ssh"
install -m 600 -o "$USER_NAME" -g "$USER_NAME" /root/.ssh/authorized_keys "/home/$USER_NAME/.ssh/authorized_keys"

cat > /etc/ssh/sshd_config.d/00-hardening.conf <<'CONF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
CONF
sshd -t && systemctl reload ssh                    # keep this session open and log in from a second one before you close it

ufw default deny incoming && ufw allow 22/tcp && ufw allow 80/tcp && ufw allow 443/tcp && ufw --force enable

printf 'Unattended-Upgrade::Automatic-Reboot "true";\nUnattended-Upgrade::Automatic-Reboot-Time "03:30";\n' \
  > /etc/apt/apt.conf.d/52reboot
printf 'APT::Periodic::Update-Package-Lists "1";\nAPT::Periodic::Unattended-Upgrade "1";\n' > /etc/apt/apt.conf.d/20auto-upgrades

if [ ! -f /swapfile ]; then                        # a build that needs more memory gets slow instead of killing the database
  fallocate -l 2G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi
# nginx: the sample site owns "default_server", and these lines stand in shop.conf. Twice in one block is an error.
rm -f /etc/nginx/sites-enabled/default
sed -i -E 's/^[[:space:]]*(gzip|server_tokens|ssl_protocols|ssl_prefer_server_ciphers)[[:space:]]/# &/' /etc/nginx/nginx.conf
mkdir -p /var/www/certbot                          # certbot stops when this folder is missing
mkdir -p /etc/systemd/journald.conf.d
printf '[Journal]\nSystemMaxUse=500M\n' > /etc/systemd/journald.conf.d/size.conf
systemctl restart systemd-journald
echo "Next: install Docker from docs.docker.com/engine/install, run 'usermod -aG docker $USER_NAME',"
echo "log in as $USER_NAME in a second window, and only then try 'sudo reboot'."
```

- `deploy.sh` needs `sudo` without a password. That gives nothing new away: members of the `docker` group are as strong as root. Only the deploy user is in it.
- Also a firewall at the provider, with the same three ports. It works when the one on the server is off by mistake.
- One server means: when it dies, the site is gone until the restore is done. Tell the owner the time (section 10.3), in writing.
- The clock is right (`timedatectl` says "synchronized: yes"). Logins, webhooks and signatures fail when it drifts.

### 8.2 nginx in front

Tested with nginx 1.31: syntax, compression, limits, redirects, and API and site behind it.

```nginx
# /etc/nginx/conf.d/shop.conf. Needs nginx 1.25.1 or newer; on an older one write `listen 443 ssl http2;` and drop `http2 on;`.
include /etc/nginx/shop-active.conf;       # the live ports: upstream shop_api and upstream shop_site

ssl_certificate     /etc/letsencrypt/live/shop/fullchain.pem;
ssl_certificate_key /etc/letsencrypt/live/shop/privkey.pem;
ssl_protocols TLSv1.2 TLSv1.3;
ssl_session_cache shared:shop:10m;
ssl_session_timeout 1d;
ssl_session_tickets off;
http2 on;
server_tokens off;

# Slow senders are cut off. One visitor cannot take everything.
client_header_timeout 15s;
client_body_timeout 30s;
client_max_body_size 2m;
limit_req_zone  $binary_remote_addr zone=api:10m rate=20r/s;
limit_req_zone  $binary_remote_addr zone=login:10m rate=10r/m;
limit_conn_zone $binary_remote_addr zone=per_ip:10m;
limit_req_status 429;
limit_conn_status 429;
limit_conn per_ip 100;

gzip on;
gzip_vary on;
gzip_proxied any;                          # without it, nothing that comes from the apps is compressed
gzip_min_length 1024;
gzip_comp_level 5;
gzip_types text/css application/javascript application/json application/ld+json application/xml application/rss+xml
           application/manifest+json image/svg+xml text/plain text/x-component;

map $http_upgrade $connection_upgrade { default upgrade; '' ''; }   # empty keeps the connection to the app open
proxy_http_version 1.1;
proxy_set_header Host $host;
proxy_set_header Upgrade $http_upgrade;
proxy_set_header Connection $connection_upgrade;
proxy_set_header X-Forwarded-For $remote_addr;                      # never append what the visitor sent: it can be made up
proxy_set_header X-Forwarded-Proto https;
proxy_set_header X-Forwarded-Host $host;
proxy_connect_timeout 5s;
proxy_read_timeout 60s;
proxy_buffers 16 16k;
proxy_buffer_size 16k;                     # big cookies and headers, or "upstream sent too big header" and a 502

log_format shop '$remote_addr [$time_iso8601] $host "$request_method $uri" $status $body_bytes_sent '
                'rt=$request_time up=$upstream_response_time "$http_user_agent"';   # $uri has no query string: it can hold tokens
access_log /var/log/nginx/shop.log shop;

# A name that is not ours gets no answer.
server {
  listen 80 default_server;
  listen 443 ssl default_server;
  ssl_reject_handshake on;
  return 444;
}
server {
  listen 80;
  server_name example.com www.example.com api.example.com cms.example.com;
  location /.well-known/acme-challenge/ { root /var/www/certbot; }
  location / { return 301 https://$host$request_uri; }
}
server {
  listen 443 ssl;
  server_name www.example.com;
  return 301 https://example.com$request_uri;
}

server {                                   # the site. Next.js sends its own cache headers
  listen 443 ssl;
  server_name example.com;
  location / {
    proxy_pass http://shop_site;
    proxy_buffering off;                   # the page streams
  }
  location /_next/static/ { proxy_pass http://shop_site; access_log off; }
}
server {                                   # the CMS
  listen 443 ssl;
  server_name cms.example.com;
  location / { proxy_pass http://127.0.0.1:3003; }
}
server {                                   # the API
  listen 443 ssl;
  server_name api.example.com;
  proxy_read_timeout 25s;                  # the API itself gives up after 20 s
  location / {
    limit_req zone=api burst=60 nodelay;
    proxy_pass http://shop_api;
  }
  location = /api/v1/auth/login {
    limit_req zone=login burst=10 nodelay;
    proxy_pass http://shop_api;
  }
  location ^~ /api/v1/uploads/ {
    client_max_body_size 52m;              # a little above the app's largest file (video, 50 MB), so the app sends the friendly error
    proxy_read_timeout 120s;
    proxy_pass http://shop_api;
  }
  location ^~ /api/docs { return 404; }    # besides SWAGGER_ENABLED=false
}
```

`/etc/nginx/shop-active.conf` says which slot is live. `deploy.sh` writes it:

```nginx
upstream shop_api  { server 127.0.0.1:8001; keepalive 32; }
upstream shop_site { server 127.0.0.1:3001; keepalive 32; }
```

| Part | Why |
|---|---|
| `X-Forwarded-For $remote_addr` | Overwrites what the visitor sent. With `$proxy_add_x_forwarded_for` and an app that trusts too much, anybody gets around the login limit by making up an address |
| `TRUST_PROXY_HOPS` in the API | `1` behind this nginx. With a CDN such as Cloudflare in front, nginx needs `set_real_ip_from` for the CDN's ranges and `real_ip_header CF-Connecting-IP`, or all visitors share one limit. Then it stays `1` |
| Idle connections in the API: 65 s | Longer than nginx's 60 s, or a visitor gets a 502 now and then (`backend.md`, "Timeouts from outside to inside") |
| `client_max_body_size` | A little above the app's limit. If it is smaller, staff get a bare 413 page instead of the app's message |
| `proxy_buffering off` for the site | Streaming pages arrive in pieces |
| `Upgrade` headers | WebSockets work. For long quiet ones raise `proxy_read_timeout` on that location |
| Log without the query string | Reset links and tokens are in there |

- **Security headers** come from the apps (`security.md`, "The headers"). An `add_header` in a `location` removes all those of the levels
  above it. HSTS goes on in steps, as written there.
- **Brotli** is not in the standard nginx. A CDN adds it. Gzip level 5 is good enough without one.
- **Caching:** files with a hash in the name for a year (`immutable`), HTML as Next.js says, the CMS's `index.html` never, API answers
  `no-store` unless they are public and meant to be kept. No second page cache in nginx on top of Next.js: then "publish" does not show.
- Staging gets `auth_basic` in its server block.

### 8.3 Certificates and domain

```bash
sudo certbot certonly --webroot -w /var/www/certbot --cert-name shop \
  -d example.com -d www.example.com -d api.example.com -d cms.example.com --deploy-hook 'systemctl reload nginx'
sudo certbot renew --dry-run
```

- The folder `/var/www/certbot` must exist (`server-setup.sh` makes it).
- The first time nginx cannot start, because the files are missing: begin with only the port 80 server, get the certificate, then add the
  rest.
- **Let's Encrypt gets shorter:** 90 days now, **64 days from 10 February 2027, 45 days from 16 February 2028**. A renewal fixed at "every
  60 days" will then fail. Certbot 4.1 and newer asks Let's Encrypt when to renew (ARI). Check `certbot --version`: the one from apt can be
  older, the snap is current.
- An alarm from outside when fewer than 14 days are left. A renewal that fails says nothing.
- The domain: automatic renewal, a card that is valid, the registrar's lock and two-factor on, and the **client** is the owner.
- Email from the domain needs SPF, DKIM and DMARC (`backend.md`, "Arriving").

## 9. Deploy and going back

### 9.1 The order

1. Back up.
2. Build. A broken build stops here, and nothing has changed.
3. Migrate, as **one separate step**, not in several copies of the API at the start.
4. Start the new API beside the old one, and wait until it reaches its database.
5. Build and start the new site and CMS. Look at them.
6. Move the visitors over.
7. Stop the old one, and keep its image.

Between 3 and 7 the **old code works on the new tables**. So a release only adds. Removing or renaming comes one release later. What locks a
table, long backfills and two branches with migrations: `backend.md`, "Migrations".

Two copies of the API run together for about a minute: timed jobs need a lock, or they run twice (`backend.md`, "Cron").

### 9.2 The script

`deploy.sh`, two slots called blue and green. The owner runs it on the server after `git pull` of a commit that passed CI. Tested with
stand-ins for Docker, and a real nginx and PostgreSQL: first release, second release, a build or an `nginx -t` that fails (the old one stays
live), going back. The `migrate` service and the build secret were checked with `docker compose config` only: watch them on the first run.

```bash
#!/usr/bin/env bash
# Run by the owner, on the server, in the repo checkout:  ./deploy.sh            release the checked-out commit
#                                                         ./deploy.sh <old tag>  go back to a release that is still on the disk
set -Eeuo pipefail
cd "$(dirname "$0")"
exec 9>.deploy.lock; flock -n 9 || { echo "Another deploy is running"; exit 1; }

COLOR=green                                        # the first release starts blue
if [ -f current ]; then . ./current; fi            # TAG and COLOR of what is live
if [ "$COLOR" = blue ]; then NEXT=green API=8002 SITE=3002; else NEXT=blue API=8001 SITE=3001; fi
OLD_TAG=${TAG:-none} OLD_COLOR=$COLOR
export TAG=${1:-$(git rev-parse --short=12 HEAD)}
export BUILD_API_URL="http://127.0.0.1:$API"
trap 'echo "FAILED at line $LINENO. $OLD_TAG ($OLD_COLOR) is still live."' ERR

free_mb=$(df -Pm . | awk 'NR==2 {print $4}')
[ "$free_mb" -gt 5000 ] || { echo "Only $free_mb MB free: run docker image prune -a --filter until=720h"; exit 1; }

docker compose up -d --wait db
if [ -f current ]; then sudo ./backup.sh; fi       # 1. a way back for the data
if [ $# -eq 0 ]; then
  docker compose build "api-$NEXT" cms             # 2. a broken build stops here, and nothing has changed
  docker compose run --rm --no-deps migrate
fi                                                 # 3. the old code must still work on the new tables (section 9.1)
docker compose up -d --no-deps --wait "api-$NEXT"  # 4. the process runs, and then: does it reach its database?
curl -fsS -m 5 --retry 10 --retry-delay 2 --retry-all-errors -o /dev/null "http://127.0.0.1:$API/api/v1/health/ready"
if [ $# -eq 0 ]; then docker compose build "site-$NEXT"; fi
docker compose up -d --no-deps --wait "site-$NEXT"

for path in / /sitemap.xml; do                     # 5. look at the new one before visitors do
  curl -fsS -m 20 -o /dev/null "http://127.0.0.1:$SITE$path"
done

cat > shop-active.conf <<CONF
upstream shop_api  { server 127.0.0.1:$API; keepalive 32; }
upstream shop_site { server 127.0.0.1:$SITE; keepalive 32; }
CONF
sudo cp shop-active.conf /etc/nginx/shop-active.conf
sudo nginx -t                                      # its own line: a failure on the left of && does not stop the script
sudo nginx -s reload                               # 6. visitors move over. Running requests finish on the old one
printf 'TAG=%s\nCOLOR=%s\n' "$TAG" "$NEXT" > current
docker compose up -d --no-deps --wait cms
echo "$(date -u +%FT%TZ) $OLD_TAG -> $TAG ($NEXT)" >> deploys.log

sleep 30                                           # 7. then the old one stops. Its image stays, for going back
docker compose stop "api-$OLD_COLOR" "site-$OLD_COLOR"
echo "Live: $TAG. Back: ./deploy.sh $OLD_TAG"
```

- The first time: `.env` beside it (section 7.3), `chmod +x deploy.sh`, then run it. It starts the database itself.
- Building on the server is fine for a small project with swap. When a build slows the site down, build in CI (section 16).
- The migration logs in as the owner of the tables (service `migrate`), the API as `app_user`. A database from before `db-init.sh` gets the
  user once by hand: the command stands on top of that file.
- **`a && b` hides a failure of `a` from `set -e`.** With `nginx -t && nginx -s reload` on one line a broken config went unnoticed, and the
  script stopped the version that was still live (tested). So each has its own line.
- The site is built while the new API runs, because its pages are made from the API's data. An API that is down must make the build fail,
  not make empty pages.
- **Open browser tabs** still have the old JavaScript. The site and the CMS load themselves again, once (`frontend.md`, "Failures").

### 9.3 Going back

| What is wrong | Do |
|---|---|
| The new code | `./deploy.sh <old tag>`. No build, about one minute |
| The migration failed | Nothing was switched. The old version runs. Read the error, repair, new release |
| The migration worked, but the code is bad | Go back with the code only. The added columns do no harm |
| Data was damaged | Stop writing (maintenance page), copy the broken state, restore into a **new** database, compare, then switch. Section 10.3 |

- Never run `down` on production in a hurry: it deletes what came in since.
- Keep the last three images. `docker image prune -a --filter until=720h` removes those older than 30 days that nothing uses.
- Practise it on staging before the first launch, with the clock running. Under five minutes.

### 9.4 Without Docker

PM2 on the server is fine for one small app: `pm2 start ecosystem.config.js`, `pm2 save`, `pm2 startup`, `pm2 reload shop-api` for a restart
without a gap, and `pm2 install pm2-logrotate`. Everything else here stays: backup, migration step, health check, a folder per release and a
link `current` that is switched, so going back is one command.

## 10. Backup and restore

### 10.1 What, how often, where

| What | How | How often | Kept |
|---|---|---|---|
| Database | `pg_dump -Fc`, and the roles with `pg_dumpall --globals-only` | Daily, and before each migration | 7 days, 4 weeks, 6 months |
| Uploads, public and private | Restic, only what changed | Daily, **after** the database | The same |
| `.env`, nginx config | Password manager and repository | On change | |
| Encryption keys of the app and of the backup | Password manager, **never beside the backup** | On change | For ever |

- **Another provider and another account.** In known cases one command, or one agent with a key, deleted the database and its backups
  together, because both hung on the same account.
- **The server may add but not delete.** Use a bucket with versions or object lock, or restic's `rest-server --append-only`. Then leave the
  `forget` line out of the script, and run it monthly from another machine.
- A snapshot by the provider is a good extra, not a backup.
- Losing up to a day of data is the price of a daily dump. Too much for bookings and payments? Every hour, or continuous archiving (WAL).
- Deletion protection on for the server, volume, bucket and domain.
- Somebody who asks to be deleted disappears from the backups when they expire (`security.md`, "How long").

### 10.2 The script

`backup.sh`, for root (`chown root: backup.sh && chmod 700 backup.sh`). Tested with PostgreSQL 18 and restic 0.20: a good run, a dump that is
suddenly half the size (it alarms), and the restore below.

```bash
#!/usr/bin/env bash
# Database and uploads, encrypted, on another machine. Cron as root: 15 2 * * * /srv/shop/backup.sh >> /var/log/shop-backup.log 2>&1
set -Eeuo pipefail
umask 077
. /etc/shop-backup.env      # exports RESTIC_REPOSITORY, RESTIC_PASSWORD, the storage keys and PING_URL
STATE=${STATE:-/var/lib/shop-backup.size}
trap 'curl -fsS -m 10 "$PING_URL/fail" > /dev/null || true' ERR

work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
docker exec shop-db-1 pg_dump -U shop -d shop -Fc > "$work/db.dump"
docker exec -i shop-db-1 pg_restore --list < "$work/db.dump" | grep 'TABLE DATA public migrations' > /dev/null  # readable, and ours
size=$(wc -c < "$work/db.dump"); last=$(cat "$STATE" 2>/dev/null || echo 0)
[ "$size" -gt $((last / 2)) ]             # half of yesterday's size is an alarm, not a backup
docker exec shop-db-1 pg_dumpall -U shop --globals-only > "$work/roles.sql"

# The database first, the files after it: then every file a row names is in the backup.
(cd "$work" && restic backup --quiet --host shop --tag db db.dump roles.sql)
restic backup --quiet --host shop --tag files "${VOLUMES:-/var/lib/docker/volumes}/shop_uploads/_data" "${VOLUMES:-/var/lib/docker/volumes}/shop_private/_data"
restic forget --quiet --host shop --group-by tags --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune
[ "$(date +%u)" -ne 7 ] || restic check --quiet --read-data-subset=5%

echo "$size" > "$STATE"
curl -fsS -m 10 "$PING_URL" > /dev/null   # the monitor alarms when this does not come for 26 hours
echo "$(date -u +%FT%TZ) backup ok"
```

- `PING_URL` is a check at an outside service that alarms when no ping comes. A script that never ran sends no error mail: only silence can
  tell.
- `pg_dump` reads a consistent state and does not stop anybody from working. Its version must be the same as the server's or newer.

### 10.3 Try the restore

Every quarter, before the launch, and after each change of the script. On another machine or a scratch database, with the clock running:

```bash
restic restore latest --host shop --tag db --target drill
psql -d postgres -f drill/roles.sql      # first: the dump gives rights to app_user. "already exists" is fine
createdb drill
pg_restore -d drill --no-owner --exit-on-error < drill/db.dump
psql -d drill -c 'ANALYZE'
psql -d drill -c 'SELECT (SELECT count(*) FROM tours), (SELECT count(*) FROM reviews), (SELECT max(updated_at) FROM tours)'
restic restore latest --host shop --tag files --target drill-files
```

Compare the counts with production, start the API on it, log in, open a picture and one encrypted field. Write the date and the minutes into
the runbook. A backup nobody has restored is only a hope.

## 11. Watching it

What is logged and measured in the code is in `backend.md`, "Logs, metrics, alerts". This is what stands around it.

### 11.1 Logs on the server

- Rotated: Docker 5 x 10 MB per container (in the compose file), nginx by logrotate, journal 500 MB. A full disk stops the database.
- Kept 30 days, the activity of staff a year. A copy away from the server once there is real traffic: a crash or an attacker removes the
  local ones.
- One request id through nginx, API, jobs and the error the user sees.

### 11.2 What is watched, and when it alarms

From **outside** the server: a check on the server dies with it.

| Check | How often | Alarm when | Who acts |
|---|---|---|---|
| Home page contains a known word | 1 min | 2 failures in a row, from 2 places | Now |
| `/api/v1/health/ready`, which asks the database | 1 min | The same | Now |
| A list page with content | 5 min | Empty or an error | Now |
| Certificate, domain | Daily | 14 days left, 30 days left | This week |
| Backup ping | Daily | None for 26 hours | Today |
| Disk, also inodes (`df -h`, `df -i`) | 5 min | 80 %, 90 % | Today, now |
| Memory, processor | 1 min | Over 90 % for 10 min | Today |
| Answers with 5xx | 5 min | Over 1 % | Now |
| p95 of the API | 5 min | Over 1 s for 10 min | Today |
| New kind of error (Sentry or similar, from site, CMS and API, with the release) | At once | First time seen, or 10 in an hour | Today |
| Jobs and emails that failed for good | 15 min | More than 0 | Today |
| **Silence:** no booking, order or form | Daily | None in twice the usual time | Today |

- Every alarm has one person and one action. An alarm that is ignored twice is changed or removed.
- Send a test alarm on the first of each month. Mail filters eat them.
- Alarms go to a phone, not only to an inbox. Email is often what is broken.
- Source maps go to the error service, not to the public folder.

## 12. Launch

### 12.1 Checklist

Answer each with **pass**, **fail** or **not applicable**, and how you know.

**The product**
- [ ] All checks and the production build pass on a fresh clone
- [ ] The main journeys work on a real phone and a desktop, done by somebody who did not build them
- [ ] Every form arrives, in the database and in the right inbox. The answer to the visitor arrives too, not in spam
- [ ] Payment: one real purchase and its refund, by the owner
- [ ] Loading, empty, error and 404 pages look right
- [ ] No sample text, sample people, `test` records or `#` links

**Safety**
- [ ] No open critical or high finding (`security.md`)
- [ ] Production has its own secrets. None in the code or its history (`gitleaks git .`)
- [ ] First admin account with a new password and two-factor. Test accounts deleted
- [ ] Limits on login, forms, uploads and expensive routes, tried from outside
- [ ] Swagger, debug pages, source maps and staging are closed
- [ ] The owner's port scan from outside shows only 22, 80 and 443
- [ ] Privacy text, terms, cookie choice where the law asks for it

**Running it**
- [ ] Errors reach the error tracker: a test one was sent from site, CMS and API
- [ ] Alarms of section 11.2 are on, and a test one arrived on a phone
- [ ] A backup ran by itself, and one was restored (date and minutes)
- [ ] Going back was tried, under five minutes
- [ ] The server was rebooted, and everything came back alone
- [ ] The certificate renews (`certbot renew --dry-run`)
- [ ] Load test passed at ten times the expected traffic
- [ ] Spending limits and alarms at 50, 80 and 100 % for maps, SMS, email, cloud and AI

**Found and used**
- [ ] Public site: `seo.md`, "Prove it" and "What only the owner can do"
- [ ] The test password and noindex are **off** on the live site
- [ ] Old addresses redirect
- [ ] The CMS holds real content. Staff can log in, and did three tasks alone

**Papers**
- [ ] Runbook, accounts and owners are complete (section 15)
- [ ] `.env.example` and the setup steps work on a clean machine

Launch early in the week and early in the day. Never before a weekend, a holiday or a campaign. Lower the DNS time to live to 300 s a day
before, raise it again a week after.

### 12.2 The first week

| Day | Look at |
|---|---|
| 0, first hour | Error tracker, 5xx, each form once, payment, mail, the site from a phone network |
| 1 | All new errors. 404s in the log: missing redirects? First night's backup. Disk |
| 2 to 3 | Slow queries (section 3.3) with real data. Search Console: sitemap read? |
| 5 | Ask staff what annoys them. Fix the three worst |
| 7 | Memory curve, alarms that were noise, costs so far. Then a short note to the owner |

Only repairs in this week, no new features. Each one gets a release note.

## 13. Release note

Deploying is the owner's job. Prepare this from `git log <last release>..HEAD` and `progress.md`:

```markdown
# Release <date>

**What changes for users:** <plain words>
**Before:** back up the database, new env names (never values), outside setup
**Steps, in order:** <exact commands, and whether the migration runs before or after the code>
**Migration:** <what it does, does it lock or rewrite, how long on a table of this size>
**Check after:** <page or endpoint, and what it should show>
**If it goes wrong:** <exact way back, and what cannot be undone>
**Known issues:** <what is not fixed>
```

Before you hand it over: a fresh clone builds, all migrations of the release ran on a copy with real-looking data, and somebody other than
the writer read the changes in login, permissions, payment, migrations and deleting.

## 14. Production has a problem

You cannot touch production. You work from what the owner shares.

1. **Stop the damage.** If going back to the last version ends it, say so first, with the exact command: `./deploy.sh <old tag>`. A way back
   beats a quick repair.
2. **What changed?** A release, a migration, a setting, content, a certificate, a full disk, an outside service. Start with the last change.
3. **Ask for one thing at a time**, without secrets or personal data. In this order:

   | Ask the owner to run | Shows |
   |---|---|
   | In the project folder: `export $(cat current)`, then `docker compose ps -a` | What is down or restarting. Without the first part it only says "set TAG" |
   | `df -h; df -i; free -m` | Full disk, no memory |
   | `docker compose logs --since 15m --tail 200 api-blue` | The first error (`blue` or `green`: see `cat current`) |
   | `sudo tail -50 /var/log/nginx/error.log` | 502, 413, upstream closed |
   | `curl -sI https://example.com \| head -5` | What visitors get |
   | The query "who waits for whom" in `debugging.md` | Locks |

4. **Find the cause** locally, with `debugging.md`. Compare the last good version with this one.
5. **Fix as little as possible**, with a test that failed before. Then a release note.
6. **Afterwards**, in `lessons.md`: what broke, how long, why nobody saw it earlier, and **one** change that prevents it. No blame.

| Case | First step |
|---|---|
| Site down | Back to the old version, or start the container again. Then look for the cause |
| Disk full | Remove old images and old logs. Never delete in the database folder |
| Certificate expired | `sudo certbot renew`, then reload nginx |
| Database does not start | Do not delete anything. Copy the volume first, read the log |
| Data gone | Stop writing at once. Note the time. Restore beside it |
| Somebody got in, or a key leaked | `security.md`, "Something has leaked" |
| Flood of requests | The CDN's "under attack" mode, a lower limit in nginx |
| Payment or email service down | Say so on the site. Orders wait and are tried again |

**Never believe "it cannot be undone" from a tool or an agent, nor "it is restored".** Look yourself.

## 15. Keeping it alive

### 15.1 Calendar

| When | What | About |
|---|---|---|
| Weekly | Error tracker, failed jobs, disk, backup pings, `pnpm audit --prod` | 10 min |
| Monthly | Package updates within the same major version, base images rebuilt, slow queries, 404s and broken links, one try of each form, test alarm, costs | 1 to 2 h |
| Quarterly | Restore drill, permission test, who still has access, major versions one at a time, unused code and packages, keys that are due, pinned actions, delete unused servers and copies | Half a day |
| Yearly | Domain and contracts, Node and PostgreSQL support dates, privacy text, a security audit, is all this still needed | 1 day |

- Node: only versions with long support (marked LTS). PostgreSQL: a major version is supported for 5 years.
- A serious hole in a framework is not "monthly": the same day. Follow the security notices of Next.js, NestJS and Node.
- Known debt in one list with an owner and a date (`progress.md`), or it stays for ever.

### 15.2 Cost

One table with every service: what for, price a month, who pays, renewal date, what happens when it stops. Alarms at 50, 80 and 100 % and a
hard stop where there is one. Paid calls (AI, maps, SMS) are limited per user and per day **on the server**: abuse is on your bill.

### 15.3 Runbook

`RUNBOOK.md` in the project root. A stranger can follow it at night. No secrets in it.

```markdown
# Runbook: <project>

**What runs where:** <server, address, provider, folder, ports, slots>
**Accounts:** <service | what for | owner (the client) | renews on | where the login is kept>

## Look            <links: monitoring, errors, logs, costs>
## Deploy          <commands, how long, how to check>
## Go back         <command, last tried on>
## Restore         <commands of the drill, last tried on, minutes>
## Restart         <one app, everything, the server>
## Change a secret <each one: where made, which env name, what breaks meanwhile>
## Log everybody out
## Put up the maintenance page
## Alarms          <each alarm: what it means, first step>
## Who to call     <hosting, domain, payment, developer>
```

### 15.4 Handover to the client

- [ ] Domain, DNS, hosting, storage, email, payment, app stores, analytics, Search Console: the **client** owns the account, with their card
      and their two-factor
- [ ] Code: their organisation, with the full history
- [ ] README: from nothing to a running copy in 15 minutes, tried on a clean machine
- [ ] Runbook, and the restore done once together
- [ ] A short guide for staff with pictures of **their** screens
- [ ] What is not finished, and known debt, in writing
- [ ] After the transfer: the builder's access removed, all keys changed
- [ ] Agreed in writing: who updates, who answers alarms, in which hours, at what price

## 16. Add it when

| Add | When |
|---|---|
| Staging server | A client tests before each release, or payments are involved |
| Building images in CI, with a registry | The build disturbs the server, or there are two servers |
| CDN (Cloudflare or similar) | Visitors far away, many pictures, attacks |
| Database at a provider, with point-in-time restore | A lost day costs real money, or nobody looks after the server |
| A second server and a load balancer | One hour down costs more than the second server. The site then needs a shared cache, and uploads object storage |
| Redis | A queue, or limits across two copies of the API |
| Tracing, dashboards (OpenTelemetry, Grafana) | More than three services, or slow requests nobody can explain |
| Kubernetes | Not for this kind of project |
| Feature flags | A risky change for a few users first. Remove the flag after |

## 17. Mistakes that have happened

| Mistake | Instead |
|---|---|
| `test \| tail && git commit`: the pipe hid the failure | Judge by the exit code of the command itself |
| `nginx -t && reload` in a script with `set -e`: the failure was passed over, and the live version was stopped | One command per line |
| Root login was switched off before another user could become root | `sudo` for the deploy user first, tried in a second window |
| Two copies of the API started on an empty database, both migrated, one crashed | Migrate in one separate step |
| `uploads/` in `.gitignore` and `.dockerignore` also hid `src/modules/uploads/` | Full path: `/backend/uploads/`. Look at `git status --ignored --short` |
| A test API ran from the project folder and its cleanup deleted real private files | Own folder and own `UPLOADS_DIR` for each scratch run |
| The local encryption key was replaced, and old data could not be read | Never replace a key that has encrypted something |
| The build of the site was limited by the API's own rate limit (429) | `INTERNAL_API_TOKEN` as a build secret |
| nginx allowed 1 MB, the app 10 MB: staff saw a bare 413 | nginx a little above the app |
| Backups were described in a document, never set up | A ping that alarms on silence, and a drill with a date |
| Mail failed for days and nobody knew | An alarm on failed jobs, and one on silence |
| Several large pictures at once used up the memory | Limit pixels and parallel work (`cms.md`), and memory per container |
| Bad passwords in bulk kept the processor busy with hashing | Limit before the hash |
| The API was down during the build, and empty pages went live | The build fails when the API does not answer |
| Changing `API_INTERNAL_URL` had no effect: Next.js read it at build time in `rewrites` | Know which values are fixed in the build |
| The port was already used by another project: "the CMS answers 404" | One range of ports per project, and look who answers |
| `next build` ran while `next dev` was open, and dev broke | Build in another copy, or stop dev |
| A fix was checked on a copy, not on what the owner looks at | Check on the address the owner uses |
| Errors in the load script, but all limits "passed" | Read the output of a small run first |
| The health check answered "ok" without asking the database | `/health/ready` with `SELECT 1` and a limit of 2 s |

## 18. Done means

**A test or an audit**
- [ ] Everything on the list was tried, or stands under "not checked" with the reason
- [ ] Every finding has a place, steps to repeat it and a fix
- [ ] Test data, files and servers you started are gone

**A cleanup**
- [ ] The boxes of section 4.6 are ticked, and the numbers before and after are in the report

**Files for running it (CI, Docker, nginx, scripts)**
- [ ] `actionlint`, `hadolint`, `shellcheck`, `docker compose config -q` and `nginx -t` pass
- [ ] No secret, no real address and no name of another project in them
- [ ] What could not be tried here is named, so the owner tries it first

**A release**
- [ ] The release note is complete, with the way back
- [ ] The owner has every command, and you ran none of them on production

## Sources

1. [GitHub: secure use of Actions](https://docs.github.com/en/actions/reference/security/secure-use)
2. [Next.js: self-hosting](https://nextjs.org/docs/app/guides/self-hosting) and [standalone output](https://nextjs.org/docs/app/api-reference/config/next-config-js/output)
3. [Docker: packet filtering and firewalls](https://docs.docker.com/engine/network/packet-filtering-firewalls/)
4. [Let's Encrypt: from 90 to 45 days](https://letsencrypt.org/2025/12/02/from-90-to-45), and the [Certbot changelog](https://github.com/certbot/certbot/blob/main/certbot/CHANGELOG.md)
5. [PostgreSQL: pg_dump](https://www.postgresql.org/docs/current/app-pgdump.html), and the [official image](https://hub.docker.com/_/postgres) for the data folder
6. [k6: thresholds](https://grafana.com/docs/k6/latest/using-k6/thresholds/)
7. [Google SRE: monitoring](https://sre.google/sre-book/monitoring-distributed-systems/) and [launch checklist](https://sre.google/sre-book/launch-checklist/)
