---
type: playbook
priority: 2
read_when: The task is a bug, crash, failing test, regression, slowness, or behaviour that looks wrong.
---

# Fix a bug

A bug report names a symptom. Your job is to find the cause. A fix you cannot explain is a guess, and a guess that
happens to work comes back later.

**Find it fast**

| Looking for | Section |
|---|---|
| The way of working, always | 1 |
| "It looks like this, what is it?" | 2 |
| Where in the chain it breaks | 3 |
| NestJS, TypeORM, PostgreSQL | 4 |
| Next.js, React, browser | 5 |
| CORS, cookies, login | 6 |
| Docker, nginx, env | 7 |
| Slow, memory, tests that fail sometimes | 8 |

## 1. Seven steps

### 1.1 Reproduce it

Make the bug happen yourself before you touch any code. Use the real path: run the app, call the endpoint, or write a
failing test.

- If it reproduces, keep that exact command or steps. They become your proof.
- If it will not reproduce, compare what differs: data, role, browser, screen size, language, time zone, environment, version, order of
  actions, speed of the network. Check whether it was already fixed. Do not change code on a hunch. If you still cannot reproduce it,
  report what you tried and ask for one specific detail.

### 1.2 Gather evidence

- Read the full error and stack trace, from the first line. The **first** error matters, the rest often follow from it.
- With a correlation id from the user, search the API log for it: all lines of that request are together.
- Check `git log -p --since='2 weeks' -- <file>`. If it used to work, find the change that broke it:

```bash
git bisect start HEAD <last good commit>
git bisect run sh -c 'pnpm --filter backend test bookings'    # any command that fails when the bug is there
git bisect reset
```

- Look at the real data, on a local database only.

### 1.3 Trace to the cause

Follow the value backwards, from where it fails to where it first went wrong. The place that throws is often not the place that is broken.

Write the cause as one sentence you could defend: "`X` happens because `Y` passes `Z` when `W`". If you cannot, you have not finished this
step.

Test one idea at a time. Add a log or an assertion, run it, and look. Remove it afterwards. After three wrong ideas stop guessing: write
down what you **know**, what you only believe, and test the beliefs.

**First belief to test: your code is running.** Write a deliberate error into the file. Nothing changes? Wrong file, old build, another
port, another process, a cache.

### 1.4 Find every place it applies

Before you edit, search for everything that calls the broken code and every place that copies the same pattern.

- If several callers are affected, fix the shared code once. One guard in the shared function is a smaller and safer
  change than a guard in every caller.
- Input from outside is different. If a request can leave a value out, check it at the boundary, as in
  `security.md`, and keep the shared code strict. A guard deep inside can stop the crash and still let bad data in.
- If the ticket names one path and three others have the same flaw, fix all of them. The owner reported one symptom,
  not one bug. If a fix needs the owner's yes (`index.md` section 3), ask about that one.

### 1.5 Fix it

- Write the test first when you can, and watch it fail for the right reason.
- Change as little as fixes the cause. Do not refactor at the same time.
- Do not patch the symptom. Do not add a null check to hide a value that should never be null. Find out why it is null.
- Do not loosen a type, disable a test, widen a catch, add a retry, a `setTimeout` or a longer timeout to make the failure go away, unless
  that really is the correct fix and you can say why.
- Rows that are already wrong in the database need a repair too: tell the owner, with the query that finds them.

### 1.6 Prove it

1. The original reproduction no longer fails, on the address the owner looks at.
2. The new test passes, and it failed before the fix.
3. The check commands pass.
4. Nearby behaviour still works. See `workflow.md` step 5.

### 1.7 Record

- Say the cause, the fix and how you proved it in your report.
- If this bug could easily recur or cost real time, add it to `lessons.md`.

## 2. Symptom and usual cause

| Symptom | Often really is |
|---|---|
| Works locally, fails in staging | Env value missing or fixed at build time, upper and lower case in file names, another Node or PostgreSQL version, proxy limits |
| Fails sometimes | A race, a missing `await`, shared state, test order, the clock, two copies of the API |
| Fails around midnight, or one day off | A date through `new Date('2026-03-14')` or `toISOString()`, the server's zone instead of the business's |
| Works for admin, not for others | A missing role on the route, a query that filters by owner, a list that hides instead of refusing |
| Wrong number | Money as float, a join that counts rows twice, text added as text (`'5' + 1`), rounding at each step |
| `numeric` or `bigint` arrives as text | The PostgreSQL driver does that on purpose. Convert in one place |
| Shows old data | Browser cache, TanStack key without the filter, no refresh after saving, cache tag not cleared, CDN. Section 5.2 |
| A row appears on two pages, or on none | Sorting without a unique last column |
| Fails only with real data | Null, empty text, unicode, very long text, old rows from before a migration, a deleted parent |
| The fix did nothing | Wrong file, old build, server not restarted, another process on that port, cached output |
| Passes alone, fails in the suite | Rows, mocks, env or fake clocks left behind by another test |
| Saved twice | Double click, a retry after a timeout, an effect that runs twice in development, a webhook sent again |
| Saved, but a field is missing | The field is not in the DTO (`whitelist` removes it), or the form does not register it |
| 400 "property x should not exist" | The form sends a field the DTO does not know |
| Empties a field that nobody touched | The form sends `""` or `null` for "not loaded". Only send what changed |
| 404 for a route that exists | Prefix or version missing, `/:id` declared before `/export`, wrong method, another project on the port |
| 413 | nginx `client_max_body_size`, the body limit of the app |
| 429 for everybody at once | The API sees the proxy's address for all visitors: `trust proxy` |
| 502 now and then | The API closes idle connections before nginx, or it restarts (memory) |
| 504 | A slow query, a lock, an outside call without a time limit |
| `ECONNREFUSED` | Not started yet, wrong port, or `localhost` inside a container |
| Everything hangs, no error | Connection pool empty: a transaction not finished, a query runner not released |
| Works until the next deploy | Files or state kept in the container |

## 3. Where in the chain

Cut the chain in half, look, and go on in the broken half:

```text
click -> request in the browser -> nginx -> controller -> service -> SQL -> row -> answer -> cache -> screen
```

| Look at | How |
|---|---|
| Does the request leave, and with what? | Network tab: address, method, body, cookie |
| Is the answer right? | The same request with "Copy as cURL" in the terminal |
| Answer right, screen wrong | Section 5 |
| Answer wrong | Run the SQL of that request by hand (4.2) |
| SQL right, answer wrong | Mapping, DTO, response class |
| Row wrong | Who writes it? Search the table name, the activity log |

## 4. Backend

### 4.1 NestJS

| Message or sign | Cause, and what to do |
|---|---|
| `Nest can't resolve dependencies of the XService (?)` | The `?` marks the missing one. Its module does not export it, is not imported, or the entity is not in `TypeOrmModule.forFeature`. If it says `undefined`: a circular import |
| A guard, pipe or interceptor does not run | Not registered globally, or `app.use` routes, which guards do not cover |
| Validation does nothing | The DTO is imported with `import type`, is an interface, or a nested field misses `@Type(() => Child)` |
| A number in the query is text | `transform` is off, or `@Type(() => Number)` is missing |
| `?active=false` counts as true | `Boolean('false')` is `true`. Use an explicit `@Transform` |
| "Cannot set headers after they are sent" | Two answers: a missing `return`, or `@Res()` mixed with a return value |
| The process ends without a message | An unhandled rejection: a promise without `await`. Lint rule `no-floating-promises` |
| An endpoint never answers | A forgotten `await next()`, a promise that never settles, no time limit on `fetch` |

```bash
node --inspect dist/main.js                                   # then chrome://inspect: breakpoints
NEST_DEBUG=true node dist/main.js                             # how Nest resolves what it injects
curl -s -i -X POST localhost:8000/api/v1/tours -H 'content-type: application/json' -d '{"title":"x"}'
```

### 4.2 TypeORM

- See the SQL: `logging: ['query', 'error']` and `maxQueryExecutionTime: 300` in the data source, only locally. The values are printed
  too: never in production.
- One query: `console.log(qb.getQueryAndParameters())`. Then run it in `psql` with `EXPLAIN (ANALYZE, BUFFERS)`.

| Sign | Cause |
|---|---|
| Relation is `undefined` | Not loaded. Name it in `relations` or the join |
| Deleted rows are missing from a join | Soft delete is applied. `withDeleted()` |
| Too few rows with `take` and a join, or a second query | TypeORM pages the parents in an extra query. `limit` with a join cuts children |
| `update()` changed all, or nothing | An `undefined` in the condition. TypeORM 1 throws, older ones ignore it |
| `updated_at` did not change, no event fired | `update()` and raw SQL do not run entity hooks and cascades |
| "No changes in database schema" though something changed | The entity is not in the list of the data source, or `dist` is old. Build first |
| A migration wants to drop a column you only made longer | TypeORM does that. Write it by hand (`backend.md`, "Migrations") |
| Save is slow | One `INSERT` for each child, and a `SELECT` before it |

### 4.3 PostgreSQL

Who waits for whom, and which connections are open:

```sql
-- Who waits for whom
SELECT blocked.pid, blocked.query AS waiting, blocking.pid AS by_pid, blocking.state, blocking.query AS holding,
       now() - blocking.xact_start AS open_for
FROM pg_stat_activity blocked
JOIN LATERAL unnest(pg_blocking_pids(blocked.pid)) AS b(pid) ON true
JOIN pg_stat_activity blocking ON blocking.pid = b.pid;

-- Connections by state. "idle in transaction" that stays is a forgotten COMMIT
SELECT application_name, state, count(*), max(now() - state_change) AS longest
FROM pg_stat_activity WHERE datname = current_database() GROUP BY 1, 2 ORDER BY 3 DESC;
```

| Code | Means | Look at |
|---|---|---|
| `23505` | Unique value exists | A double click, or two requests at once. Answer 409 |
| `23503` | The parent is missing, or children exist | Order of saving, a deleted parent |
| `23502` | A needed value is null | DTO, the default |
| `22P02` | Text is not a UUID, number or enum value | `ParseUUIDPipe` |
| `40P01` | Deadlock | Two transactions lock the same rows in a different order. Sort the ids, try again |
| `40001` | Two transactions collided | Try again, the whole transaction |
| `55P03` | Waited too long for a lock | The query above |
| `57014` | Statement took too long | The plan, an index |
| `53300` | Too many connections | Pool size times copies, connections not given back |

- "idle in transaction" for minutes: a transaction whose `commit` never came, usually an error between start and end without `finally`.
- An index is not used: the condition wraps the column (`lower(email)`), the type differs, the table is small, or `ANALYZE` is due.
- Is it really this database? `SELECT current_database(), inet_server_port(), version();`

## 5. Website and CMS

### 5.1 React

| Sign | Cause |
|---|---|
| Too many renders | `setState` during rendering, or an effect that sets what it depends on |
| An effect runs twice in development | Strict Mode, on purpose: your cleanup is missing |
| Old value in a handler or timer | It was made in an earlier render. Use the updating form `set(x => x + 1)` |
| The input loses focus at each letter | A component defined inside another one, or a changing `key` |
| Rows mix up their text after sorting | `key={index}` |
| The answer for "ab" replaces the one for "abc" | Old requests are not cancelled: pass `signal` |
| The form shows old values | `defaultValues` are read once. `reset(data)` after loading, or `values` |
| A white page | An error without a boundary. The first red line in the console |

TanStack Query: open its Devtools. Is the key exactly the same where it is read and where it is cleared? Is the filter part of it?

### 5.2 Next.js: old or missing data

1. Production or `next dev`? They cache differently. Prove cache bugs with `next build && next start`.
2. `curl` the API: is it new there? If not, it is no cache problem.
3. `curl -sI` the page. `x-nextjs-cache` (`HIT`, `STALE`, `MISS`) is there without `cacheComponents`. With it the header is missing
   (tested), so use the debug value below.
4. Did the refresh call arrive? The log of `app/api/revalidate`: secret, tag, status.
5. Same tag in `cacheTag()` and `revalidateTag()`? With a `fetch` inside `'use cache'`: `cache: 'no-store'`, or there are two caches.
6. Two copies of the site: each has its own cache.
7. The browser: a private window. Then the CDN.

`NEXT_PRIVATE_DEBUG_CACHE=1` prints what the cache does. `next build --debug-prerender` shows the real line of a prerender error.

| Message | Cause |
|---|---|
| Hydration failed | HTML from the server differs from the browser's: time, random values, `window`, a date in another zone or language, `<p>` around a `<div>`, a browser extension. `frontend.md`, "Hydration" |
| "Uncached data was accessed outside of `<Suspense>`" | A read during the request without `'use cache'` and without `<Suspense>` around it |
| `params.slug` is undefined | `params` is a promise: `await` it |
| Functions cannot be passed to Client Components | Pass data, or make it a Server Action |
| `process.env.X` is undefined in the browser | No `NEXT_PUBLIC_`, or not there during the build |
| 200 for a page that does not exist | `frontend.md`, "A real 404" |
| 500 for unknown pages behind a proxy | `HOSTNAME=127.0.0.1` and a rewrite: Next.js calls itself. Use `0.0.0.0` |
| Works in dev, build fails | Something reads the API during the build, and it does not run |

### 5.3 Look and layout

- Select the element, read **Computed**, and see which rule wins. Do not add `!important`.
- Scrolls sideways: `document.querySelectorAll('*').forEach(e => e.getBoundingClientRect().right > innerWidth && console.log(e))`.
- `z-index` does nothing: a parent has `transform`, `opacity` or `isolation` and makes its own layer.
- `sticky` does nothing: a parent has `overflow: hidden`.
- A Tailwind class does nothing: its name was put together from parts in the code.
- Only on iPhone: test in WebKit with Playwright. `100vh`, inputs under 16 px that zoom, date parsing, blocked cookies.

## 6. CORS, cookies, login

"Blocked by CORS" is what the browser says when it may not read the answer. The true cause is often a 500 or 502 without the headers. Ask
the server directly:

```bash
curl -s -i -X OPTIONS localhost:8000/api/v1/tours -H 'Origin: http://localhost:5173' -H 'Access-Control-Request-Method: PATCH'
curl -s -i localhost:8000/api/v1/tours -H 'Origin: http://localhost:5173' | grep -i '^access-control'
```

| Sign | Cause |
|---|---|
| Works in curl, not in the browser | Origin not in the list: a slash at the end, `127.0.0.1` instead of `localhost`, another port, `www` |
| Only with `PATCH`, `DELETE` or JSON | The question before it (`OPTIONS`) is answered by a guard or nginx |
| Login works, the next request is 401 | The cookie is not kept or not sent |
| Cookie not kept | `Secure` over `http`, a wrong `Domain`, `SameSite=None` without `Secure`. Network tab, Cookies: the yellow triangle says why |
| Cookie not sent | `credentials: 'include'` is missing, or site and API are different sites (`a.com`, `b.com`) with `Lax` or `Strict` |
| Logged out at random | Two copies with different secrets, sessions in memory, the server clock |
| 403 on writing only | The check of the `Origin` (`security.md`, "CSRF: another site uses the login of our user") |

Never repair these with `origin: '*'`, by switching off a guard, or by moving the token into `localStorage`.

## 7. Docker, nginx, env

```bash
docker compose ps -a                              # running, restarting, exit code. "set TAG": first export TAG=local
docker compose logs --tail 100 api-blue           # the service name of compose.yaml
docker inspect <container> --format '{{.State.OOMKilled}} {{.State.ExitCode}} {{json .State.Health}}'
docker compose exec api-blue sh                        # look inside
docker compose exec api-blue nc -zv db 5432            # can it reach the database?
docker compose config --quiet                     # is the file valid?
lsof -nP -iTCP:8000 -sTCP:LISTEN                   # which program has this port
```

| Sign | Cause |
|---|---|
| Exit 137 | Killed: out of memory, or `kill -9` after the stop time |
| Exit 1 at the start | Read the first lines: usually a missing env value |
| `localhost` does not answer from a container | There it means the container itself. Use the service name, `db:5432` |
| A changed env value has no effect | The container must be made again (`up -d`, not `restart`). `NEXT_PUBLIC_` and `VITE_` need a new build |
| "Module not found" only in the image | `.dockerignore` hides it, or upper and lower case |
| Permission denied on uploads | The volume belongs to root, the app runs as `node` |
| The change is not in the image | A cached layer or an old tag |
| nginx 502 | `error.log`: "connection refused" (app is down), "prematurely closed" (it crashed), "too big header" (buffers) |
| nginx takes the wrong site | `server_name`, the default server. `nginx -T` shows all |
| A header disappeared | `add_header` in the inner `location` |

Never print a whole `.env` or `docker compose config` into a chat or report: they hold secrets.

## 8. Special cases

- **Test that fails sometimes.** Do not run it again until it is green. Run it 50 times to get the rate:
  `for i in $(seq 50); do pnpm test bookings || break; done`. Then look for a race, the clock, shared rows, the order of tests, a wait for
  a fixed time.
- **Race.** Make it certain: `race.mjs` of `release.md`, or a pause between reading and writing. Then lock or make it one statement
  (`backend.md`, "Writing: transactions, locks, races").
- **Slow.** Measure first: Network tab (many requests? one slow? a large one?), then the number of queries, then the plan of the slowest.
  `node --cpu-prof dist/main.js` writes a profile that Chrome opens. For the order of repair see `release.md`, "Load test".
- **Memory grows.** `release.md`, "Soak and memory".
- **After an update.** Read the changelog between the two versions in the lockfile. Go back to the old version to confirm that it was the
  update.
- **Only for one user.** Their role, their data, their old browser tab from before the deploy, an extension, their clock.
- **Production problem.** `release.md`, "Production has a problem". Do not connect to production.

## 9. Mistakes that have happened

| Mistake | Instead |
|---|---|
| An hour in the wrong place: another project answered on that port | `lsof` first |
| A fix proven on a copy, while the owner saw the old one | Prove it on the owner's address, after a restart |
| `?? 'default'` did not help against an empty env value | An empty value is `""`, not `undefined` |
| Only the reported page was repaired, three others had the same query | Step 1.4 |
| The error was hidden by a `catch` that returned an empty list: the page "had no tours" | Let it fail, and show an error |
| A longer timeout "repaired" a missing index | The plan of the query |
| The new build was tested against an old `dist` | Delete `dist`, build, look at the time of the file |

## 10. Done means

- [ ] You can say the cause in one sentence, and the evidence for it
- [ ] The steps that failed now work, and a test failed before and passes now
- [ ] All places with the same flaw were searched, and repaired or reported
- [ ] No check, type, limit or protection was weakened
- [ ] Debug output and temporary files are gone
- [ ] Wrong rows that the bug left behind are named in the report
