---
name: tts
description: Convert text to speech and play it through the speakers, or write an audio file. Use when the user invokes /tts, or asks to read text aloud, narrate a file, or make an audio version of text.
---

Convert the text that the user gives to speech. If the user gives no text, use your last answer.

Play the speech:

```sh
tts say "The build is complete."
```

Write a WAV file, only when the user asks for a file:

```sh
tts save /absolute/path/speech.wav "The build is complete."
```

Tell the user the path of the file. Do not run `open` on it, because that starts Apple Music.

The first call starts a server that keeps the speech model in memory. The server uses 24 GB of memory while it runs. Stop it only when the user asks, because other agents use the same server:

```sh
tts stop
```

The log is `/tmp/text-to-speech.log`.

## Text

- Keep the words of the user.
- Remove Markdown syntax.
- For a code block, a table, or a diagram, write one sentence that says what it shows.
- Remove square brackets. The model reads text in brackets as a delivery cue, for example `[whispers]`.
