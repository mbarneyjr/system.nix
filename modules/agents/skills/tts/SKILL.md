---
name: tts
description: Convert text to speech and play it through the speakers, or write an audio file. Use when the user invokes /tts, or asks to read text aloud, narrate a file, or make an audio version of text.
---

Convert the text that the user gives to speech. If the user gives no text, use your last answer.

Generate a WAV file, then play it:

```sh
pocket-tts generate --quiet --text "The build is complete." --output-path /tmp/speech.wav
play --no-show-progress /tmp/speech.wav
```

If the user asks for a file, write it where the user wants it and do not play it. Tell the user the path of the file. Do not run `open` on it, because on macOS that starts Apple Music.

The default voice is `alba`. Add `--voice <name>` only when the user asks for a different voice.

## Text

- Keep the words of the user.
- Remove Markdown syntax.
- For a code block, a table, or a diagram, write one sentence that says what it shows.
