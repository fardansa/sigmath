"""Kompilasi narasi dari revisi blueprint ke teks yang dibaca TTS."""
import re

from .speech_text import speech_text, UnsupportedSpeechNotation, integer_words

_COORDINATE = re.compile(r"\(\s*([+−–﹣－-]?\s*\d+)\s*,\s*([+−–﹣－-]?\s*\d+)\s*\)")
_TRANSLATE = str.maketrans({"−": "-", "–": "-", "﹣": "-", "－": "-", "＋": "+"})


def compile_narration(text: str, c: int) -> str:
    """Periksa pasangan koordinat eksplisit dan hasilkan teks tutur dari teks terkini."""
    for match in _COORDINATE.finditer(text):
        x, y = (int(re.sub(r"\s+", "", part.translate(_TRANSLATE)))
                for part in match.groups())
        if y != x*x + c:
            raise UnsupportedSpeechNotation(
                f"Koordinat ({x}, {y}) tidak berada pada grafik yang dipilih. Periksa narasi."
            )
    return speech_text(text)


def quiz_answer_text(c: int) -> str:
    return speech_text(f"Jawabannya, titik (3, {9 + c}).")


def validate_scene_focus(scene_id: str, text: str, example_x: int = 1) -> None:
    # Periksa penetapan x eksplisit pada dua adegan dengan nilai tetap.
    expected = {"substitute": example_x, "quiz": 3}.get(scene_id)
    if re.search(r"\bsumbu\s+x\s*(?:=|sama\s+dengan)\s*(?:0|nol)\b", text, re.I):
        raise UnsupportedSpeechNotation("Gunakan sumbu y atau garis x = 0 sebagai sumbu simetri.")
    if expected is None:
        return
    words = {integer_words(n): n for n in range(-9, 10)}
    pattern = r"\bx\s*(?:=|sama\s+dengan|bernilai)\s*([−–－-]?\s*\d+|negatif\s+\w+|\w+)"
    for match in re.finditer(pattern, text, flags=re.IGNORECASE):
        value = match[1].strip().lower().replace("−", "-").replace("–", "-").replace("－", "-")
        try:
            number = int(re.sub(r"\s+", "", value))
        except ValueError:
            number = words.get(value)
        if number is not None and number != expected:
            raise UnsupportedSpeechNotation(
                f"Adegan ini menggunakan x = {expected}. Sesuaikan narasi dengan contoh yang dipilih."
            )


def quiz_solution_text(c: int) -> str:
    if c == 0:
        return "Tiga kuadrat sama dengan sembilan. Jadi, nilai y adalah sembilan."
    operation = (f"dikurangi {integer_words(-c)}" if c < 0 else
                 f"ditambah {integer_words(c)}")
    return (f"Tiga kuadrat sama dengan sembilan. Setelah {operation}, "
            f"nilai y adalah {integer_words(9+c)}.")
