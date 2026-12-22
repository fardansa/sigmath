"""Suara dipilih secara eksplisit. Tidak ada pergantian penyedia otomatis."""
import base64
import io
import subprocess
import wave
from pathlib import Path

from .speech_text import speech_text


class Voice:
    def __init__(self, settings, ffmpeg, record_usage=None):
        self.settings = settings
        self.ffmpeg = ffmpeg
        self.piper = None
        self.record_usage = record_usage

    def synthesize(self, text: str, destination: Path):
        text = speech_text(text)
        destination.with_suffix(".speech.txt").write_text(text + "\n", encoding="utf-8")
        raw = destination.with_suffix(".raw.wav")
        mode = self.settings.tts_provider
        if mode == "gemini":
            self._gemini(text, raw)
            if self.record_usage:
                self.record_usage("gemini", "tts_input", {"characters": len(text)})
        elif mode == "piper":
            self._piper(text, raw)
        else:
            raise ValueError("TTS_PROVIDER harus gemini atau piper.")
        subprocess.run([self.ffmpeg, "-hide_banner", "-loglevel", "error", "-y",
                        "-i", str(raw), "-ar", "24000", "-ac", "1", "-c:a",
                        "pcm_s16le", str(destination)], check=True)
        raw.unlink(missing_ok=True)
        with wave.open(str(destination), "rb") as audio:
            if audio.getnframes() < audio.getframerate() / 4:
                raise ValueError("Audio terlalu pendek.")

    def _gemini(self, text, path):
        from google import genai
        if not self.settings.gemini_key:
            raise ValueError("GEMINI_API_KEY belum diatur.")
        client = genai.Client(api_key=self.settings.gemini_key,
                              http_options={"api_version": "v1beta"})
        try:
            response = client.interactions.create(
                model=self.settings.gemini_model,
                input=[{"type": "user_input", "content": [{
                    "type": "text", "text": text,
                    "annotations": [{"type": "speech_metadata",
                        "style": "Natural Indonesian teacher, warm and calm, clear pronunciation, moderate pace."}],
                }]}],
                response_format={"type": "audio"},
                generation_config={"speech_config": [{"voice": self.settings.gemini_voice}]},
            )
            if not response.output_audio or not response.output_audio.data:
                raise ValueError("Audio Gemini kosong.")
            data = base64.b64decode(response.output_audio.data)
            with wave.open(io.BytesIO(data), "rb") as audio:
                if not audio.getnframes():
                    raise ValueError("Audio Gemini kosong.")
            path.write_bytes(data)
        finally:
            client.close()

    def _piper(self, text, path):
        from piper_tts import PiperVoice
        if not self.settings.piper_model:
            raise ValueError("PIPER_MODEL_PATH belum diatur.")
        if self.piper is None:
            self.piper = PiperVoice.load(self.settings.piper_model)
        with wave.open(str(path), "wb") as audio:
            self.piper.synthesize_wav(text, audio)
