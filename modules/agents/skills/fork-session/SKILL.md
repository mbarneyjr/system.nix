---
name: fork-session
description: |
  Open a copy of the current conversation as a second interactive Claude Code session in a new Rex pane.
  Use when the user invokes /fork-session, or asks to fork or branch this session into a pane.
---

Run this command one time:

```sh
rex split -b "$REX_BLOCK" --split=right --label "fork" --json -- claude --resume "$CLAUDE_CODE_SESSION_ID" --fork-session
```

The new pane holds a session with a new session ID and the conversation history up to this point.
The current session does not change.

If `REX_BLOCK` is empty, the session is not in a Rex pane.
Do not run the command.
Give the user the `claude` part of the command to run in a second terminal.

Then tell the user these two facts in one or two sentences:

- The fork is in the pane with the label "fork".
- The two sessions share one directory, so a file edit in one session is visible to the other.
