import os
from dataclasses import dataclass
from pathlib import Path

from dotenv import load_dotenv

ROOT = Path(__file__).resolve().parents[1]
load_dotenv(ROOT / ".env")


@dataclass(frozen=True)
class Settings:
    data_dir: Path = ROOT / "data"
    netra_key: str = os.getenv("NETRA_API_KEY", "")
    netra_url: str = os.getenv("NETRA_BASE_URL", "https://api.netraruntime.com/v1")
    netra_model: str = os.getenv("NETRA_MODEL", "deepseek/deepseek-v4.1-flash")
    tts_provider: str = os.getenv("TTS_PROVIDER", "gemini")
    gemini_key: str = os.getenv("GEMINI_API_KEY", "")
    gemini_model: str = os.getenv("GEMINI_TTS_MODEL", "gemini-3.8-flash-tts")
    gemini_voice: str = os.getenv("GEMINI_TTS_VOICE", "Kore")
    piper_model: str = os.getenv("PIPER_MODEL_PATH", "")
    ttl_seconds: int = 86400
