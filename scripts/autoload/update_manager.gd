extends Node

## Autoload: UpdateManager
## Over-The-Air (OTA) data & BGM auto-updater backed by GitHub raw files.
## Downloads only changed data/*.json (into user://data/) and audio/bgm/*.mp3|.ogg (into user://bgm/)
## by comparing SHA-256 hashes against res://data_manifest.json and user://update_cache/manifest.json.

const REPO_RAW_BASE: String = "https://raw.githubusercontent.com/u90777/hitotsubu-no-suna/main/"
const MANIFEST_URL: String = REPO_RAW_BASE + "data_manifest.json"
const BUNDLED_MANIFEST: String = "res://data_manifest.json"
const CACHE_DIR: String = "user://update_cache"
const CACHE_MANIFEST: String = "user://update_cache/manifest.json"

signal status_changed(text: String)
signal update_finished(updated_count: int, ok: bool, message: String)

var is_updating: bool = false
var has_checked_once: bool = false
var last_status: String = ""

var _http: HTTPRequest
var _phase: String = ""
var _queue: Array = []
var _current_item: Dictionary = {}
var _remote_manifest: Dictionary = {}
var _local_hashes: Dictionary = {}
var _done_count: int = 0
var _total_count: int = 0
var _fail_count: int = 0
var _updated_data: bool = false
var _updated_bgm: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http = HTTPRequest.new()
	_http.name = "OTAHttp"
	_http.timeout = 12.0
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)


func _set_status(msg: String) -> void:
	last_status = msg
	status_changed.emit(msg)


func _dest_for_rel(rel: String) -> String:
	if rel.find("..") != -1 or rel.begins_with("/"):
		return ""
	if rel.begins_with("data/") and rel.to_lower().ends_with(".json"):
		var fname: String = rel.substr(5)
		if fname.find("/") == -1 and fname != "":
			return "user://data/" + fname
	if rel.begins_with("audio/bgm/"):
		var fname: String = rel.substr(10)
		var low: String = fname.to_lower()
		if fname.find("/") == -1 and (low.ends_with(".mp3") or low.ends_with(".ogg")):
			return "user://bgm/" + fname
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
	_updated_data = false
	_updated_bgm = false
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


func _start_next_download() -> void:
	if _queue.is_empty():
		_finish_update()
		return
	_current_item = _queue.pop_front()
	_phase = "file"
	var idx: int = _done_count + _fail_count + 1
	var rel: String = str(_current_item.get("rel", ""))
	var fname: String = rel.get_file()
	_set_status("更新ダウンロード中 (%d/%d)：%s" % [idx, _total_count, fname])
	var url: String = "%s%s?t=%d" % [REPO_RAW_BASE, _encode_rel_url(rel), int(Time.get_unix_time_from_system())]
	var err: int = _http.request(url, PackedStringArray(["Cache-Control: no-cache"]))
	if err != OK:
		_fail_count += 1
		_start_next_download()


func _finish_update() -> void:
	_phase = ""
	_save_cache_manifest()
	if _updated_data:
		Data.reload_all()
	if _updated_bgm:
		AudioManager.rescan_bgm()
	is_updating = false
	var ver: String = str(_remote_manifest.get("version", ""))
	var msg: String = ""
	if _done_count > 0 and _fail_count == 0:
		msg = "★ %d件のデータ／BGMを最新に更新しました！（%s）" % [_done_count, ver]
	elif _done_count > 0 and _fail_count > 0:
		msg = "△ %d件更新（%d件失敗）" % [_done_count, _fail_count]
	elif _fail_count > 0:
		msg = "更新に失敗しました（オフライン動作）"
	else:
		msg = "データは最新です（%s）" % (ver if ver != "" else "OK")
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
				_queue.append({
					"rel": rel_s,
					"sha256": r_sha,
					"dest": dest,
				})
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
		var ok: bool = false
		if result == HTTPRequest.RESULT_SUCCESS and response_code == 200 and body.size() > 0 and dest != "":
			var valid_content: bool = true
			if dest.to_lower().ends_with(".json"):
				var check_json: Variant = JSON.parse_string(body.get_string_from_utf8())
				if check_json == null:
					valid_content = false
			if valid_content:
				DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
				var f = FileAccess.open(dest, FileAccess.WRITE)
				if f != null:
					f.store_buffer(body)
					f.close()
					_local_hashes[rel] = r_sha
					if dest.begins_with("user://data/"):
						_updated_data = true
					elif dest.begins_with("user://bgm/"):
						_updated_bgm = true
					ok = true
		if ok:
			_done_count += 1
		else:
			_fail_count += 1
		_start_next_download()
