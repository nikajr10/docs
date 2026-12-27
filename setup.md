---
type: playbook
priority: 3
read_when: "`overview.md` says `status: template`, or the owner asks to set up or update this folder."
---

# Set up this folder in a project

## For the owner

**Once per computer.** This makes Claude Code look at the folder on every prompt, in every project that has it:

```bash
mkdir -p ~/.claude/hooks && cp docs/docs-router.sh ~/.claude/hooks/
```

Then ask Claude Code: `Add ~/.claude/hooks/docs-router.sh as a UserPromptSubmit hook in my user settings.`

**Once per project.** Copy the folder in, then write your prompt as usual. The first prompt also does the setup below.

```bash
git clone --depth 1 https://github.com/nikajr10/docs.git docs && rm -rf docs/.git
```

**To check that it works:** each reply starts with `Docs used:`. If that line is missing, write `follow docs/index.md`.

## For the agent: first time in a project

1. **Check the place.** The project root is the folder that holds this one. If this folder has its own `.git`, stop and tell the owner: it
   is the template itself, or a clone whose `.git` must go. Do not delete it yourself.
2. **Branch:** follow `index.md` section 3. **An empty repository:** do steps 3 to 6 on `main`, so that `main` exists, then `git switch -c njr`.
   Everything after that first commit happens on `njr`.
3. **Make every tool load the rules.** In the project root, using this folder's real name:

   `CLAUDE.md` (these lines load the files into every session, and for most subagents):

   ```markdown
   @docs/index.md
   @docs/overview.md
   @docs/lessons.md
   ```

   `AGENTS.md` (Codex, Cursor and others):

   ```markdown
   # Agent instructions

   Before doing anything else, read `docs/index.md` and follow it. For every prompt, read the files its table names before you write code,
   and start your reply with `Docs used: <files>`.
   ```

   If a file exists, add the lines at the top and keep the rest.
4. **Read the project**: package files, folders, schema and migrations, routes, roles, env example, tests, and the last 30 commits. Never
   open a real `.env`. Run the check commands and note what passes.
5. **Fill in** `overview.md` and `architecture.md`: replace each `<placeholder>` and remove the comments. Write only what you saw, and
   **Needs Verification** where you are unsure. Set `status: filled`. Put today's state in `progress.md`. Leave `decision.md` and
   `lessons.md` empty unless there is something real.
   For a new project, fill in `overview.md` from the owner's words and leave `architecture.md` until there is code.
6. **Commit** this folder and the two root files as one commit.
7. **Tell the owner** in a few lines what the project is, which checks pass, and which core skills from `skills.md` are missing. Then carry on
   with their prompt.

## Updating a project that has an older copy

The five project files hold that project's facts, so they are never overwritten.

1. Get the new version into a temporary folder and copy everything over, except `overview.md`, `architecture.md`, `decision.md`, `lessons.md`,
   `progress.md` and `.git`.
2. Older copies had more files. **Move their project facts first:** `project-description.md` into `overview.md`; `phases.md` and
   `suggestion.md` into `progress.md`; any open request in `prompt.md` into `progress.md`.
3. Then delete the old generic files that no longer exist in the new version. Keep any file that the project itself added, and list it in
   `overview.md` under **Other project docs**.
4. Update the root `CLAUDE.md` and `AGENTS.md` as above. Fix references to removed files in the project files.
5. Commit it as one docs-only commit.
