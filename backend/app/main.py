import asyncio
import io
from contextlib import asynccontextmanager, suppress

from fastapi import FastAPI, File, UploadFile
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse, FileResponse
from PIL import Image, UnidentifiedImageError

from .config import Settings
from .math_service import OBJECTIVE, formula_for, math_for, parse_formula, substitution_narration
from .providers import NetraProvider, ProviderError
from .schemas import (Scene, FormulaRequest, RevisionRequest, VideoRequest, NarrationPreviewRequest, SubstitutionPreviewRequest,
                      validate_scenes)
from .store import Store, Missing, Conflict
from .worker import Worker
from .rendering.pipeline import render_video
from .rendering.narration import compile_narration, validate_scene_focus
from .rendering.speech_text import UnsupportedSpeechNotation


class ApiError(Exception):
    def __init__(self, status, code, message):
        self.status, self.code, self.message = status, code, message


def create_app(settings=None, provider=None, renderer=None):
    settings = settings or Settings()
    store = Store(settings.data_dir, settings.ttl_seconds)
    provider = provider or NetraProvider(settings, store.record_usage)
    worker = Worker(store, renderer or (lambda bp, out, stage:
                    render_video(bp, out, stage, settings, record_usage=store.record_usage)))

    @asynccontextmanager
    async def lifespan(app):
        store.recover()
        store.cleanup()

        async def cleanup_loop():
            while True:
                await asyncio.sleep(3600)
                store.cleanup()

        task = asyncio.create_task(cleanup_loop())
        try:
            yield
        finally:
            task.cancel()
            with suppress(asyncio.CancelledError):
                await task
            worker.close()

    app = FastAPI(title="Sigmath API", version="1.1", lifespan=lifespan)
    # Pengembangan Flutter lokal, tanpa cookie atau kredensial browser.
    app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"],
                       allow_headers=["*"])

    @app.exception_handler(ApiError)
    async def api_error(request, exc):
        return JSONResponse(status_code=exc.status, content={
            "error": {"code": exc.code, "message": exc.message}})

    @app.exception_handler(RequestValidationError)
    async def validation_error(request, exc):
        return JSONResponse(status_code=422, content={
            "error": {"code": "INVALID_INPUT", "message": "Format permintaan tidak valid."}})

    @app.exception_handler(Missing)
    async def missing(request, exc):
        return JSONResponse(status_code=404, content={
            "error": {"code": "NOT_FOUND", "message": "Data tidak ditemukan atau kedaluwarsa."}})

    @app.exception_handler(Conflict)
    async def conflict(request, exc):
        return JSONResponse(status_code=409, content={
            "error": {"code": "REVISION_CONFLICT", "message": "Revisi sudah berubah. Tinjau kembali."}})

    @app.exception_handler(ProviderError)
    async def provider_error(request, exc):
        return JSONResponse(status_code=exc.status, content={
            "error": {"code": exc.code, "message": str(exc)}})

    @app.get("/health")
    def health():
        return {"status": "ok", "version": "1.1"}

    @app.post("/v1/soal/baca-foto")
    def read_photo(file: UploadFile = File(...)):
        data = file.file.read(5 * 1024 * 1024 + 1)
        if len(data) > 5 * 1024 * 1024:
            raise ApiError(413, "FILE_TOO_LARGE", "Foto melebihi 5 MB.")
        try:
            with Image.open(io.BytesIO(data)) as image:
                fmt = image.format
                image.verify()
        except (UnidentifiedImageError, OSError, ValueError, Image.DecompressionBombError):
            raise ApiError(415, "UNSUPPORTED_FILE", "Gunakan foto JPG atau PNG.")
        if fmt not in ("JPEG", "PNG"):
            raise ApiError(415, "UNSUPPORTED_FILE", "Gunakan foto JPG atau PNG.")
        try:
            candidate = provider.read_photo(data, "image/jpeg" if fmt == "JPEG" else "image/png")
        except ValueError:
            raise ApiError(422, "IMAGE_UNREADABLE", "Rumus belum terbaca. Unggah ulang atau ketik rumus.")
        return {"formula_candidate": candidate, "requires_confirmation": True}

    @app.post("/v1/narasi/pratinjau")
    def preview_narration(body: NarrationPreviewRequest):
        try:
            c = parse_formula(body.formula)
            if not body.narration.strip():
                raise ValueError("Narasi wajib diisi.")
            if body.scene_id is not None:
                validate_scene_focus(body.scene_id, body.narration, body.example_x)
            return {"speech_text": compile_narration(body.narration, c)}
        except ValueError as exc:
            raise ApiError(422, "INVALID_NARRATION", str(exc))

    def validate_narrations(scenes, c, example_x):
        try:
            for scene in scenes:
                validate_scene_focus(scene.id, scene.narration, example_x)
                compile_narration(scene.narration, c)
        except UnsupportedSpeechNotation as exc:
            raise ApiError(422, "INVALID_NARRATION", str(exc))

    @app.post("/v1/substitusi/contoh")
    def substitution_preview(body: SubstitutionPreviewRequest):
        try:
            c = parse_formula(body.formula)
            return {"narration": substitution_narration(c, body.x), "y": body.x**2 + c}
        except ValueError as exc:
            raise ApiError(422, "INVALID_INPUT", str(exc))

    @app.post("/v1/blueprints", status_code=201)
    def create_blueprint(body: FormulaRequest):
        try:
            c = parse_formula(body.formula)
        except ValueError as exc:
            raise ApiError(422, "UNSUPPORTED_FORMULA", str(exc))
        scenes = provider.draft(c)
        try:
            scenes = validate_scenes(scenes)
        except ValueError as exc:
            raise ProviderError("Format blueprint tidak valid.") from exc
        try:
            for scene in scenes:
                validate_scene_focus(scene.id, scene.narration, 1)
                compile_narration(scene.narration, c)
        except UnsupportedSpeechNotation as exc:
            raise ProviderError("Narasi AI tidak sesuai grafik.") from exc
        return store.create_blueprint({
            "formula": formula_for(c), "objective": OBJECTIVE, "math": math_for(c),
            "scenes": [s.model_dump() for s in scenes],
        })

    @app.put("/v1/blueprints/{id}")
    def revise(id: str, body: RevisionRequest):
        try:
            scenes = validate_scenes(body.scenes)
        except ValueError as exc:
            raise ApiError(422, "INVALID_INPUT", str(exc))
        current = store.blueprint(id)
        example_x = body.example_x if body.example_x is not None else current["math"].get("example_x", 1)
        validate_narrations(scenes, current["math"]["c"], example_x)
        return store.revise(id, body.revision, [s.model_dump() for s in scenes], example_x)

    @app.post("/v1/videos")
    def create_video(body: VideoRequest):
        if body.approved is not True:
            raise ApiError(422, "INVALID_INPUT", "Blueprint harus disetujui guru.")
        current = store.blueprint(body.blueprint_id)
        if current["revision"] != body.revision:
            raise Conflict()
        scenes = [Scene.model_validate(s) for s in current["scenes"]]
        validate_narrations(scenes, current["math"]["c"], current["math"].get("example_x", 1))
        job, created = store.create_job(body.blueprint_id, body.revision)
        if created:
            worker.submit(job["id"])
        return JSONResponse(status_code=202 if created else 200, content=job)

    @app.get("/v1/videos/{id}")
    def video_status(id: str):
        return store.job(id)

    @app.get("/v1/videos/{id}/download")
    def download(id: str, audio: bool = True, subtitle: bool = True):
        job = store.job(id)
        out = store.outputs / id
        path = out / "lesson.mp4"
        if job["status"] != "completed" or not path.is_file():
            raise ApiError(409, "VIDEO_NOT_READY", "Video belum tersedia.")
        if audio and subtitle:
            return FileResponse(path, media_type="video/mp4", filename=f"sigmath-{id}.mp4")
        variant_name = f"lesson_{'a' if audio else 'm'}_{'s' if subtitle else 'n'}.mp4"
        variant = out / variant_name
        if not variant.is_file():
            import subprocess
            import imageio_ffmpeg

            matches = [p for p in (out / "media").rglob("visual.mp4") if "partial_movie_files" not in str(p)]
            if not matches:
                raise ApiError(409, "VIDEO_NOT_READY", "Berkas visual video belum tersedia.")
            ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
            cmd = [ffmpeg, "-hide_banner", "-loglevel", "error", "-y", "-i", str(matches[0])]
            if audio:
                cmd += ["-i", str(out / "narration.wav")]
            if subtitle:
                style = ("FontName=Helvetica Neue,FontSize=16,PrimaryColour=&H00FFFFFF,"
                         "OutlineColour=&H002E3217,BorderStyle=3,Outline=2,MarginV=12")
                cmd += ["-vf", f"subtitles=captions.srt:force_style='{style}'",
                        "-c:v", "libx264", "-pix_fmt", "yuv420p", "-preset", "fast", "-crf", "20"]
            else:
                cmd += ["-c:v", "copy"]
            if audio:
                cmd += ["-c:a", "aac", "-b:a", "160k", "-shortest"]
            else:
                cmd += ["-an"]
            cmd += ["-movflags", "+faststart", str(variant)]
            subprocess.run(cmd, check=True, cwd=out)
        suffix = f"{'audio' if audio else 'video-saja'}_{'sub' if subtitle else 'tanpa-sub'}"
        return FileResponse(variant, media_type="video/mp4", filename=f"sigmath-{id}-{suffix}.mp4")

    return app


app = create_app()
