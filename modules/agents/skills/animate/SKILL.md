---
name: animate
description: Explain one point with a short silent Manim animation, made in less than one minute. Use when the user invokes /animate, or asks for a quick animation of a point in the conversation.
---

Make one short silent clip that shows one point, then open it. The reply text is the explanation, so the clip has no narration.

Use a clip only when the point is a sequence or a change over time. For a static structure, make a diagram.

## Scene

Write `scene.py` in a new directory in the scratchpad. It has one `Scene` class.

- Show one idea. Make the clip 5 to 10 seconds long.
- Use `Text` for all labels. Do not use `Tex` or `MathTex`, because LaTeX makes the render slow.
- Put only short labels on screen, not sentences.
- Set `run_time` on each `play` call. End with `self.wait(1.5)`.
- Keep all objects 0.5 units or more from the frame edges. The frame is 14.2 units wide and 8 units high.

## Render

Run these commands in the directory of `scene.py`. `<Scene>` is the class name.

```sh
nix develop ~/system.nix#show-me -c manim -r 1280,720 --fps 15 --media_dir media scene.py <Scene>
nix develop ~/system.nix#show-me -c ffmpeg -v error -y -sseof -0.2 -i media/videos/scene/720p15/<Scene>.mp4 -frames:v 1 last.png
```

Read `last.png`. If text overlaps or is cut off, correct the scene and render one more time.

## Show

```sh
open media/videos/scene/720p15/<Scene>.mp4
```

Then explain the point in one or two sentences.
