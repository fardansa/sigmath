import io
import wave
from pathlib import Path

import pytest

from app.rendering.narration import compile_narration, quiz_answer_text, quiz_solution_text
from app.rendering.speech_text import UnsupportedSpeechNotation
from app.rendering.pipeline import build_audio


def test_coordinate_and_quiz_are_spoken_explicitly():
    assert compile_narration("Jawaban (3, 2).", -7) == "Jawaban titik dengan koordinat tiga koma dua."
    assert quiz_answer_text(-7) == "Jawabannya, titik dengan koordinat tiga koma dua."
    assert compile_narration("Puncak (0, -4).", -4) == "Puncak titik dengan koordinat nol koma negatif empat."


def test_incorrect_coordinate_is_rejected():
    with pytest.raises(UnsupportedSpeechNotation, match="tidak berada"):
        compile_narration("Puncak (0, 4).", -4)


def test_render_uses_current_edited_narration(tmp_path):
    class RecordingVoice:
        def __init__(self):
            self.texts = []

        def synthesize(self, text, path):
            self.texts.append(text)
            with wave.open(str(path), "wb") as audio:
                audio.setnchannels(1)
                audio.setsampwidth(2)
                audio.setframerate(24000)
                audio.writeframes(b"\0\0" * 2400)

    voice = RecordingVoice()
    bp = {"math": {"c": -7}, "scenes": [
        {"id": "plot", "narration": "Suntingan guru: titik (3, 2)."},
        {"id": "quiz", "narration": "Coba jawab."},
    ]}
    build_audio(bp, tmp_path, voice)
    assert voice.texts == [
        compile_narration(bp["scenes"][0]["narration"], -7),
        "Coba jawab.",
        quiz_solution_text(-7),
        quiz_answer_text(-7),
    ]
    assert "Suntingan guru: titik (3, 2)." in (tmp_path / "captions.srt").read_text()


def test_scene_focus_and_substitution_examples():
    from app.math_service import substitution_narration
    from app.rendering.narration import validate_scene_focus
    for c in range(-9, 10):
        for x in range(-2, 3):
            narration = substitution_narration(c, x)
            validate_scene_focus("substitute", narration, x)
            assert compile_narration(narration, c)
    with pytest.raises(UnsupportedSpeechNotation):
        validate_scene_focus("substitute", "Masukkan x = -2.", 1)
    with pytest.raises(UnsupportedSpeechNotation):
        validate_scene_focus("curve", "Simetris terhadap sumbu x = 0.")
    with pytest.raises(UnsupportedSpeechNotation):
        validate_scene_focus("quiz", "Jika x sama dengan empat.")


def test_caption_blocks_preserve_coordinates():
    from app.rendering.pipeline import captions_for
    entries = []
    captions_for("Perhatikan titik (-2, 0), (-1, -3), (0, -4), (1, -3), dan (2, 0) pada bidang koordinat.", 0, 12, entries)
    assert entries[0][0] == 0
    assert entries[-1][1] == pytest.approx(12)
    assert all(len(line) <= 38 for _, _, block in entries for line in block.splitlines())
    assert all(len(block.splitlines()) <= 2 for _, _, block in entries)
    assert any("(0, -4)" in block for _, _, block in entries)
