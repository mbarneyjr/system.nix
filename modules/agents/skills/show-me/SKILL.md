---
name: show-me
description: Teach the current topic or a named concept with narrated animation clips. Use when the user asks to show, explain, visualize, or teach a concept.
---

Make narrated animation clips for the current topic of conversation, or for a concept that the user names.

The bundled skill `manim-skill/` makes the clips.
`<SKILL_DIR>` is the directory of this file.

## Environment

All tools come from the `show-me` devShell of the system flake.
Run every `python`, `manim`, `ffmpeg`, and `ffprobe` command in it:

```sh
nix develop ~/system.nix#show-me -c sh -c '<command>'
```

- Do not install anything.
  Ignore every `uv`, `pip`, `brew`, or `npm` instruction in the bundled skills.
  The devShell already has Manim, LaTeX, and ffmpeg.
- Write all output in `~/.show-me/<slug>/`.
  `<slug>` is a short kebab-case topic name.
  Add `-2`, `-3` if the folder exists.
- Do not write output in the bundled skill directories.
  They are read-only.
- Read the source material in place.
  Do not change the user's files.

## Procedure

1. **Research.** Read the source material for the concept. Do not invent behavior.
2. **Outline.** Write `~/.show-me/<slug>/outline.md` with these parts, in this order:
   1. **Questions.** Two or three questions that the viewer can answer after the video.
      Remove all content that does not help to answer one of them.
   2. **Example.** One concrete example for the whole video.
      Give each object one name and one position on screen, and keep them in all sections.
   3. **Fixed terms.** One term for each thing in the narration and the clips.
   4. **Sections.** Each section has an id, a title, one key idea, and the facts with their sources.
      Use this order:
      - the problem, in terms that a beginner can understand
      - the obvious solution
      - where the obvious solution fails
      - the idea
      - how the idea works, in one or more sections
      - the limits of the idea
      - a recap that answers the questions
   5. **Beats**, for each section.
      A beat is one change on screen and the one narration line that the viewer hears during it.
      Write the change first.
      If a line has no change on screen, remove the line.

   Rules for the beats:
   - Put only labels and code on screen, not sentences. A viewer cannot read and listen at the same time.
   - Write the narration as a patient teacher. Use short sentences, with one idea in each line.
   - Tell the viewer where to look: "Notice that...", "Look at what happens when...".
   - Before a key result, ask the viewer a question about what is on screen.
   - Give the key result its own short line, so that the animation can wait for it.

3. **Clips.** Read `<SKILL_DIR>/manim-skill/SKILL.md` and the files that it names, and follow its workflow.
   Set `MANIM_SKILL_HOME=~/.show-me/<slug>/manim-work`.
   In Phase 2, do not run `tts-generate.py`.
   Make its two output files with the `tts` skill.
   If the `tts` skill is not installed, make silent clips and tell the user.
   1. For each narration line, generate `speech/<index>.wav` with steps 1 and 2 of the `tts` skill.
      `<index>` has three digits and starts at `000`.
   2. Write `timestamps.json` from the `ffprobe` duration of each file.
      Each line starts at the end of the previous line:

      ```json
      {
        "total_duration_s": 3.529,
        "subtitles": [
          {
            "index": 0,
            "text": "<line>",
            "start_s": 0.0,
            "end_s": 3.529,
            "duration_s": 3.529
          }
        ]
      }
      ```

   3. Join the WAV files in order into `voiceover.mp3` with `ffmpeg`.

   Write file names, acronyms, and commands in narration lines as they appear on screen, for example `package.json` and `AWS`.
   Do not use square brackets, because the model reads text in brackets as a delivery cue.

   Then make these files in `~/.show-me/<slug>/clips/`:
   - `<id>.mp4` for each section.
     Use the outline narration word for word.
     Each clip has only the audio for its section: cut `voiceover.mp3` from the start of the first line to the end of the last line of the section, with the times in `timestamps.json`.
     Use H.264, AAC, `-movflags +faststart`, 1920x1080, 30 fps.
   - `full.mp4`, all sections in order.

4. **Check the clips.** Read one frame at the end of each narration line.
   Fix overlapping or cut-off text, then render again.
   Use `ffprobe` to make sure that each clip has a video stream and an audio stream.

Do not start the manim-skill video viewer unless the user asks for it.
Run `open ~/.show-me/<slug>/clips/full.mp4`, and tell the user its path.
