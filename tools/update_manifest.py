#!/usr/bin/env python3
"""
Build code_patch.pck (Godot 4 PCK v2 containing all scripts/ and scenes/)
and generate data_manifest.json with SHA-256 hashes for FULL OTA updates:
- code_patch.pck (scripts/**/*.gd, scenes/**/*.tscn|.tres)
- data/*.json
- art/**/*.png|.jpg|.jpeg
- audio/bgm/*.mp3|.ogg
- audio/se/*.ogg
"""
import datetime
import hashlib
import json
import os
import struct

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_MANIFEST = os.path.join(ROOT, "data_manifest.json")
OUT_PCK = os.path.join(ROOT, "code_patch.pck")


def sha256_file(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        while True:
            chunk = f.read(65536)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def align_up(n: int, align: int) -> int:
    rem = n % align
    return n if rem == 0 else n + (align - rem)


def build_code_patch_pck() -> None:
    """Pack all scripts/**/*.gd and scenes/**/*.tscn|.tres into a Godot 4 PCK v2 archive."""
    entries = []
    for top in ("scripts", "scenes"):
        base = os.path.join(ROOT, top)
        if not os.path.isdir(base):
            continue
        for dp, dns, fns in os.walk(base):
            dns.sort()
            for fn in sorted(fns):
                low = fn.lower()
                if low.endswith((".gd", ".tscn", ".tres")):
                    full = os.path.join(dp, fn)
                    rel = os.path.relpath(full, ROOT).replace("\\", "/")
                    with open(full, "rb") as f:
                        data = f.read()
                    entries.append((rel, data))

    # Godot 4 PCK v2 header size:
    # magic(4) + fmt_ver(4) + major(4) + minor(4) + patch(4) + flags(4) + file_base(8) + reserved(64) + count(4) = 100 bytes
    dir_size = 0
    prepared = []
    for rel, data in entries:
        raw_path = rel.encode("utf-8")
        padded_len = align_up(len(raw_path), 4)
        padded_path = raw_path + b"\x00" * (padded_len - len(raw_path))
        md5 = hashlib.md5(data).digest()
        # entry: path_len(4) + padded_path + offset(8) + size(8) + md5(16) + flags(4)
        dir_size += 4 + padded_len + 8 + 8 + 16 + 4
        prepared.append((padded_path, data, md5))

    header_plus_dir = 100 + dir_size
    file_base = align_up(header_plus_dir, 16)

    buf = bytearray()
    # Magic "GDPC"
    buf.extend(b"GDPC")
    # Format v2, Engine 4.0.0, flags=0, file_base, 16 reserved uint32s, file_count
    buf.extend(struct.pack("<IIIIIQ", 2, 4, 0, 0, 0, file_base))
    buf.extend(b"\x00" * 64)
    buf.extend(struct.pack("<I", len(prepared)))

    rel_offset = 0
    blobs = bytearray()
    for padded_path, data, md5 in prepared:
        buf.extend(struct.pack("<I", len(padded_path)))
        buf.extend(padded_path)
        buf.extend(struct.pack("<QQ", rel_offset, len(data)))
        buf.extend(md5)
        buf.extend(struct.pack("<I", 0))
        blobs.extend(data)
        pad = align_up(len(data), 16) - len(data)
        if pad:
            blobs.extend(b"\x00" * pad)
        rel_offset += len(data) + pad

    if len(buf) < file_base:
        buf.extend(b"\x00" * (file_base - len(buf)))
    buf.extend(blobs)

    new_bytes = bytes(buf)
    if os.path.isfile(OUT_PCK):
        with open(OUT_PCK, "rb") as f:
            if f.read() == new_bytes:
                return
    with open(OUT_PCK, "wb") as f:
        f.write(new_bytes)
    print(f"Built code_patch.pck ({len(prepared)} code/scene files, {len(new_bytes):,} bytes).")


def main() -> None:
    build_code_patch_pck()

    files = {}
    if os.path.isfile(OUT_PCK):
        files["code_patch.pck"] = {
            "sha256": sha256_file(OUT_PCK),
            "size": os.path.getsize(OUT_PCK),
        }

    # data/*.json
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

    # art/**/*.png|.jpg|.jpeg
    art_dir = os.path.join(ROOT, "art")
    if os.path.isdir(art_dir):
        for dp, dns, fns in os.walk(art_dir):
            dns.sort()
            for fn in sorted(fns):
                low = fn.lower()
                if low.endswith((".png", ".jpg", ".jpeg")):
                    full = os.path.join(dp, fn)
                    rel = os.path.relpath(full, ROOT).replace("\\", "/")
                    files[rel] = {
                        "sha256": sha256_file(full),
                        "size": os.path.getsize(full),
                    }

    # audio/bgm/*.mp3|.ogg
    bgm_dir = os.path.join(ROOT, "audio", "bgm")
    if os.path.isdir(bgm_dir):
        for fn in sorted(os.listdir(bgm_dir)):
            low = fn.lower()
            if low.endswith((".mp3", ".ogg")):
                full = os.path.join(bgm_dir, fn)
                if os.path.isfile(full):
                    files[f"audio/bgm/{fn}"] = {
                        "sha256": sha256_file(full),
                        "size": os.path.getsize(full),
                    }

    # audio/se/*.ogg
    se_dir = os.path.join(ROOT, "audio", "se")
    if os.path.isdir(se_dir):
        for fn in sorted(os.listdir(se_dir)):
            if fn.lower().endswith(".ogg"):
                full = os.path.join(se_dir, fn)
                if os.path.isfile(full):
                    files[f"audio/se/{fn}"] = {
                        "sha256": sha256_file(full),
                        "size": os.path.getsize(full),
                    }

    prev_files = {}
    if os.path.isfile(OUT_MANIFEST):
        try:
            with open(OUT_MANIFEST, "r", encoding="utf-8") as f:
                prev_files = json.load(f).get("files", {})
        except Exception:
            prev_files = {}

    if prev_files == files and os.path.isfile(OUT_MANIFEST):
        print("data_manifest.json is already up to date.")
        return

    now = datetime.datetime.now(datetime.timezone.utc)
    manifest = {
        "version": now.strftime("%Y%m%d-%H%M%S"),
        "updated_at": now.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "files": files,
    }
    with open(OUT_MANIFEST, "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, separators=(",", ":"))
        f.write("\n")
    print(f"Updated data_manifest.json ({len(files)} files, version {manifest['version']}).")


if __name__ == "__main__":
    main()
