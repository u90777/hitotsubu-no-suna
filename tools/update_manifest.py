#!/usr/bin/env python3
"""Generate data_manifest.json with SHA-256 hashes for OTA updates (data/*.json and audio/bgm/*.mp3|.ogg)."""
import datetime
import hashlib
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_PATH = os.path.join(ROOT, "data_manifest.json")


def sha256_file(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        while True:
            chunk = f.read(65536)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def main() -> None:
    files = {}

    data_dir = os.path.join(ROOT, "data")
    if os.path.isdir(data_dir):
        for fn in sorted(os.listdir(data_dir)):
            if fn.lower().endswith(".json"):
                full = os.path.join(data_dir, fn)
                if os.path.isfile(full):
                    files[f"data/{fn}"] = {
                        "sha256": sha256_file(full),
                        "size": os.path.getsize(full),
                    }

    bgm_dir = os.path.join(ROOT, "audio", "bgm")
    if os.path.isdir(bgm_dir):
        for fn in sorted(os.listdir(bgm_dir)):
            low = fn.lower()
            if low.endswith(".mp3") or low.endswith(".ogg"):
                full = os.path.join(bgm_dir, fn)
                if os.path.isfile(full):
                    files[f"audio/bgm/{fn}"] = {
                        "sha256": sha256_file(full),
                        "size": os.path.getsize(full),
                    }

    prev_files = {}
    if os.path.isfile(OUT_PATH):
        try:
            with open(OUT_PATH, "r", encoding="utf-8") as f:
                prev = json.load(f)
                prev_files = prev.get("files", {})
        except Exception:
            prev_files = {}

    if prev_files == files and os.path.isfile(OUT_PATH):
        print("data_manifest.json is already up to date.")
        return

    now = datetime.datetime.now(datetime.timezone.utc)
    manifest = {
        "version": now.strftime("%Y%m%d-%H%M%S"),
        "updated_at": now.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "files": files,
    }
    with open(OUT_PATH, "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print(f"Updated data_manifest.json ({len(files)} files, version {manifest['version']}).")


if __name__ == "__main__":
    main()
