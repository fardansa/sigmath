"""Audio per adegan. Gemini hanya dipanggil bila mode gemini dipilih."""
import os
import base64
import io
import subprocess
import wave
from pathlib import Path

from dotenv import load_dotenv

ROOT = Path(__file__).resolve().parent
load_dotenv(ROOT / ".env")


def gemini_audio(text: str, destination: Path) -> None:
    from google import genai

    key = os.getenv("GEMINI_API_KEY", "").strip()
    if not key:
        raise ValueError("Isi GEMINI_API_KEY di file .env terlebih dahulu.")
    model = os.getenv("GEMINI_TTS_MODEL", "gemini-3.8-flash-tts")
    voice = os.getenv("GEMINI_TTS_VOICE", "Kore")
    client = genai.Client(api_key=key, http_options={"api_version": "v1beta"})
    try:
        response = client.interactions.create(
            model=model,
            input=[{"type": "user_input", "content": [{
                "type": "text", "text": text,
                "annotations": [{"type": "speech_metadata",
                    "style": "Natural Indonesian teacher, warm and calm, clear pronunciation, moderate pace."}],
            }]}],
            response_format={"type": "audio"},
            generation_config={"speech_config": [{"voice": voice}]},
        )
        if not response.output_audio or not response.output_audio.data:
            raise RuntimeError("Gemini tidak mengembalikan audio.")
        data = base64.b64decode(response.output_audio.data)
        # Gemini 3.8 menghasilkan WAV lengkap pada permintaan unary.
        with wave.open(io.BytesIO(data), "rb") as audio:
            if audio.getnframes() == 0:
                raise RuntimeError("Audio Gemini kosong.")
        destination.write_bytes(data)
    finally:
        client.close()


_piper_voice = None


def make_voice(text: str, destination: Path, mode: str, ffmpeg: str) -> None:
    raw = destination.with_suffix(".raw.wav")
    if mode == "gemini":
        gemini_audio(text, raw)
    elif mode == "piper":
        global _piper_voice
        from piper_tts import PiperVoice
        if _piper_voice is None:
            _piper_voice = PiperVoice.load(ROOT / "voices" / "id_ID-news_tts-medium.onnx")
        with wave.open(str(raw), "wb") as audio:
            _piper_voice.synthesize_wav(text, audio)
    else:
        raise ValueError("Mode suara tidak dikenal.")
    subprocess.run([ffmpeg, "-hide_banner", "-loglevel", "error", "-y", "-i", str(raw),
                    "-ar", "24000", "-ac", "1", "-c:a", "pcm_s16le", str(destination)], check=True)
    raw.unlink(missing_ok=True)
    with wave.open(str(destination), "rb") as check:
        if check.getnframes() < check.getframerate() * 0.25:
            raise RuntimeError("Audio kosong atau terlalu pendek. Periksa layanan suara.")


def wav_duration(path: Path) -> float:
    with wave.open(str(path), "rb") as audio:
        return audio.getnframes() / audio.getframerate()
