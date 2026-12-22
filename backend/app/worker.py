from concurrent.futures import ThreadPoolExecutor
import logging

logger = logging.getLogger(__name__)


class Worker:
    def __init__(self, store, renderer):
        self.store = store
        self.renderer = renderer
        self.pool = ThreadPoolExecutor(max_workers=1, thread_name_prefix="sigmath-render")

    def submit(self, id):
        self.pool.submit(self.run, id)

    def run(self, id):
        def stage(name):
            self.store.update_job(id, "processing", name)
        try:
            out = self.store.outputs / id
            out.mkdir(parents=True, exist_ok=True)
            stage("audio")
            self.renderer(self.store.snapshot(id), out, stage)
            if not (out / "lesson.mp4").is_file():
                raise RuntimeError("MP4 tidak dihasilkan.")
            self.store.update_job(id, "completed")
        except Exception:
            logger.exception("Render gagal untuk %s", id)
            self.store.update_job(id, "failed", error={
                "code": "RENDER_FAILED",
                "message": "Video gagal dibuat. Periksa konfigurasi suara dan coba lagi.",
            })

    def close(self):
        self.pool.shutdown(wait=True)
