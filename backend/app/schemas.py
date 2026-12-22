from typing import Literal

from pydantic import BaseModel, Field, StrictInt, StrictStr

SCENE_IDS = ("substitute", "table", "plot", "curve", "quiz")
SceneId = Literal["substitute", "table", "plot", "curve", "quiz"]


class Scene(BaseModel):
    id: SceneId
    narration: StrictStr = Field(min_length=1, max_length=300)
    screen_text: StrictStr = Field(min_length=1, max_length=60)

    def validate_text(self):
        if not self.narration.strip() or not self.screen_text.strip():
            raise ValueError("Narasi dan teks layar wajib diisi.")
        return self


def validate_scenes(scenes: list[Scene]) -> list[Scene]:
    if tuple(s.id for s in scenes) != SCENE_IDS:
        raise ValueError("Urutan adegan harus substitute, table, plot, curve, quiz.")
    return [s.validate_text() for s in scenes]


class FormulaRequest(BaseModel):
    formula: StrictStr = Field(min_length=1, max_length=100)


class RevisionRequest(BaseModel):
    revision: StrictInt = Field(ge=1)
    scenes: list[Scene]
    example_x: StrictInt | None = Field(default=None, ge=-2, le=2)


class VideoRequest(BaseModel):
    blueprint_id: StrictStr = Field(min_length=1, max_length=100)
    revision: StrictInt = Field(ge=1)
    approved: bool


class ProviderScenes(BaseModel):
    scenes: list[Scene]


class NarrationPreviewRequest(BaseModel):
    formula: StrictStr = Field(min_length=1, max_length=100)
    narration: StrictStr = Field(min_length=1, max_length=300)
    scene_id: SceneId | None = None
    example_x: StrictInt = Field(default=1, ge=-2, le=2)


class SubstitutionPreviewRequest(BaseModel):
    formula: StrictStr = Field(min_length=1, max_length=100)
    x: StrictInt = Field(ge=-2, le=2)
