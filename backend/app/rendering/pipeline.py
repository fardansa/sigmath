"""Mengubah salinan blueprint yang disetujui menjadi video 16:9."""
import json
import os
import re
import subprocess
import sys
import textwrap
import wave
from pathlib import Path

import imageio_ffmpeg

from ..math_service import math_for
from ..schemas import Scene, validate_scenes
from .voice import Voice
from .narration import compile_narration, quiz_answer_text, quiz_solution_text, validate_scene_focus

RATE = 24000
ANIMATION = Path(__file__).resolve().with_name("animation.py")


def silence(seconds):
    return b"\0\0" * round(seconds * RATE)


def read_pcm(path):
    with wave.open(str(path), "rb") as audio:
        if (audio.getnchannels(), audio.getsampwidth(), audio.getframerate()) != (1, 2, RATE):
            raise ValueError("Format audio tidak sesuai.")
        return audio.readframes(audio.getnframes())


def timestamp(seconds):
    ms = round(seconds * 1000)
    h, ms = divmod(ms, 3600000)
    m, ms = divmod(ms, 60000)
    s, ms = divmod(ms, 1000)
    return f"{h:02}:{m:02}:{s:02},{ms:03}"


def captions_for(text, start, duration, entries):
    # Pertahankan koordinat dan rumus sebagai satu kelompok saat membungkus baris.
    def protect(match):
        return match[0].replace(" ", "\u00a0")

    protected = re.sub(r"\([^()]*\)|\b[xy]\s*=\s*x(?:\^2|²)(?:\s*[+-]\s*\d+)?",
                       protect, text.strip())
    sentences = re.split(r"(?<=[.!?])\s+", protected)
    blocks = []
    for sentence in sentences:
        lines = textwrap.wrap(sentence, width=38, break_long_words=False, break_on_hyphens=False)
        for i in range(0, len(lines), 2):
            pair = lines[i:i+2]
            if len(pair) == 2:
                joined = " ".join(pair)
                spaces = [j for j, char in enumerate(joined) if char == " "
                          and j <= 38 and len(joined) - j - 1 <= 38]
                if spaces:
                    cut = min(spaces, key=lambda j: abs(j - len(joined) / 2))
                    pair = [joined[:cut], joined[cut+1:]]
            blocks.append("\n".join(pair).replace("\u00a0", " "))
    if not blocks:
        return
    weights = [len(block) for block in blocks]
    total = sum(weights)
    cursor = start
    for block, weight in zip(blocks, weights):
        end = cursor + duration * weight / total
        entries.append((cursor, end, block))
        cursor = end


def build_audio(bp, out, voice):
    chunks, timings, captions = [], [], []
    cursor = 0.0
    for scene in bp["scenes"]:
        start = cursor
        chunks.append(silence(.45))
        cursor += .45
        path = out / f"{scene['id']}.wav"
        spoken = compile_narration(scene["narration"], bp["math"]["c"])
        voice.synthesize(spoken, path)
        data = read_pcm(path)
        dur = len(data) / (2 * RATE)
        captions_for(scene["narration"], cursor, dur, captions)
        chunks.append(data)
        cursor += dur
        timing = {"start": start}
        if scene["id"] == "quiz":
            chunks.append(silence(3))
            cursor += 3
            timing["solution"] = cursor
            solution = quiz_solution_text(bp["math"]["c"])
            path = out / "quiz_solution.wav"
            voice.synthesize(solution, path)
            data = read_pcm(path)
            dur = len(data) / (2 * RATE)
            captions_for(solution, cursor, dur, captions)
            chunks.append(data)
            cursor += dur
            chunks.append(silence(.2))
            cursor += .2
            timing["reveal"] = cursor
            answer = quiz_answer_text(bp["math"]["c"])
            path = out / "quiz_answer.wav"
            voice.synthesize(answer, path)
            data = read_pcm(path)
            dur = len(data) / (2 * RATE)
            captions_for(answer, cursor, dur, captions)
            chunks.append(data)
            cursor += dur
        chunks.append(silence(.55))
        cursor += .55
        timing["end"] = cursor
        timings.append(timing)
    with wave.open(str(out / "narration.wav"), "wb") as audio:
        audio.setnchannels(1)
        audio.setsampwidth(2)
        audio.setframerate(RATE)
        audio.writeframes(b"".join(chunks))
    (out / "captions.srt").write_text("\n\n".join(
        f"{i}\n{timestamp(a)} --> {timestamp(b)}\n{text}"
        for i, (a, b, text) in enumerate(captions, 1)
    ) + "\n", encoding="utf-8")
    (out / "timeline.json").write_text(json.dumps({"blueprint": bp, "scenes": timings},
                                                 ensure_ascii=False), encoding="utf-8")


def render_video(bp, out, stage, settings, draft=False, record_usage=None):
    out = out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    c = bp["math"]["c"]
    example_x = bp["math"].get("example_x", 1)
    expected = math_for(c, example_x)
    actual = dict(bp["math"])
    actual.setdefault("example_x", 1)
    if type(c) is not int or not -9 <= c <= 9 or actual != expected:
        raise ValueError("Data matematika tidak konsisten.")
    scenes = validate_scenes([Scene.model_validate(s) for s in bp["scenes"]])
    for scene in scenes:
        validate_scene_focus(scene.id, scene.narration, example_x)
        compile_narration(scene.narration, c)
    ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
    stage("audio")
    build_audio(bp, out, Voice(settings, ffmpeg, record_usage))
    stage("visual")
    env = os.environ.copy()
    env["SIGMATH_TIMELINE"] = str(out / "timeline.json")
    media = out / "media"
    subprocess.run([sys.executable, "-m", "manim", "render", "--renderer", "cairo",
                    "--media_dir", str(media), "--disable_caching",
                    "-r", "854,480" if draft else "1280,720",
                    "--fps", "15" if draft else "30", "-o", "visual",
                    str(ANIMATION), "QuadraticLesson"], check=True, env=env, cwd=out)
    matches = [p for p in media.rglob("visual.mp4") if "partial_movie_files" not in str(p)]
    if not matches:
        raise RuntimeError("Hasil visual Manim tidak ditemukan.")
    stage("assemble")
    style = ("FontName=Helvetica Neue,FontSize=16,PrimaryColour=&H00FFFFFF,"
             "OutlineColour=&H002E3217,BorderStyle=3,Outline=2,MarginV=12")
    subprocess.run([ffmpeg, "-hide_banner", "-loglevel", "error", "-y",
                    "-i", str(matches[0]), "-i", str(out / "narration.wav"),
                    "-vf", f"subtitles=captions.srt:force_style='{style}'",
                    "-c:v", "libx264", "-pix_fmt", "yuv420p", "-preset", "fast",
                    "-crf", "20", "-c:a", "aac", "-b:a", "160k", "-shortest",
                    "-movflags", "+faststart", str(out / "lesson.mp4")], check=True, cwd=out)
