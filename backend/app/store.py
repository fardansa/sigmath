"""Penyimpanan revisi dan pekerjaan render lokal untuk satu server."""
import json
import sqlite3
import time
from contextlib import contextmanager
from pathlib import Path
from uuid import uuid4


class Missing(Exception):
    pass


class Conflict(Exception):
    pass


class Store:
    def __init__(self, root: Path, ttl: int):
        self.root = root
        self.ttl = ttl
        root.mkdir(parents=True, exist_ok=True)
        self.outputs = root / "videos"
        self.outputs.mkdir(exist_ok=True)
        self.db = root / "sigmath.sqlite3"
        with self.connect() as con:
            con.executescript("""
                CREATE TABLE IF NOT EXISTS blueprints (
                    id TEXT PRIMARY KEY, revision INTEGER NOT NULL,
                    body TEXT NOT NULL, updated REAL NOT NULL);
                CREATE TABLE IF NOT EXISTS videos (
                    id TEXT PRIMARY KEY, blueprint_id TEXT NOT NULL,
                    revision INTEGER NOT NULL, body TEXT NOT NULL,
                    status TEXT NOT NULL, stage TEXT, error TEXT, updated REAL NOT NULL);
                CREATE INDEX IF NOT EXISTS video_revision ON videos(blueprint_id, revision);
                CREATE TABLE IF NOT EXISTS usage (
                    provider TEXT NOT NULL, kind TEXT NOT NULL, units TEXT NOT NULL,
                    created REAL NOT NULL);
            """)

    @contextmanager
    def connect(self):
        con = sqlite3.connect(self.db, timeout=15)
        con.row_factory = sqlite3.Row
        try:
            with con:
                yield con
        finally:
            con.close()

    def create_blueprint(self, body):
        body = dict(body, id="bp_" + uuid4().hex, revision=1)
        with self.connect() as con:
            con.execute("INSERT INTO blueprints VALUES (?, ?, ?, ?)",
                        (body["id"], 1, json.dumps(body, ensure_ascii=False), time.time()))
        return body

    def blueprint(self, id):
        with self.connect() as con:
            row = con.execute("SELECT body FROM blueprints WHERE id=? AND updated>?",
                              (id, time.time() - self.ttl)).fetchone()
            if row is None:
                raise Missing()
            return json.loads(row["body"])

    def revise(self, id, revision, scenes, example_x=None):
        with self.connect() as con:
            con.execute("BEGIN IMMEDIATE")
            row = con.execute("SELECT * FROM blueprints WHERE id=? AND updated>?",
                              (id, time.time() - self.ttl)).fetchone()
            if row is None:
                raise Missing()
            if row["revision"] != revision:
                raise Conflict()
            body = json.loads(row["body"])
            body.update(revision=revision + 1, scenes=scenes)
            if example_x is not None:
                body["math"]["example_x"] = example_x
            con.execute("UPDATE blueprints SET revision=?, body=?, updated=? WHERE id=?",
                        (revision + 1, json.dumps(body, ensure_ascii=False), time.time(), id))
        return body

    @staticmethod
    def public_job(row):
        done = row["status"] == "completed"
        return {"id": row["id"], "blueprint_id": row["blueprint_id"],
                "revision": row["revision"], "status": row["status"], "stage": row["stage"],
                "download_url": f"/v1/videos/{row['id']}/download" if done else None,
                "error": json.loads(row["error"]) if row["error"] else None}

    def create_job(self, bp_id, revision):
        now = time.time()
        with self.connect() as con:
            con.execute("BEGIN IMMEDIATE")
            bp = con.execute("SELECT * FROM blueprints WHERE id=? AND updated>?",
                             (bp_id, now - self.ttl)).fetchone()
            if bp is None:
                raise Missing()
            if bp["revision"] != revision:
                raise Conflict()
            existing = con.execute("""SELECT * FROM videos WHERE blueprint_id=? AND revision=?
                AND status IN ('queued','processing','completed') AND updated>?
                ORDER BY updated DESC LIMIT 1""", (bp_id, revision, now - self.ttl)).fetchone()
            if existing:
                return self.public_job(existing), False
            id = "vid_" + uuid4().hex
            con.execute("INSERT INTO videos VALUES (?, ?, ?, ?, 'queued', NULL, NULL, ?)",
                        (id, bp_id, revision, bp["body"], now))
            row = con.execute("SELECT * FROM videos WHERE id=?", (id,)).fetchone()
            return self.public_job(row), True

    def job(self, id):
        with self.connect() as con:
            row = con.execute("SELECT * FROM videos WHERE id=? AND updated>?",
                              (id, time.time() - self.ttl)).fetchone()
            if row is None:
                raise Missing()
            return self.public_job(row)

    def snapshot(self, id):
        with self.connect() as con:
            row = con.execute("SELECT body FROM videos WHERE id=?", (id,)).fetchone()
            if row is None:
                raise Missing()
            return json.loads(row["body"])

    def update_job(self, id, status, stage=None, error=None):
        with self.connect() as con:
            con.execute("UPDATE videos SET status=?, stage=?, error=?, updated=? WHERE id=?",
                        (status, stage, json.dumps(error) if error else None, time.time(), id))

    def recover(self):
        with self.connect() as con:
            con.execute("""UPDATE videos SET status='failed', stage=NULL, error=?, updated=?
                WHERE status IN ('queued','processing')""",
                (json.dumps({"code": "RENDER_INTERRUPTED", "message": "Render terhenti. Silakan coba lagi."}),
                 time.time()))

    def record_usage(self, provider, kind, units):
        with self.connect() as con:
            con.execute("INSERT INTO usage VALUES (?, ?, ?, ?)",
                        (provider, kind, json.dumps(units), time.time()))

    def cleanup(self):
        import shutil
        cutoff = time.time() - self.ttl
        with self.connect() as con:
            con.execute("BEGIN IMMEDIATE")
            ids = [row["id"] for row in con.execute(
                "SELECT id FROM videos WHERE updated<? AND status IN ('completed','failed')", (cutoff,))]
            con.execute("DELETE FROM videos WHERE updated<? AND status IN ('completed','failed')", (cutoff,))
            con.execute("DELETE FROM blueprints WHERE updated<?", (cutoff,))
            con.execute("DELETE FROM usage WHERE created<?", (cutoff,))
        for id in ids:
            shutil.rmtree(self.outputs / id, ignore_errors=True)
