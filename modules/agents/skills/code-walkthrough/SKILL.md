---
name: code-walkthrough
description: Walk the user through code changes step by step in Neovim, with the relevant lines highlighted and a short note for each step. Use when the user invokes /code-walkthrough or asks for a walkthrough or explanation of uncommitted changes, a branch, a commit range, or a pull request.
---

Explain a set of code changes to the user in the Neovim editor. You write a plan of ordered steps. Neovim shows one step at a time: it opens the file, highlights a line range, and shows your note. The user answers each step with a key. Neovim sends you a message only when the user does not understand, asks a question, or ends the walkthrough.

This skill needs Rex and the `barney.core.walkthrough` Neovim module. If `$REX_BLOCK` is not set, tell the user and stop.

## 1. Resolve the target

The user names the target. If the user names none, use the uncommitted changes.

| Target | Diff | `base` in the plan |
| --- | --- | --- |
| Uncommitted changes | `git diff HEAD`, and the untracked files | `HEAD` |
| A branch | `git diff $(git merge-base main BRANCH)...BRANCH` | the merge base commit |
| A commit range | `git diff A..B` | `A` |
| A pull request | `gh pr diff NUMBER` | the merge base commit |

Line numbers in the plan refer to the files in the work tree. If the work tree does not contain the target, tell the user which ref to check out, and stop.

## 2. Understand the change

1. Read the full diff.
2. Read each changed file around its hunks, not only the hunks.
3. Read the code that the change depends on: callers, called functions, shared modules, types, and configuration. Read this code also when it is outside the diff.
4. Find the purpose of the change. Use the commit messages, the pull request description, and the conversation.

Do not write the plan until you can state the purpose of the change in two sentences.

## 3. Write the plan

Write the plan as a JSON file in the scratchpad directory.

```json
{
  "root": "/absolute/path/of/the/repository",
  "base": "HEAD",
  "agent_block": "block:... (the value of $REX_BLOCK)",
  "steps": [
    {
      "id": "overview",
      "title": "Overview",
      "note": "Markdown text."
    },
    {
      "id": "cache-key",
      "title": "The cache key includes the path",
      "file": "src/cache.ts",
      "first": 40,
      "last": 52,
      "anchor": "export function cacheKey(request: Request): string {",
      "note": "Markdown text."
    }
  ]
}
```

- `id`: a short kebab-case name, unique in the plan. Messages from Neovim refer to a step by its `id`.
- `title`: the one point of the step, in eight words or fewer.
- `file`: a path relative to `root`, or an absolute path for code outside the repository. Omit `file`, `first`, and `last` for a step that has no code. Neovim then shows the note in the center of the editor.
- `first`, `last`: the line range to highlight, 1-based and inclusive. Start the range at a line that is not empty.
- `anchor`: the exact text of line `first`, without the space at its start and end. Each step with a `file` must have one. Neovim finds the line with this text that is nearest to `first` and starts the highlight there, with the same number of lines. Thus a range stays correct when lines above it change.
- `note`: Markdown. Neovim shows it in a floating window that is 88 columns wide, adjacent to the range.

Rules for the steps:

- Make the first step an overview without a file: the purpose of the change, and the parts that the walkthrough covers.
- Put the steps in the order that makes the change easiest to follow. This is usually the order of the data flow or the call flow, not the order of the files.
- Give each step one point. Split a hunk that makes two points into two steps.
- Keep each range short, 30 lines or fewer when possible. The user must see the note and the range on one screen.
- Add a step for unchanged code when a later step depends on it. Say in the note that the code did not change.
- Leave out changes that need no explanation, such as formatter output and renamed imports. Name them in one sentence in the overview.
- Make the last step a summary without a file only when the change has a consequence that no single step shows.

Rules for the notes:

- Say what the code does and why the change makes it so. Do not repeat the code in words.
- Use five sentences or fewer. Refer to identifiers with backticks.
- For deleted code, highlight the lines adjacent to the deletion and show the removed lines in a fenced `diff` block in the note.
- Write for a reader who knows the language but not this code, unless the conversation shows more knowledge.

Before you load the plan, read each range again and make sure that `first` and `last` contain the code that the note describes.

`load` and `insert_steps` do not start if a file has no line with the `anchor` text of a step. They then print `anchor not found in steps: IDS`. The code of those steps changed after you read it. Read the files again, correct those steps, and make the call again.

## 4. Find or open Neovim

Each Neovim instance in a Rex pane listens on a socket named after its block:

```text
~/.local/state/nvim/walkthrough/<block ID without the "block:" prefix>.sock
```

1. List the blocks of the session: `rex block ls --json`.
2. For each block ID, check that the socket file exists and that Neovim answers: `nvim --server SOCKET --remote-expr 1`.
3. If more than one block answers, use the block in the same window as `$REX_BLOCK`.
4. If no block answers, open a pane and wait until its socket answers:

   ```sh
   rex split -b "$REX_BLOCK" --split=right --ratio 65 --json -c ROOT -- nvim
   ```

## 5. Start the walkthrough

```sh
nvim --server SOCKET --remote-expr "v:lua.require'barney.core.walkthrough'.load('PLAN_PATH')"
rex focus EDITOR_BLOCK
```

`load` prints the number of steps. Then tell the user the keys in one short list, and end your turn:

- `<CR>`: understood, go to the next step
- `<BS>`: go to the previous step
- `<leader>en`: not understood
- `<leader>eq`: ask a question
- `<leader>ex`: stop

## 6. Handle the messages

Neovim submits these messages to your pane as user turns.

### `walkthrough: step "ID" not understood`

The note for that step did not work. Do not repeat it in other words. Find the probable cause: missing background, a step that is too large, or a term that the note did not define. Then insert one to three new steps that close that gap. Use supporting code, a smaller range, or a concrete example with values.

### `walkthrough: step "ID" question: TEXT`

Answer the question. If the answer refers to code, insert one or more steps that show that code. If the answer has no code, insert one step without a file. Read the code before you answer. Do not guess.

### Insert steps

Write a JSON file in the scratchpad directory and call `insert_steps`:

```json
{
  "after": "cache-key",
  "steps": [
    { "id": "cache-key-example", "title": "...", "file": "...", "first": 1, "last": 9, "anchor": "...", "note": "..." }
  ]
}
```

```sh
nvim --server SOCKET --remote-expr "v:lua.require'barney.core.walkthrough'.insert_steps('INSERTION_PATH')"
```

Neovim puts the new steps after the step named in `after` and shows the first new step. Each new `id` must be unique in the plan. Keep your reply in the chat to one sentence, because the user reads the answer in the editor.

### `walkthrough: complete` and `walkthrough: stopped at step "ID"`

The walkthrough is over. Reply in the chat with a summary of three sentences or fewer, and list the steps that the user did not understand at first. Do not load the plan again unless the user asks.
