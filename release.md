---
type: playbook
priority: 2
read_when: The owner asks for an audit, a review, a load test, a launch check or a release, or production has a problem.
---

# Audit, launch and release

Nothing here starts by itself. The owner asks for it.

## 1. Audits

| The owner asks for | Do this | Report in the project root |
|---|---|---|
| Security audit | The **security-audit** skill (`skills.md`), and every rule in `security.md` | `Security-Report.md` |
| Backend or API review | Every rule in `backend.md` and `security.md`, table by table and endpoint by endpoint | `Backend-Report.md` |
| Frontend or UX review | `frontend.md` and the checklist of `laws-of-ux.md`, on every screen | `Frontend-Report.md` |
| CMS review | `cms.md`, and the task test: do ten real staff jobs in it | `CMS-Report.md` |
| Code quality or cleanup | `/code-review` and `/simplify`, module by module | `Code-Report.md` |
| SEO review | `seo.md`, on the public HTML | `SEO-Report.md` |
| Load or worst case | Section 2 | `Load-Report.md` |

**How**

1. List everything first: each route, table, screen or file. That list is what you tick off. Nothing is skipped silently.
2. Large project: split it between subagents by module, and check their findings yourself.
3. Findings come from code you read or a test you ran, with `file:line`. Mark the rest **Needs Verification**.
4. An audit reports. It changes code only when the owner asked for fixes too.
5. One report per kind, replaced on each run. A report with open security holes is not committed.

**The report:** verdict in three sentences, the top five, then each finding (severity, place, what happens, fix), then what is good, then
what was not checked. Severity: Critical, High, Medium, Low.

## 2. Load and worst case

Local only, or on staging when the owner names it, with made-up data, in a temporary folder that you remove at the end.

- **Every role does every main job** from start to end. Screen, API and database agree.
- **Bad input:** empty, null, wrong type, very long, unicode and Nepali text, negative, zero, huge numbers, leap days, time zones, broken
  JSON.
- **Bad timing:** double click, the same request twice, two people on one record, the last seat bought twice, a session ending mid-form.
- **Load** with k6 or autocannon: normal, a sudden peak, then more until it breaks. Record p95, errors and the breaking point.
- **Failures:** database down, email service down, slow network, a restart in the middle of a request, a job that runs twice.
- **Afterwards:** remove the test data, files and servers, and compare `git status` with the start.

## 3. Launch check

Answer each with pass, fail or not applicable, and why.

- [ ] All checks and the production build pass on a clean copy
- [ ] The main journeys work in a real browser, on a phone and a desktop
- [ ] No open critical or high finding in security
- [ ] Production has its own secrets. None are in the code or its history
- [ ] Limits on login, forms and expensive routes
- [ ] Swagger, debug mode and source maps are closed
- [ ] Error tracking and logs work, without personal data
- [ ] Backups run, and one was restored as a test
- [ ] The way back is written down and tried
- [ ] Public site: `seo.md` sections 9 and 10
- [ ] The CMS holds real content, and staff can log in

## 4. Release note

Deploying is the owner's job. Prepare this from `git log <last release>..HEAD` and `progress.md`:

```markdown
# Release <date>

**What changes for users:** <plain words>
**Before:** back up the database, new env names (never values), outside setup
**Steps, in order:** <exact commands, and whether the migration runs before or after the code>
**Check after:** <page or endpoint, and what it should show>
**If it goes wrong:** <exact way back, and what cannot be undone>
**Known issues:** <what is not fixed>
```

## 5. Production has a problem

You cannot touch production. You work from what the owner shares.

1. **Stop the damage.** If going back to the last version ends it, say so first, with the exact command.
2. **Find the cause** locally, with `debugging.md`. Compare the last good version with this one. Ask for one thing at a time, without
   secrets or personal data.
3. **Fix as little as possible**, with a test that failed before.
4. **Afterwards**, add what should have caught it to `lessons.md`.
