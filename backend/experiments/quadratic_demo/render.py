"""Render blueprint menjadi MP4 dengan suara per adegan."""
import argparse
import json
import os
import re
import subprocess
import sys
import wave
from pathlib import Path

import imageio_ffmpeg
from generate_voice import make_voice

ROOT = Path(__file__).resolve().parent
RATE = 24000
ORDER = ["substitute", "table", "plot", "curve", "quiz"]


def load_blueprint(path):
    bp = json.loads(path.read_text(encoding="utf-8"))
    c = bp["math"]["c"]
    if type(c) is not int or not -9 <= c <= 9:
        raise ValueError("c harus bilangan bulat −9 sampai 9.")
    points = [[x, x*x+c] for x in range(-2, 3)]
    if bp["math"]["points"] != points or bp["math"]["vertex"] != [0, c] or \
            bp["math"]["symmetry_x"] != 0 or bp["math"]["quiz"] != {"x": 3, "answer": [3, 9+c]}:
        raise ValueError("Data matematika blueprint tidak konsisten.")
    if [s["id"] for s in bp["scenes"]] != ORDER:
        raise ValueError("Urutan lima adegan tidak sesuai kontrak.")
    for scene in bp["scenes"]:
        if not scene["narration"].strip() or len(scene["narration"]) > 300 or \
                not scene["screen_text"].strip() or len(scene["screen_text"]) > 60:
            raise ValueError("Narasi atau teks layar tidak valid.")
    return bp


def silence(seconds):
    return b"\0\0" * round(seconds * RATE)


def read_pcm(path):
    with wave.open(str(path), "rb") as audio:
        if (audio.getnchannels(), audio.getsampwidth(), audio.getframerate()) != (1, 2, RATE):
            raise ValueError("Format audio tidak sesuai.")
        return audio.readframes(audio.getnframes())


def stamp(seconds):
    ms = round(seconds * 1000)
    h, ms = divmod(ms, 3600000)
    m, ms = divmod(ms, 60000)
    s, ms = divmod(ms, 1000)
    return f"{h:02}:{m:02}:{s:02},{ms:03}"


def captions_for(text, start, duration, entries):
    sentences = re.split(r"(?<=[.!?])\s+", text.strip())
    weight = sum(len(s) for s in sentences)
    cursor = start
    for sentence in sentences:
        end = cursor + duration * len(sentence) / weight
        entries.append((cursor, end, sentence))
        cursor = end


def number(n):
    words = ["nol", "satu", "dua", "tiga", "empat", "lima", "enam", "tujuh",
             "delapan", "sembilan", "sepuluh", "sebelas", "dua belas", "tiga belas",
             "empat belas", "lima belas", "enam belas", "tujuh belas", "delapan belas"]
    return ("negatif " if n < 0 else "") + words[abs(n)]


def build_audio(bp, out, mode, ffmpeg):
    chunks, timings, captions = [], [], []
    cursor = 0.0
    for scene in bp["scenes"]:
        start = cursor
        chunks.append(silence(.45))
        cursor += .45
        path = out / f"{scene['id']}.wav"
        make_voice(scene["narration"], path, mode, ffmpeg)
        data = read_pcm(path)
        dur = len(data) / (2 * RATE)
        captions_for(scene["narration"], cursor, dur, captions)
        chunks.append(data)
        cursor += dur
        timing = {"start": start}
        if scene["id"] == "quiz":
            chunks.append(silence(3))
            cursor += 3
            timing["reveal"] = cursor
            answer = f"Titiknya berada di {number(3)}, {number(9 + bp['math']['c'])}."
            answer_path = out / "quiz_answer.wav"
            make_voice(answer, answer_path, mode, ffmpeg)
            data = read_pcm(answer_path)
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
        f"{i}\n{stamp(a)} --> {stamp(b)}\n{text}" for i, (a, b, text) in enumerate(captions, 1)
    ) + "\n", encoding="utf-8")
    (out / "timeline.json").write_text(json.dumps({"blueprint": bp, "scenes": timings},
                                                  ensure_ascii=False, indent=2), encoding="utf-8")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--voice", choices=["piper", "gemini"], default="piper")
    parser.add_argument("--blueprint", type=Path, default=ROOT / "blueprint.json")
    parser.add_argument("--draft", action="store_true")
    args = parser.parse_args()
    bp = load_blueprint(args.blueprint)
    out = ROOT / "output" / args.voice
    out.mkdir(parents=True, exist_ok=True)
    ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
    build_audio(bp, out, args.voice, ffmpeg)
    env = os.environ.copy()
    env["SIGMATH_TIMELINE"] = str(out / "timeline.json")
    media = out / "media"
    resolution = "854,480" if args.draft else "1280,720"
    fps = "15" if args.draft else "30"
    subprocess.run([sys.executable, "-m", "manim", "render", "--renderer", "cairo",
                    "--media_dir", str(media), "--disable_caching", "-r", resolution,
                    "--fps", fps, "-o", "visual", str(ROOT / "animation.py"), "QuadraticLesson"],
                   check=True, env=env, cwd=ROOT)
    matches = [p for p in media.rglob("visual.mp4") if "partial_movie_files" not in str(p)]
    matches.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    if not matches:
        raise RuntimeError("Hasil visual Manim tidak ditemukan.")
    target = out / (f"preview-{args.voice}.mp4" if args.voice != "gemini" else "lesson-gemini.mp4")
    style = "FontName=Helvetica Neue,FontSize=20,PrimaryColour=&H00FFFFFF,OutlineColour=&H002E3217,BorderStyle=3,Outline=2,MarginV=18"
    subprocess.run([ffmpeg, "-hide_banner", "-loglevel", "error", "-y", "-i", str(matches[0]),
                    "-i", str(out / "narration.wav"), "-vf", f"subtitles=captions.srt:force_style='{style}'",
                    "-c:v", "libx264", "-pix_fmt", "yuv420p", "-preset", "fast", "-crf", "20",
                    "-c:a", "aac", "-b:a", "160k", "-shortest", "-movflags", "+faststart", str(target)],
                   check=True, cwd=out)
    print(f"Video selesai: {target}")


if __name__ == "__main__":
    main()
