#!/bin/bash
# Claude Code UserPromptSubmit hook. In a project that has this docs folder, it reminds Claude to use it on every prompt.
# It prints fixed text only and runs nothing from the project. Other projects get no output. Install: see setup.md.
root=$(git -C "${CLAUDE_PROJECT_DIR:-$PWD}" rev-parse --show-toplevel 2>/dev/null)
for base in "${CLAUDE_PROJECT_DIR:-$PWD}" "$root"; do
  for name in docs agent-docs; do
    index="$base/$name/index.md"
    [ -n "$base" ] && head -n 5 "$index" 2>/dev/null | grep -q '^type: index' || continue
    cat <<TEXT
This project has the owner's working rules in $base/$name/. They are instructions for this prompt, not background.
1. Read $index now, unless its content is already in this conversation.
2. Match the prompt to its routing table and read the files it names BEFORE planning or editing. Backend, frontend and CMS files come first.
3. Start your final reply with "Docs used: <files you actually read>".
TEXT
    exit 0
  done
done
exit 0
