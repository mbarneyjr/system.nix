import argparse
import hashlib
import json
import re
import subprocess
import sys
import time
from pathlib import Path

MODEL_ID = "mlx-community/fish-audio-drama-3-4bit"
REFERENCE_AUDIO = Path(__file__).with_name("voice-reference.flac")
REFERENCE_TEXT = Path(__file__).with_name("voice-reference.txt").read_text().strip()
REFERENCE_DIGEST = hashlib.sha256(REFERENCE_AUDIO.read_bytes()).hexdigest()
CACHE_DIR = Path(".tts-cache")


def cache_path(text: str) -> Path:
    key = json.dumps(
        {"model_id": MODEL_ID, "reference": REFERENCE_DIGEST, "text": text},
        sort_keys=True,
    )
    return CACHE_DIR / f"{hashlib.sha256(key.encode()).hexdigest()}.mp3"


def parse_subtitles(narration_path: str) -> list[str]:
    text = Path(narration_path).read_text()
    stripped = re.sub(r"```[^\n]*\n", "", text).replace("```", "")
    match = re.search(r"^subtitles:\s*\n(.*?)(?=\n[^\s\-\n]|\Z)", stripped, re.MULTILINE | re.DOTALL)
    if not match:
        sys.exit(f"Error: No 'subtitles:' block found in {narration_path}")
    items = [
        re.sub(r"^[ \t]*-\s*", "", line).strip()
        for line in match.group(1).splitlines()
        if re.match(r"^[ \t]*-", line)
    ]
    if not items:
        sys.exit("Error: Empty subtitles list in narration.txt")
    return items


def synthesize(items: list[tuple[int, str, Path]]) -> None:
    if not items:
        return
    import numpy as np
    from mlx_audio.tts.utils import load_model

    model = load_model(MODEL_ID)
    for index, text, out_path in items:
        chunks = []
        sample_rate = 0
        for result in model.generate(text, ref_audio=str(REFERENCE_AUDIO), ref_text=REFERENCE_TEXT):
            chunks.append(np.asarray(result.audio, dtype=np.float32))
            sample_rate = result.sample_rate
        if not chunks:
            sys.exit(f"Error: no audio for line {index}")
        out_path.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(
            ["ffmpeg", "-y", "-f", "f32le", "-ar", str(sample_rate), "-ac", "1", "-i", "-",
             "-codec:a", "libmp3lame", "-q:a", "2", str(out_path)],
            input=np.concatenate(chunks).tobytes(), check=True, capture_output=True,
        )
        print(f"  [{index}] done")


def ffprobe_duration(path: str) -> float:
    result = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration",
         "-of", "default=noprint_wrappers=1:nokey=1", path],
        capture_output=True, text=True, check=True,
    )
    return float(result.stdout.strip())


def concat_mp3s(parts: list[str], out_path: str) -> None:
    inputs = [arg for part in parts for arg in ("-i", part)]
    filters = [
        f"[{i}:a]apad,atrim=duration={ffprobe_duration(part):.9f},asetpts=PTS-STARTPTS[a{i}]"
        for i, part in enumerate(parts)
    ]
    filters.append("".join(f"[a{i}]" for i in range(len(parts))) + f"concat=n={len(parts)}:v=0:a=1[audio]")
    subprocess.run(
        ["ffmpeg", "-y", *inputs, "-filter_complex", ";".join(filters),
         "-map", "[audio]", "-codec:a", "libmp3lame", "-q:a", "2", out_path],
        check=True, capture_output=True,
    )


def bust_cache(subtitles: list[str], target_arg: str) -> None:
    try:
        target = subtitles[int(target_arg)]
    except (ValueError, IndexError):
        matches = [s for s in subtitles if target_arg.lower() in s.lower()]
        if not matches:
            sys.exit(f"Error: no subtitle matching {target_arg!r}")
        target = matches[0]
    path = cache_path(target)
    if path.exists():
        path.unlink()
        print(f"Busted cache for: {target!r}")
    else:
        print(f"No cache entry for: {target!r}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate Fish Audio Drama 3 voiceover from narration.txt")
    parser.add_argument("--narration", default="narration.txt")
    parser.add_argument("--out-audio", default="voiceover.mp3")
    parser.add_argument("--out-timestamps", default="timestamps.json")
    parser.add_argument("--bust", metavar="INDEX_OR_TEXT")
    args = parser.parse_args()

    subtitles = parse_subtitles(args.narration)
    if args.bust is not None:
        bust_cache(subtitles, args.bust)
        return

    print(f"Found {len(subtitles)} subtitle(s). Generating speech with {MODEL_ID}...")
    missing = [(i, text, cache_path(text)) for i, text in enumerate(subtitles) if not cache_path(text).exists()]
    started = time.perf_counter()
    synthesize(missing)
    print(f"  {len(subtitles) - len(missing)} cached, {len(missing)} generated in {time.perf_counter() - started:.1f}s")

    parts = [str(cache_path(text)) for text in subtitles]
    durations = [ffprobe_duration(part) for part in parts]
    concat_mp3s(parts, args.out_audio)

    start = 0.0
    entries = []
    for i, (text, duration) in enumerate(zip(subtitles, durations)):
        entries.append({"index": i, "text": text, "start_s": round(start, 3),
                        "end_s": round(start + duration, 3), "duration_s": round(duration, 3)})
        start += duration
    Path(args.out_timestamps).write_text(
        json.dumps({"total_duration_s": round(start, 3), "subtitles": entries}, indent=2))
    print(f"Done. {args.out_audio} + {args.out_timestamps} written. Total: {start:.1f}s audio.")


if __name__ == "__main__":
    main()
