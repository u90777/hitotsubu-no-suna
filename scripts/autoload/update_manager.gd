extends Node

## Autoload: UpdateManager (Loaded FIRST in project.godot)
## Full Over-The-Air (OTA) auto-updater backed by GitHub raw files:
## - code_patch.pck -> user://update_cache/code_patch.pck (mounted via ProjectSettings.load_resource_pack)
## - data/*.json    -> user://data/*.json
## - art/**/*.png|.jpg -> user://override/art/...
## - audio/bgm/*.mp3|.ogg -> user://bgm/...
## - audio/se/*.ogg -> user://se/...

const REPO_RAW_BASE: String = "https://raw.githubusercontent.com/u90777/hitotsubu-no-suna/main/"
const MANIFEST_URL: String = REPO_RAW_BASE + "data_manifest.json"
const BUNDLED_MANIFEST: String = "res://data_manifest.json"
const CACHE_DIR: String = "user://update_cache"
const CACHE_MANIFEST: String = "user://update_cache/manifest.json"
const CODE_PATCH_DEST: String = "user://update_cache/code_patch.pck"
const MAX_RETRIES: int = 2

signal status_changed(text: String)
signal update_finished(updated_count: int, ok: bool, message: String)

var is_updating: bool = false
var has_checked_once: bool = false
var last_status: String = ""
var code_patch_updated_this_session: bool = false
var code_patch_mounted: bool = false

var _http: HTTPRequest
var _phase: String = ""
var _queue: Array = []
var _current_item: Dictionary = {}
var _remote_manifest: Dictionary = {}
var _local_hashes: Dictionary = {}
var _done_count: int = 0
var _total_count: int = 0
var _fail_count: int = 0
var _done_bytes: int = 0
var _total_bytes: int = 0
var _unsaved_writes: int = 0
var _updated_data: bool = false
var _updated_art: bool = false
var _updated_audio: bool = false
var _updated_code: bool = false


func _mount_code_patch() -> bool:
	if not FileAccess.file_exists(CODE_PATCH_DEST):
		return false
	var abs_p: String = ProjectSettings.globalize_path(CODE_PATCH_DEST)
	var ok: bool = ProjectSettings.load_resource_pack(abs_p, true)
	if not ok:
		ok = ProjectSettings.load_resource_pack(CODE_PATCH_DEST, true)
	code_patch_mounted = ok
	return ok


func _apply_patched_theme() -> void:
	var th: Resource = ResourceLoader.load("res://scenes/ui/game_theme.tres", "Theme", ResourceLoader.CACHE_MODE_REPLACE)
	if th is Theme and get_tree() != null and get_tree().root != null:
		get_tree().root.theme = th


func _enter_tree() -> void:
	# アプリ本体（zip・APK）のほうが 前に ダウンロードした 更新より 新しいときは、
	# 古い 更新データを 消してから 起動する（古い データが 新しい 中身を 上書きしないように）
	_discard_stale_cache()
	# Mount any previously downloaded code_patch.pck BEFORE scenes load
	_mount_code_patch()


func _discard_stale_cache() -> void:
	var bundled_ver: String = str(_load_manifest_dict(BUNDLED_MANIFEST).get("version", ""))
	var cached: Dictionary = _load_manifest_dict(CACHE_MANIFEST)
	var cached_ver: String = str(cached.get("version", ""))
	var has_pck: bool = FileAccess.file_exists(CODE_PATCH_DEST)
	if cached.is_empty() and not has_pck:
		return
	if cached_ver != "" and bundled_ver != "" and cached_ver >= bundled_ver:
		return
	# 前に ダウンロードした ファイルだけを 消す（自分で 入れた BGM などは 残す）
	var c_files: Variant = cached.get("files", {})
	if c_files is Dictionary:
		for rel in c_files.keys():
			var dest: String = _dest_for_rel(str(rel))
			if dest != "" and FileAccess.file_exists(dest):
				DirAccess.remove_absolute(dest)
	if has_pck:
		DirAccess.remove_absolute(CODE_PATCH_DEST)
	if FileAccess.file_exists(CACHE_MANIFEST):
		DirAccess.remove_absolute(CACHE_MANIFEST)
	print("UpdateManager: 古い更新データ（%s）を消しました。本体（%s）で起動します。" % [cached_ver, bundled_ver])


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if code_patch_mounted:
		call_deferred("_apply_patched_theme")
	_http = HTTPRequest.new()
	_http.name = "OTAHttp"
	_http.timeout = 45.0
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)


func _set_status(msg: String) -> void:
	last_status = msg
	status_changed.emit(msg)


func _dest_for_rel(rel: String) -> String:
	if rel.find("..") != -1 or rel.begins_with("/"):
		return ""
	if rel == "code_patch.pck":
		return CODE_PATCH_DEST
	var low: String = rel.to_lower()
	if rel.begins_with("data/") and low.ends_with(".json"):
		var fname: String = rel.substr(5)
		if fname.find("/") == -1 and fname != "":
			return "user://data/" + fname
	if rel.begins_with("audio/bgm/"):
		var fname: String = rel.substr(10)
		if fname.find("/") == -1 and (low.ends_with(".mp3") or low.ends_with(".ogg")):
			return "user://bgm/" + fname
	if rel.begins_with("audio/se/"):
		var fname: String = rel.substr(9)
		if fname.find("/") == -1 and low.ends_with(".ogg"):
			return "user://se/" + fname
	if rel.begins_with("art/") and (low.ends_with(".png") or low.ends_with(".jpg") or low.ends_with(".jpeg")):
		return "user://override/" + rel
	return ""


func _load_manifest_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		return parsed
	return {}


func _load_local_hashes() -> void:
	_local_hashes.clear()
	var bundled: Dictionary = _load_manifest_dict(BUNDLED_MANIFEST)
	var b_files: Variant = bundled.get("files", {})
	if b_files is Dictionary:
		for rel in b_files.keys():
			var info: Variant = b_files[rel]
			if info is Dictionary:
				_local_hashes[str(rel)] = str(info.get("sha256", ""))
	var cached: Dictionary = _load_manifest_dict(CACHE_MANIFEST)
	var c_files: Variant = cached.get("files", {})
	if c_files is Dictionary:
		for rel in c_files.keys():
			var rel_s: String = str(rel)
			var dest: String = _dest_for_rel(rel_s)
			if dest != "" and FileAccess.file_exists(dest):
				var info: Variant = c_files[rel]
				if info is Dictionary:
					_local_hashes[rel_s] = str(info.get("sha256", ""))


func _save_cache_manifest() -> void:
	DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	var out_files: Dictionary = {}
	for rel in _local_hashes.keys():
		var rel_s: String = str(rel)
		var dest: String = _dest_for_rel(rel_s)
		if dest != "" and FileAccess.file_exists(dest):
			out_files[rel_s] = {"sha256": str(_local_hashes[rel_s])}
	var payload: Dictionary = {
		"version": str(_remote_manifest.get("version", "")),
		"updated_at": str(_remote_manifest.get("updated_at", "")),
		"files": out_files,
	}
	var f = FileAccess.open(CACHE_MANIFEST, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


func _encode_rel_url(rel: String) -> String:
	var parts: PackedStringArray = rel.split("/")
	var encoded: PackedStringArray = PackedStringArray()
	for p in parts:
		encoded.append(p.uri_encode())
	return "/".join(encoded)


func _priority_for_rel(rel: String) -> int:
	if rel == "code_patch.pck":
		return 0
	if rel.begins_with("data/"):
		return 1
	if rel.begins_with("art/"):
		return 2
	if rel.begins_with("audio/se/"):
		return 3
	if rel.to_lower().ends_with(".ogg"):
		return 4
	return 5


func _is_valid_payload(dest: String, body: PackedByteArray) -> bool:
	var low_dest: String = dest.to_lower()
	if low_dest.ends_with(".json"):
		return JSON.parse_string(body.get_string_from_utf8()) != null
	if low_dest.ends_with(".pck"):
		return body.size() >= 16 and body[0] == 0x47 and body[1] == 0x44 and body[2] == 0x50 and body[3] == 0x43
	if low_dest.ends_with(".png"):
		return body.size() >= 8 and body[0] == 0x89 and body[1] == 0x50 and body[2] == 0x4E and body[3] == 0x47
	if low_dest.ends_with(".jpg") or low_dest.ends_with(".jpeg"):
		return body.size() >= 4 and body[0] == 0xFF and body[1] == 0xD8
	if low_dest.ends_with(".ogg"):
		return body.size() >= 4 and body[0] == 0x4F and body[1] == 0x67 and body[2] == 0x67 and body[3] == 0x53
	if low_dest.ends_with(".mp3"):
		if body.size() < 4:
			return false
		var is_id3: bool = body[0] == 0x49 and body[1] == 0x44 and body[2] == 0x33
		var is_sync: bool = body[0] == 0xFF and (body[1] & 0xE0) == 0xE0
		return is_id3 or is_sync
	return body.size() > 0


func check_and_update() -> void:
	if is_updating:
		return
	is_updating = true
	has_checked_once = true
	_phase = "manifest"
	_queue.clear()
	_current_item = {}
	_remote_manifest = {}
	_done_count = 0
	_total_count = 0
	_fail_count = 0
	_done_bytes = 0
	_total_bytes = 0
	_unsaved_writes = 0
	_updated_data = false
	_updated_art = false
	_updated_audio = false
	_updated_code = false
	_load_local_hashes()
	_set_status("GitHub から最新データを確認中…")
	var url: String = "%s?t=%d" % [MANIFEST_URL, int(Time.get_unix_time_from_system())]
	var err: int = _http.request(url, PackedStringArray(["Cache-Control: no-cache"]))
	if err != OK:
		is_updating = false
		_phase = ""
		var msg: String = "オフライン（ローカルデータで起動）"
		_set_status(msg)
		update_finished.emit(0, false, msg)


func _request_current_item() -> void:
	_phase = "file"
	var idx: int = _done_count + _fail_count + 1
	var rel: String = str(_current_item.get("rel", ""))
	var fname: String = rel.get_file()
	var retries: int = int(_current_item.get("retries", 0))
	var retry_tag: String = (" [再試行%d]" % retries) if retries > 0 else ""
	if _total_bytes >= 1048576:
		var done_mb: float = float(_done_bytes) / 1048576.0
		var tot_mb: float = float(_total_bytes) / 1048576.0
		_set_status("更新中 (%d/%d · %.1f/%.1fMB)%s：%s" % [idx, _total_count, done_mb, tot_mb, retry_tag, fname])
	else:
		_set_status("更新ダウンロード中 (%d/%d)%s：%s" % [idx, _total_count, retry_tag, fname])
	var url: String = "%s%s?t=%d" % [REPO_RAW_BASE, _encode_rel_url(rel), int(Time.get_unix_time_from_system())]
	var err: int = _http.request(url, PackedStringArray(["Cache-Control: no-cache"]))
	if err != OK:
		if retries < MAX_RETRIES:
			_current_item["retries"] = retries + 1
			call_deferred("_request_current_item")
		else:
			_fail_count += 1
			_start_next_download()


func _start_next_download() -> void:
	if _queue.is_empty():
		_finish_update()
		return
	_current_item = _queue.pop_front()
	_request_current_item()


func _finish_update() -> void:
	_phase = ""
	_save_cache_manifest()
	if _updated_code and FileAccess.file_exists(CODE_PATCH_DEST):
		_mount_code_patch()
		if code_patch_mounted:
			_apply_patched_theme()
		code_patch_updated_this_session = true
	if _updated_data or _updated_art:
		Data.reload_all()
	if _updated_audio:
		AudioManager.rescan_bgm()
	is_updating = false
	var ver: String = str(_remote_manifest.get("version", ""))
	var pck_tag: String = " [PCK:OK]" if code_patch_mounted else ""
	var msg: String = ""
	if _done_count > 0 and _fail_count == 0:
		if _updated_code:
			msg = "★ %d件を最新に更新！（コード更新あり：アプリ再起動で完全反映）%s" % [_done_count, pck_tag]
		else:
			msg = "★ %d件のデータ・画像・BGMを最新に更新しました！（%s）%s" % [_done_count, ver, pck_tag]
	elif _done_count > 0 and _fail_count > 0:
		msg = "△ %d件更新（%d件失敗・もう一度押すと続きから再開できます）" % [_done_count, _fail_count]
	elif _fail_count > 0:
		msg = "更新に失敗しました（オフライン動作）"
	else:
		msg = "すべて最新です（%s）%s" % [ver if ver != "" else "OK", pck_tag]
	_set_status(msg)
	update_finished.emit(_done_count, _fail_count == 0, msg)


func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _phase == "manifest":
		if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
			is_updating = false
			_phase = ""
			var msg: String = "オフライン（ローカルデータで起動）"
			_set_status(msg)
			update_finished.emit(0, false, msg)
			return
		var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
		if not (parsed is Dictionary) or not parsed.has("files") or not (parsed["files"] is Dictionary):
			is_updating = false
			_phase = ""
			var msg2: String = "マニフェスト確認エラー（ローカルデータ使用）"
			_set_status(msg2)
			update_finished.emit(0, false, msg2)
			return
		_remote_manifest = parsed
		var r_files: Dictionary = parsed["files"]
		for rel in r_files.keys():
			var rel_s: String = str(rel)
			var dest: String = _dest_for_rel(rel_s)
			if dest == "":
				continue
			var info: Variant = r_files[rel]
			if not (info is Dictionary):
				continue
			var r_sha: String = str(info.get("sha256", ""))
			var l_sha: String = str(_local_hashes.get(rel_s, ""))
			if r_sha != "" and r_sha != l_sha:
				var fsize: int = int(info.get("size", 0))
				_total_bytes += maxi(0, fsize)
				_queue.append({
					"rel": rel_s,
					"sha256": r_sha,
					"dest": dest,
					"size": fsize,
					"prio": _priority_for_rel(rel_s),
					"retries": 0,
				})
		_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var pa: int = int(a.get("prio", 9))
			var pb: int = int(b.get("prio", 9))
			if pa != pb:
				return pa < pb
			return str(a.get("rel", "")) < str(b.get("rel", ""))
		)
		_total_count = _queue.size()
		if _total_count == 0:
			_finish_update()
		else:
			_start_next_download()
		return

	if _phase == "file":
		var rel: String = str(_current_item.get("rel", ""))
		var dest: String = str(_current_item.get("dest", ""))
		var r_sha: String = str(_current_item.get("sha256", ""))
		var fsize: int = int(_current_item.get("size", 0))
		var ok: bool = false
		if result == HTTPRequest.RESULT_SUCCESS and response_code == 200 and body.size() > 0 and dest != "":
			if _is_valid_payload(dest, body):
				DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
				var f = FileAccess.open(dest, FileAccess.WRITE)
				if f != null:
					f.store_buffer(body)
					f.close()
					_local_hashes[rel] = r_sha
					if dest == CODE_PATCH_DEST:
						_updated_code = true
					elif dest.begins_with("user://data/"):
						_updated_data = true
					elif dest.begins_with("user://override/art/"):
						_updated_art = true
					elif dest.begins_with("user://bgm/") or dest.begins_with("user://se/"):
						_updated_audio = true
					ok = true
		if ok:
			_done_count += 1
			_done_bytes += maxi(fsize, body.size())
			_unsaved_writes += 1
			# Save manifest incrementally so large MP3 syncs are 100% resumable
			if dest == CODE_PATCH_DEST or dest.to_lower().ends_with(".mp3") or _unsaved_writes >= 10:
				_save_cache_manifest()
				_unsaved_writes = 0
			_start_next_download()
		else:
			var retries: int = int(_current_item.get("retries", 0))
			if retries < MAX_RETRIES:
				_current_item["retries"] = retries + 1
				call_deferred("_request_current_item")
			else:
				_fail_count += 1
				_start_next_download()
