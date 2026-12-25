extends RefCounted

## Android v.1.0.2 OTA-safe texture loader.
## Reads user://override/... via FileAccess.get_file_as_bytes() first, then falls back cleanly.

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func _get_data() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("Data")
	return null


static func has_tex(res_path: String) -> bool:
	if res_path == "":
		return false
	if res_path.begins_with("res://"):
		var ov: String = "user://override/" + res_path.substr(6)
		if FileAccess.file_exists(ov):
			return true
	if ResourceLoader.exists(res_path):
		return true
	var dnode: Node = _get_data()
	if dnode != null and dnode.has_method("has_tex"):
		return bool(dnode.call("has_tex", res_path))
	return false


static func _load_image_from_user_file(ov: String) -> Image:
	if not FileAccess.file_exists(ov):
		return null
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(ov)
	if bytes.size() >= 8:
		var img: Image = Image.new()
		var err: int = ERR_INVALID_DATA
		if bytes[0] == 0x89 and bytes[1] == 0x50 and bytes[2] == 0x4E and bytes[3] == 0x47:
			err = img.load_png_from_buffer(bytes)
		elif bytes[0] == 0xFF and bytes[1] == 0xD8:
			err = img.load_jpg_from_buffer(bytes)
		elif bytes.size() >= 12 and bytes[0] == 0x52 and bytes[1] == 0x49 and bytes[2] == 0x46 and bytes[3] == 0x46:
			err = img.load_webp_from_buffer(bytes)
		else:
			var low: String = ov.to_lower()
			if low.ends_with(".jpg") or low.ends_with(".jpeg"):
				err = img.load_jpg_from_buffer(bytes)
			elif low.ends_with(".webp"):
				err = img.load_webp_from_buffer(bytes)
			else:
				err = img.load_png_from_buffer(bytes)
		if err == OK and not img.is_empty():
			return img
	var gpath: String = ProjectSettings.globalize_path(ov)
	var img2: Image = Image.load_from_file(gpath)
	if img2 != null and not img2.is_empty():
		return img2
	return null


static func load_tex(res_path: String) -> Texture2D:
	if res_path == "":
		return null
	if _cache.has(res_path):
		return _cache[res_path]
	if res_path.begins_with("res://"):
		var ov: String = "user://override/" + res_path.substr(6)
		var img: Image = _load_image_from_user_file(ov)
		if img != null and not img.is_empty():
			var itex: ImageTexture = ImageTexture.create_from_image(img)
			_cache[res_path] = itex
			return itex
	if ResourceLoader.exists(res_path):
		var res: Resource = ResourceLoader.load(res_path)
		if res is Texture2D:
			_cache[res_path] = res
			return res
	var dnode: Node = _get_data()
	if dnode != null and dnode.has_method("load_tex"):
		var dtex: Variant = dnode.call("load_tex", res_path)
		if dtex is Texture2D:
			_cache[res_path] = dtex
			return dtex
	return null
