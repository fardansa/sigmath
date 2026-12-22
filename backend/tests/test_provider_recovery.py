import json

import httpx
import pytest

from app.config import Settings
from app.providers import NetraProvider, ProviderError
from app.schemas import SCENE_IDS
from app.rendering.narration import validate_scene_focus, compile_narration


def test_valid_json_with_bad_math_is_repaired_locally(monkeypatch):
    provider = NetraProvider(Settings(netra_key="test"))
    scenes = [{"id": scene, "narration": "Periksa nilai fungsi.", "screen_text": scene}
              for scene in SCENE_IDS]
    scenes[0]["narration"] = "Masukkan x = -2."
    scenes[3]["narration"] = "Grafik simetris terhadap sumbu x = 0."
    calls = []

    def chat(*args):
        calls.append(args)
        return json.dumps({"scenes": scenes})

    monkeypatch.setattr(provider, "_chat", chat)
    result = provider.draft(-4)
    assert len(calls) == 1
    assert result[1].narration == scenes[1]["narration"]
    assert result[0].narration != scenes[0]["narration"]
    assert "sumbu y" in result[3].narration
    for scene in result:
        validate_scene_focus(scene.id, scene.narration, 1)
        compile_narration(scene.narration, -4)


@pytest.mark.parametrize("status,code", [(429, "AI_RATE_LIMIT"), (401, "AI_ACCESS_DENIED"),
                                         (503, "SERVICE_UNAVAILABLE")])
def test_provider_status_is_reported_without_secrets(monkeypatch, status, code):
    request = httpx.Request("POST", "https://example.test")
    response = httpx.Response(status, request=request)

    class Client:
        def __init__(self, **kwargs):
            pass
        def __enter__(self):
            return self
        def __exit__(self, *args):
            pass
        def post(self, *args, **kwargs):
            return response

    monkeypatch.setattr("app.providers.httpx.Client", Client)
    with pytest.raises(ProviderError) as error:
        NetraProvider(Settings(netra_key="test"))._chat([], 10)
    assert error.value.code == code
    assert "test" not in str(error.value)


def test_invalid_json_is_distinguished_from_outage(monkeypatch):
    provider = NetraProvider(Settings(netra_key="test"))
    monkeypatch.setattr(provider, "_chat", lambda *args: "not JSON")
    with pytest.raises(ProviderError) as error:
        provider.draft(-4)
    assert error.value.code == "AI_RESPONSE_INVALID"
    assert error.value.status == 502
