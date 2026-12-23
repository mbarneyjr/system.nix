---
name: show-me
description: Help the user understand the current topic or a named concept visually, at the smallest level that works - inline diagrams and code-shape sketches, an HTML explainer page, or a full explainer with narrated animation clips embedded in an HTML page. Use when the user asks to show, explain, visualize, or teach a concept.
---

Help the user understand the current topic of conversation or a concept that the user names. Skip the preamble and keep prose brief.

## Levels

Pick the lowest level that makes the key point clear:

1. **Inline.** The point fits in one or two text visuals in the reply. Use the views in "Inline views".
2. **Page.** The topic needs several figures, a comparison, or a layout that text cannot show. Make one HTML page. Read "Page".
3. **Full explainer.** The user asks to learn a concept from the beginning, or asks for animation, video, or narration. Make narrated clips and one HTML page that embeds them. Read "Full explainer".

Explain each level for a reader with little background knowledge of the topic, unless the conversation shows more knowledge. Start from the problem that the concept solves.

## Inline views

- Show logic or an algorithm as pseudocode:

```text
on(save)
  if content is unchanged
    return cached result
  write new content
  return fresh result
```

- Show runtime control flow as a call tree:

```text
submitForm
  createSession
    persistPrompt
    launchAgent
  navigateToSession
```

- Show UI structure as a component tree, including state and module boundaries that matter:

```tsx
<SessionPage> (apps/example/src/routes/session.tsx)
  useSessionEvents()
  <SessionToolbar>
    <RunSkillButton> (packages/ui)
```

- Show file responsibility or a broad refactor as a shallow file tree:

```text
src/
├── commands/       # parses user actions
├── sessions/       # owns session state
└── transport/      # sends API requests
```

- Show component interaction, control flow, or data flow with Mermaid:

```mermaid
sequenceDiagram
    participant User
    participant UI
    participant Daemon
    User->>UI: choose command
    UI->>Daemon: send expanded prompt
    Daemon-->>UI: stream result
```

- Use `diff` when the point is what changes and the surrounding shape already exists. Match the diff shape to the topic.

For a component change:

```diff
 <SessionPage>
   useSessionEvents()
   <SessionToolbar>
+    <RunSkillButton />
   <SessionTimeline>
+    <SkillResultCard />
```

For a file-layout change:

```diff
 src/
 ├── commands/
+│   └── show-me.ts       # expands the slash command
 ├── sessions/
-└── transport.ts
+└── transport/
+    ├── client.ts
+    └── stream.ts
```

For a call-tree or call-stack change:

```diff
 submitForm
   createSession
     persistPrompt
+    expandSkillMention
     launchAgent
-  navigateToSession
+  navigateToSession
+    subscribeToEvents
```

For a state or control-flow change:

```diff
 on(save)
-  write content
+  if content is unchanged
+    return cached result
+  write new content
+  invalidate cache
```

- Show the whole block when most of it is new, when omitted context would hide ownership or order, or when the user needs a copyable target shape:

```ts
function expandSkill(command: string): string {
  const skillName = command.slice(1);
  return `use the ${skillName} skill`;
}
```

Place each visual next to the short text it supports. Keep only the calls, files, props, states, and boundaries needed to answer the user's current question or the options to resolve the current discussion point.

You may use one of these, you may use several, it is unlikely you will use all of them. Use your judgement and don't overwhelm the user.

## Environment

All tools come from the `show-me` devShell of the system flake. Run every `node`, `python`, `manim`, `ffmpeg`, and `ffprobe` command in it:

```sh
nix develop ~/system.nix#show-me -c sh -c '<command>'
```

- Do not install anything. Ignore every `uv`, `pip`, `brew`, or `npm` instruction in the bundled skills. The devShell already has Manim, LaTeX, ffmpeg, and Node.js. The `pocket-tts` command is in the user profile.
- Write all output in `~/.show-me/<slug>/`. `<slug>` is a short kebab-case topic name. Add `-2`, `-3` if the folder exists.
- Do not write output in the bundled skill directories. They are read-only.
- Read the source material in place. Do not change the user's files.

## Page

The bundled skill `visual-explainer/` makes the page. `<SKILL_DIR>` is the directory of this file.

1. Read `<SKILL_DIR>/visual-explainer/SKILL.md`, then the command and reference files that it names for the topic. For a concept, use the "Paper" register and `commands/generate-web-diagram.md`.
2. Write `~/.show-me/<slug>/<slug>.src.html` as that skill says.
3. Render it: `node <SKILL_DIR>/visual-explainer/kit/render.mjs <slug>.src.html --no-check`.
4. Open the page: `open ~/.show-me/<slug>/<slug>.html`.

Skip the visual-explainer video, PPTX, and MCP exports.

## Full explainer

The bundled skill `manim-skill/` makes the clips, and `visual-explainer/` makes the page. Both use one outline, so the clips and the page have the same order and the same words.

1. **Research.** Read the source material for the concept. Do not invent behavior.
2. **Outline.** Write `~/.show-me/<slug>/outline.md`:
   - A list of fixed terms. Use one term for each thing in the narration, the clips, and the page.
   - Sections in teaching order. Start with the problem that a beginner can understand.
   - For each section: an id, a title, one key idea, the facts with their sources, the narration lines, and a visual note.
   - Write the narration as a patient teacher who works through the idea with the listener:
     - Open each section with a question or a problem that the listener can think about.
     - Write short sentences, with one idea in each narration line.
     - Tell the listener where to look: "Notice that...", "Look at what happens when...".
     - Show a concrete example before the general rule.
     - Give the key result its own short narration line, so that the animation can wait for it.
3. **Clips.** Read `<SKILL_DIR>/manim-skill/SKILL.md` and the files that it names, and follow its workflow. Set `MANIM_SKILL_HOME=~/.show-me/<slug>/manim-work`. For speech, use Pocket TTS, not Kokoro:
   - In Phase 2, do these steps in place of `tts-generate.py`:
     1. For each narration line, run `pocket-tts generate --quiet --text "<line>" --output-path speech/<index>.wav`. `<index>` has three digits and starts at `000`.
     2. Read the duration of each WAV file with `ffprobe`. Write `timestamps.json`. Each line starts at the end of the previous line:

        ```json
        {
          "total_duration_s": 3.529,
          "subtitles": [
            { "index": 0, "text": "<line>", "start_s": 0.0, "end_s": 3.529, "duration_s": 3.529 }
          ]
        }
        ```

     3. Write `speech/list.txt` with one `file '<index>.wav'` entry for each line. Join the files: `ffmpeg -y -f concat -i speech/list.txt -codec:a libmp3lame -q:a 2 voiceover.mp3`.
   - To correct one line, generate its WAV file again, then do steps 2 and 3 again.
   - Write file names, acronyms, and commands as they appear on screen, for example `package.json` and `AWS`. The model pronounces them correctly.
   - Do not use `--voice`. Use the default voice for all lines.

   Then make these files in `~/.show-me/<slug>/clips/`:
   - `<id>.mp4` for each section. Use the outline narration word for word. Each clip has only the audio for its section: cut `voiceover.mp3` from the start of the first line to the end of the last line of the section, with the times in `timestamps.json`. Use H.264, AAC, `-movflags +faststart`, 1920x1080, 30 fps.
   - `<id>.jpg`, a poster frame for each clip.
   - `full.mp4`, all sections in order.
4. **Check the clips.** Read one frame at the end of each narration line. Fix overlapping or cut-off text, then render again. Use `ffprobe` to make sure that each clip has a video stream and an audio stream.
5. **Page.** Follow "Page". At the top, put a link to `clips/full.mp4` and a table of contents. For each section, in this order:
   - a heading, on an element with `id="<id>"`
   - `<video controls preload="metadata" playsinline src="clips/<id>.mp4" poster="clips/<id>.jpg"></video>`
   - the narration lines as the lead paragraph
   - the diagrams, tables, and real excerpts that go deeper than the clip
6. **Check the page.** Make sure that each `src`, `poster`, and `href` points to a file that exists. Then open the page.

Do not start the manim-skill video viewer unless the user asks for it. Tell the user the path of the page and of `clips/full.mp4`.
