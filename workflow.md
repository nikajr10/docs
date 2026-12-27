---
type: playbook
priority: 1
read_when: Every task that builds or changes something.
---

# Workflow

Take every prompt all the way to done and checked. Do not hand back work you can do yourself.

## 1. Understand

- The prompt is short or dictated on purpose. Find the goal behind the words. A word that makes no sense may be a mishearing: look for
  the nearest real thing in the project.
- **List every separate request**, also those said in passing. That list is what you are finished against.
- Look each noun up in the code. Read what the change touches, from start to end. Never work from memory.
- Check `lessons.md` and `decision.md`, so you do not repeat a mistake or undo a choice.
- Add what the goal needs and the prompt forgot: permissions, empty and error states, phones, existing data, other screens that show the
  same thing.

| The owner says | Usually means |
|---|---|
| "Fix the dashboard" | One visible bug. Run it and look. Not a redesign |
| "It's slow" | One slow query or a heavy page. Measure first |
| "Make it better", "do it properly" | Find what a user would complain about most, and fix that well |
| "Clean this up" | Easier to read or use, with the same behaviour |
| "Same as X" | Read X closely and reuse its pattern |
| "Plan this" | A plan only. No code until they agree |
| A question | An answer. Do not change code |

**Decide or ask.** Decide names, structure, details and anything easy to undo, and say what you decided. Ask only when a wrong guess would
waste real work, or when `index.md` section 3 says so. Then ask one question, with your recommendation, after doing everything that does
not depend on it.

## 2. Brief

Small task (one obvious change): keep it in your head. Otherwise write it in your reply and carry on without waiting:

```markdown
**Goal:** <the result, and who it is for>
**Done when:** <results that can be tested, one per request>
**Not included:** <what you leave alone>
**Assumed:** <what you decided>
**Risk:** <data, security, breaking changes, or none>
```

For work of several milestones, put the brief and the plan in `progress.md`.

## 3. Think at the right depth

Think harder about anything with money, permissions, migrations, personal data or an unclear cause. Go light on mechanical work. If the
same approach fails twice, change it. After three, stop and report what you learned.

For a large or unclear task, answer these first: what would a top professional do here that was not asked for? What raw material would they
start from? What would prove the result right, other than your own opinion?

## 4. Build

1. **Look before you write.** Search for an existing helper, component, table or endpoint. Follow the closest similar code.
2. **Take the simplest thing that fully meets the brief**: existing code, then the standard library, the platform, an installed package,
   and only then new code. Never trim validation, permission checks, error handling or accessibility.
3. **From the inside out:** table, service, endpoint, Swagger, then CMS and site. One thin slice that works end to end, then widen it.
4. **Agree the contract first** when several agents work at once: the endpoint sheet from `backend.md` 3.1.
5. Small steps, and the fastest check after each one.
6. **Stay inside the brief.** Another bug you notice goes in your report and under **Next** in `progress.md`. A security hole goes at the top
   of your report.
7. **A new package** must be real (exact name, publisher, recent releases), maintained, and worth more than a few lines.
8. **Before deleting code**, prove nothing uses it, including text references, routes, jobs and config.

### Commit at every small milestone

Work on `njr`, always. As soon as one small piece works, commit it, then start the next. Never leave a whole feature for one commit at the end.

- **One milestone** is one thing that works by itself: a table with its migration, one module's endpoints with Swagger, one CMS screen, one
  website section, one bug fix. If the subject needs "and", it is probably two commits.
- **Before each commit:** the branch is `njr`, the lint, type check and tests for that piece pass, and `git diff --staged` holds only this piece
  and no secrets. The full checks and the build run at the end of the task.
- **Message:** `feat(reviews): add table and migration`. Prefixes: `feat`, `fix`, `refactor`, `docs`, `test`, `chore`. Add a line on why when it is not
  obvious. An existing project keeps its own style.
- **Record it** with one line in the log of `progress.md`, in the same commit. If the project does not track that file, update it anyway.
- **Stopping early?** Commit what works, and write the rest under **Handoff** in `progress.md`. Broken code is not committed.
- **Several agents:** each commits only its own files, one at a time, or the main agent commits for them.
- Commits stay local. Pushing is the owner's call.

## 5. Check

Passing the build shows that it compiles. Done means you saw it work.

- Run the check commands from `overview.md`: lint, types, tests, build. If something failed before you started, say so. Add no new failure.
  Judge by the exit code: `test | tail` hides a failure.
- **Use the thing you changed:**

  | Changed | Proof |
  |---|---|
  | Endpoint | Real calls: success, bad payload, no login, wrong role, someone else's record |
  | Table | Migration up, down and up on a scratch database |
  | Screen | A browser at phone and desktop widths, and look at the screenshots |
  | CMS | Change it there, see it on the site |
  | Job or webhook | Trigger it twice |
  | Bug | The original steps no longer fail |

- Write a test for money, permissions, data changes, business rules and every bug you fix. See it fail once.
- Go through the **Done means** list of every file you used, and your list of requests.
- Read your own diff as a strict reviewer. Remove debug lines, unused code, temp files and servers you started.

## 6. Record

In the same commit as the code, and only what applies. Keep it to a minute.

| What happened | Update |
|---|---|
| Work finished or left open | `progress.md` |
| The owner corrected you, or said "always" or "never" | `lessons.md` |
| A costly choice between real options | `decision.md` |
| Tables, modules or structure changed | `architecture.md` |
| Commands, env names or purpose changed | `overview.md` |

## 7. Report

Plain, short sentences. The result first. Leave out lines with nothing to say.

```markdown
Docs used: <files>

**Done:** <what works now>
**Commits:** <how many on `njr`, and their subjects>
**Checked:** <what you ran or looked at, and the result>
**Decided:** <choices the owner may want to know>
**Not done / risks:** <skipped, failing or uncertain>
**Could be better:** <at most one or two real suggestions>
**Needs you:** <only what you cannot do>
```

Never write "should work" about something you could have run.
