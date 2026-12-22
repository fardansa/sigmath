import pytest

from app.rendering.speech_text import speech_text


@pytest.mark.parametrize("raw,expected", [
    ("Plot titik (-2, 5).", "Plot titik dengan koordinat negatif dua koma lima."),
    ("(-2, 5)", "titik dengan koordinat negatif dua koma lima"),
    ("(0,-9)", "titik dengan koordinat nol koma negatif sembilan"),
    ("y = x^2 - 4", "y sama dengan x kuadrat dikurangi empat"),
    ("y = x² + 3", "y sama dengan x kuadrat ditambah tiga"),
    ("x = -2", "x sama dengan negatif dua"),
    ("Nilainya -2.", "Nilainya negatif dua."),
    ("Nilainya 2,5.", "Nilainya dua koma lima."),
    ("x = -2, -1, 0, 1, dan 2", "x sama dengan negatif dua, negatif satu, nol, satu, dan dua"),
])
def test_speech_text(raw, expected):
    assert speech_text(raw) == expected


@pytest.mark.parametrize("raw,expected", [
    ("y = x ^ 2", "y sama dengan x kuadrat"),
    ("y = x**2 - 4", "y sama dengan x kuadrat dikurangi empat"),
    ("y = xˆ2", "y sama dengan x kuadrat"),
    ("y = x^{2} + 3", "y sama dengan x kuadrat ditambah tiga"),
    ("(0, - 4)", "titik dengan koordinat nol koma negatif empat"),
    ("(− 2, − 5)", "titik dengan koordinat negatif dua koma negatif lima"),
    ("(0, －4)", "titik dengan koordinat nol koma negatif empat"),
    ("x = - 4", "x sama dengan negatif empat"),
    ("(x, y)", "pasangan koordinat x dan y"),
    ("Nilainya -2,5.", "Nilainya negatif dua koma lima."),
    ("Nilainya -2.5.", "Nilainya negatif dua koma lima."),
    ("y = x ^ 2 − 4", "y sama dengan x kuadrat dikurangi empat"),
])
def test_notation_variants(raw, expected):
    assert speech_text(raw) == expected


def test_unknown_notation_is_rejected():
    from app.rendering.speech_text import UnsupportedSpeechNotation
    with pytest.raises(UnsupportedSpeechNotation):
        speech_text("y = x^7")


def test_voice_receives_normalized_text(tmp_path, monkeypatch):
    import shutil
    import wave
    from types import SimpleNamespace
    from app.rendering.voice import Voice

    voice = Voice(SimpleNamespace(tts_provider="piper"), "unused")
    received = []

    def fake_piper(text, path):
        received.append(text)
        with wave.open(str(path), "wb") as wav:
            wav.setnchannels(1)
            wav.setsampwidth(2)
            wav.setframerate(24000)
            wav.writeframes(b"\0\0" * 24000)

    def fake_ffmpeg(args, **kwargs):
        shutil.copyfile(args[args.index("-i") + 1], args[-1])

    monkeypatch.setattr(voice, "_piper", fake_piper)
    monkeypatch.setattr("app.rendering.voice.subprocess.run", fake_ffmpeg)
    output = tmp_path / "scene.wav"
    voice.synthesize("y = x ^ 2 dan titik (0, - 4).", output)
    assert received == ["y sama dengan x kuadrat dan titik dengan koordinat nol koma negatif empat."]
    assert output.with_suffix(".speech.txt").read_text().strip() == received[0]
