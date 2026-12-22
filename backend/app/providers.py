"""Penyedia AI hanya menyiapkan teks; data matematika dihitung aplikasi."""
import base64
import json

import httpx
from pydantic import ValidationError

from .config import Settings
from .math_service import formula_for, math_for, OBJECTIVE, substitution_narration, table_narration
from .schemas import Scene, ProviderScenes, validate_scenes
from .rendering.narration import compile_narration, validate_scene_focus


class ProviderError(Exception):
    def __init__(self, message="Layanan Netra belum tersedia. Coba lagi.",
                 code="SERVICE_UNAVAILABLE", status=503):
        super().__init__(message)
        self.code = code
        self.status = status


class NetraProvider:
    def __init__(self, settings: Settings, record_usage=None):
        self.settings = settings
        self.record_usage = record_usage

    def _chat(self, messages: list, max_tokens: int, json_output: bool = False) -> str:
        if not self.settings.netra_key:
            raise ProviderError("Kunci Netra belum diatur pada backend.", "AI_NOT_CONFIGURED", 503)
        payload = {
            "model": self.settings.netra_model,
            "messages": messages,
            "max_tokens": max_tokens,
        }
        if json_output:
            payload["response_format"] = {"type": "json_object"}
        try:
            with httpx.Client(timeout=35) as client:
                response = client.post(
                    self.settings.netra_url.rstrip("/") + "/chat/completions",
                    headers={"Authorization": "Bearer " + self.settings.netra_key},
                    json=payload,
                )
                response.raise_for_status()
                result = response.json()
                usage = result.get("usage")
                if self.record_usage and isinstance(usage, dict):
                    counts = {k: usage[k] for k in ("prompt_tokens", "completion_tokens", "total_tokens")
                              if type(usage.get(k)) is int}
                    self.record_usage("netra", "tokens", counts)
                content = result["choices"][0]["message"]["content"]
                if not isinstance(content, str) or not content.strip():
                    raise ProviderError("Respons AI kosong.")
                return content.strip()
        except httpx.HTTPStatusError as exc:
            status = exc.response.status_code
            if status == 429:
                raise ProviderError("Batas penggunaan Netra tercapai. Periksa kredit atau coba lagi nanti.",
                                    "AI_RATE_LIMIT", 429) from exc
            if status in (401, 403):
                raise ProviderError("Akses Netra ditolak. Periksa konfigurasi akun Netra.",
                                    "AI_ACCESS_DENIED", 503) from exc
            raise ProviderError() from exc
        except httpx.TimeoutException as exc:
            raise ProviderError("Netra terlalu lama merespons. Coba lagi.",
                                "AI_TIMEOUT", 503) from exc
        except httpx.RequestError as exc:
            raise ProviderError("Backend belum dapat menghubungi Netra. Coba lagi.") from exc
        except (ValueError, KeyError, IndexError, TypeError) as exc:
            raise ProviderError("Respons Netra belum dapat dibaca. Coba lagi.",
                                "AI_RESPONSE_INVALID", 502) from exc

    def read_photo(self, data: bytes, mime: str) -> str:
        image = base64.b64encode(data).decode("ascii")
        result = self._chat([{
            "role": "user",
            "content": [
                {"type": "text", "text": "Baca satu rumus matematika cetak pada gambar. "
                 "Kembalikan hanya rumus dalam teks biasa, misalnya y = x^2 - 4. "
                 "Jika tidak terbaca, jawab TIDAK_TERBACA."},
                {"type": "image_url", "image_url": {"url": f"data:{mime};base64,{image}"}},
            ],
        }], 120)
        if result == "TIDAK_TERBACA" or len(result) > 100 or "=" not in result:
            raise ValueError("Rumus pada foto belum terbaca.")
        return result

    @staticmethod
    def _repair_scene(scene: Scene, c: int) -> Scene:
        # Hanya memperbaiki draf AI sebelum ditampilkan. Suntingan guru tidak ditimpa.
        defaults = {
            "substitute": (substitution_narration(c, 1), "Substitusi nilai x"),
            "table": (table_narration(c), "Tabel nilai fungsi"),
            "plot": ("Setiap pasangan (x, y) menunjukkan letak satu titik. "
                     "Baca nilai x pada sumbu mendatar dan nilai y pada sumbu tegak.",
                     "Menempatkan titik"),
            "curve": ("Kurva halus melalui titik-titik tersebut membentuk parabola. "
                      "Grafik simetris terhadap sumbu y, yaitu garis x = 0.",
                      "Sketsa parabola"),
            "quiz": ("Jika x = 3, tentukan nilai y dan koordinat titiknya. "
                     "Coba hitung terlebih dahulu.", "Jika x = 3, di mana titiknya?"),
        }
        narration, title = defaults[scene.id]
        return Scene(id=scene.id, narration=narration, screen_text=title)

    def draft(self, c: int) -> list:
        context = {"formula": formula_for(c), "objective": OBJECTIVE, "math": math_for(c)}
        prompt = (
            "Anda asisten guru matematika Indonesia. Buat JSON objek dengan key scenes, "
            "berisi tepat lima objek berurutan dengan id substitute, table, plot, curve, quiz. "
            "Setiap objek memiliki id, narration (bahasa Indonesia alami, maksimal 300 karakter), "
            "screen_text (judul pendek maksimal 60 karakter). Jelaskan sesuai data matematika "
            "yang diberikan. Gunakan bahasa guru yang tenang dan ringkas. Pada substitute "
            "awali dengan satu kalimat pengantar singkat sebelum contoh x = 1. "
            "Pada table sebutkan urutan nilai y untuk x dari -2 sampai 2 satu kali secara jelas, lalu arahkan menyusunnya ke tabel tanpa mengulang pasangan titik. "
            "Pada curve sebut sumbu y sebagai garis x = 0. "
            "Jangan mengubah angka. Pada quiz, tanyakan posisi titik saat x=3 "
            "tanpa membocorkan jawaban. Jawab hanya JSON. Data: " + json.dumps(context)
        )
        for attempt in range(2):
            content = self._chat([{"role": "user", "content": prompt}], 1800, True)
            try:
                scenes = validate_scenes(ProviderScenes.model_validate_json(content).scenes)
            except (ValidationError, ValueError):
                if attempt == 0:
                    prompt += " Respons sebelumnya tidak sesuai format. Ulangi dengan JSON valid."
                continue
            checked = []
            for scene in scenes:
                try:
                    validate_scene_focus(scene.id, scene.narration, 1)
                    compile_narration(scene.narration, c)
                except ValueError:
                    scene = self._repair_scene(scene, c)
                checked.append(scene)
            return checked
        raise ProviderError("Netra merespons, tetapi format blueprint belum sesuai. Coba lagi.",
                            "AI_RESPONSE_INVALID", 502)
