import io
import time

import pytest
from fastapi.testclient import TestClient
from PIL import Image

from app.config import Settings
from app.main import create_app
from app.math_service import math_for, parse_formula
from app.providers import ProviderError
from app.schemas import Scene, SCENE_IDS


class FakeProvider:
    def read_photo(self, data, mime):
        return "y = x^2 - 4"

    def draft(self, c):
        return [Scene(id=id, narration="Periksa nilai fungsi.", screen_text=id)
                for id in SCENE_IDS]


def fake_render(bp, out, stage):
    stage("visual")
    stage("assemble")
    (out / "lesson.mp4").write_bytes(b"test-video")


@pytest.fixture
def client(tmp_path):
    app = create_app(Settings(data_dir=tmp_path), FakeProvider(), fake_render)
    with TestClient(app) as client:
        yield client


@pytest.mark.parametrize("raw,c", [
    ("y = x² − 4", -4), ("x^2", 0), ("Y = X² + 3", 3), ("x^2-9", -9),
])
def test_math(raw, c):
    assert parse_formula(raw) == c
    data = math_for(c)
    assert data["vertex"] == [0, c]
    assert data["quiz"]["answer"] == [3, 9 + c]
    assert all(y == x*x+c for x, y in data["points"])


@pytest.mark.parametrize("raw", ["2x²+1", "y=x^2+x", "x² + 10", "x", "x^3"])
def test_reject_math(raw):
    with pytest.raises(ValueError):
        parse_formula(raw)


def test_blueprint_revision_and_video(client):
    response = client.post("/v1/blueprints", json={"formula": "y = x² − 4"})
    assert response.status_code == 201
    bp = response.json()
    assert bp["math"] == math_for(-4)
    scenes = bp["scenes"]
    scenes[0]["narration"] = "Mulai dari nilai x."
    url = "/v1/blueprints/" + bp["id"]
    assert client.put(url, json={"revision": 1, "scenes": scenes}).json()["revision"] == 2
    assert client.put(url, json={"revision": 1, "scenes": scenes}).status_code == 409
    request = {"blueprint_id": bp["id"], "revision": 2, "approved": True}
    assert client.post("/v1/videos", json=dict(request, approved=False)).status_code == 422
    assert client.post("/v1/videos", json=dict(request, revision=1)).status_code == 409
    response = client.post("/v1/videos", json=request)
    assert response.status_code == 202
    job = response.json()
    for _ in range(100):
        job = client.get("/v1/videos/" + job["id"]).json()
        if job["status"] in ("completed", "failed"):
            break
        time.sleep(.03)
    assert job["status"] == "completed"
    assert client.get(job["download_url"]).content == b"test-video"
    duplicate = client.post("/v1/videos", json=request)
    assert duplicate.status_code == 200
    assert duplicate.json()["id"] == job["id"]


def test_photo_and_errors(client):
    image = io.BytesIO()
    Image.new("RGB", (80, 40), "white").save(image, format="PNG")
    result = client.post("/v1/soal/baca-foto", files={"file": ("soal.png", image.getvalue(), "image/png")})
    assert result.json() == {"formula_candidate": "y = x^2 - 4", "requires_confirmation": True}
    assert client.post("/v1/soal/baca-foto", files={"file": ("a.txt", b"abc")}).status_code == 415
    assert client.post("/v1/soal/baca-foto", files={"file": ("a.png", b"x" * (5*1024*1024+1))}).status_code == 413
    assert client.post("/v1/blueprints", json={"formula": "y=2x²+1"}).json()["error"]["code"] == "UNSUPPORTED_FORMULA"
    assert client.get("/v1/videos/unknown").status_code == 404


def test_invalid_scenes(client):
    bp = client.post("/v1/blueprints", json={"formula": "x²"}).json()
    scenes = bp["scenes"]
    scenes[0]["narration"] = " "
    assert client.put("/v1/blueprints/" + bp["id"], json={"revision": 1, "scenes": scenes}).status_code == 422


def test_provider_unavailable(tmp_path):
    class Down(FakeProvider):
        def draft(self, c):
            raise ProviderError()
    with TestClient(create_app(Settings(data_dir=tmp_path), Down(), fake_render)) as client:
        response = client.post("/v1/blueprints", json={"formula": "x²"})
        assert response.status_code == 503
        assert response.json()["error"]["code"] == "SERVICE_UNAVAILABLE"


def test_failed_render_can_be_retried(tmp_path):
    def failing_render(bp, out, stage):
        raise RuntimeError("Render uji gagal")

    with TestClient(create_app(Settings(data_dir=tmp_path), FakeProvider(), failing_render)) as client:
        bp = client.post("/v1/blueprints", json={"formula": "x²"}).json()
        request = {"blueprint_id": bp["id"], "revision": 1, "approved": True}
        job = client.post("/v1/videos", json=request).json()
        for _ in range(100):
            current = client.get("/v1/videos/" + job["id"]).json()
            if current["status"] == "failed":
                break
            time.sleep(.03)
        assert current["status"] == "failed"
        assert current["error"]["code"] == "RENDER_FAILED"
        assert client.get("/v1/videos/" + job["id"] + "/download").status_code == 409
        retry = client.post("/v1/videos", json=request)
        assert retry.status_code == 202
        assert retry.json()["id"] != job["id"]


def test_narration_preview_and_revision_validation(client):
    bp = client.post("/v1/blueprints", json={"formula": "y = x^2 - 4"}).json()
    body = {"formula": bp["formula"], "narration": "Puncak (0, -4)."}
    preview = client.post("/v1/narasi/pratinjau", json=body)
    assert preview.status_code == 200
    assert preview.json()["speech_text"] == "Puncak titik dengan koordinat nol koma negatif empat."
    invalid = dict(body, narration="Puncak (0, 4).")
    assert client.post("/v1/narasi/pratinjau", json=invalid).status_code == 422
    bp["scenes"][0]["narration"] = invalid["narration"]
    response = client.put("/v1/blueprints/" + bp["id"],
                          json={"revision": 1, "scenes": bp["scenes"]})
    assert response.status_code == 422
    assert response.json()["error"]["code"] == "INVALID_NARRATION"


def test_selected_substitution_persists(client):
    bp = client.post("/v1/blueprints", json={"formula": "y = x^2 - 4"}).json()
    preview = client.post("/v1/substitusi/contoh", json={"formula": bp["formula"], "x": -2})
    assert preview.status_code == 200
    assert preview.json()["y"] == 0
    bp["scenes"][0]["narration"] = preview.json()["narration"]
    url = "/v1/blueprints/" + bp["id"]
    updated = client.put(url, json={"revision": 1, "example_x": -2, "scenes": bp["scenes"]})
    assert updated.status_code == 200
    assert updated.json()["math"]["example_x"] == -2
    assert client.post("/v1/substitusi/contoh", json={"formula": bp["formula"], "x": 3}).status_code == 422
    bp["scenes"][0]["narration"] = "Untuk x = 1, hitung nilai y."
    assert client.put(url, json={"revision": 2, "example_x": -2, "scenes": bp["scenes"]}).status_code == 422
