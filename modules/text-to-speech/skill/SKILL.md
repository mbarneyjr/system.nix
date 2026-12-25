---
name: tts
description: Convert text to speech and play it through the speakers, or write an audio file. Use when the user invokes /tts, or asks to read text aloud, narrate a file, or make an audio version of text.
---

Convert the text that the user gives to speech. If the user gives no text, use your last answer.

A local server keeps the speech model in memory. `<SKILL_DIR>` is the directory of this file.

1. Start the server. This has no effect if the server runs.

   ```sh
   launchctl start org.nix-community.home.text-to-speech
   ```

2. Generate a WAV file. Put the text in `input` as a JSON string.

   ```sh
   curl --silent --show-error --fail --retry 30 --retry-delay 1 --retry-connrefused \
     --output /tmp/speech.wav --json @- http://localhost:17630/v1/audio/speech <<'JSON'
   {
     "model": "mlx-community/fish-audio-drama-3-4bit",
     "input": "The build is complete.",
     "ref_audio": "<SKILL_DIR>/voice-reference.flac",
     "ref_text": "So here's the puzzle. Every machine starts from the same recipe. Why do they still end up different? Let's find out.",
     "response_format": "wav"
   }
   JSON
   ```

3. Play the file.

   ```sh
   afplay /tmp/speech.wav
   ```

If the user asks for a file, write it where the user wants it and do not play it. Tell the user the path of the file. Do not run `open` on it, because that starts Apple Music.

The server uses 24 GB of memory while it runs. Stop it only when the user asks, because other agents use the same server:

```sh
launchctl stop org.nix-community.home.text-to-speech
```

The log is `/tmp/text-to-speech.log`.

## Text

- Keep the words of the user.
- Remove Markdown syntax.
- For a code block, a table, or a diagram, write one sentence that says what it shows.
- Remove square brackets. The model reads text in brackets as a delivery cue, for example `[whispers]`.
