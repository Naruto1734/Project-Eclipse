extends Node

## Configurable asset/audio pack loader.
##
## Reads assets/packs/pack_config.json by default. A device or store build can
## override the list by writing user://eclipse_asset_packs.json with the same
## schema. Generated banks use the PEAB1 container:
##   bytes 0..4   "PEAB1"
##   bytes 5..8   little-endian header length
##   bytes 8..N   UTF-8 JSON header
##   bytes N..    payload (pcm16le for audio, rgba8 for texture masters)
##
## The loader only inspects headers and sizes; it never reads a full 100 MB
## bank into memory during normal play.

const CONFIG_PATH: String = "res://assets/packs/pack_config.json"
const USER_CONFIG_PATH: String = "user://eclipse_asset_packs.json"
const MAGIC: String = "PEAB1"

var _config: Dictionary = {}
var _info_cache: Dictionary = {}

func _ready() -> void:
	load_config()

func load_config() -> Dictionary:
	var path: String = USER_CONFIG_PATH if FileAccess.file_exists(USER_CONFIG_PATH) else CONFIG_PATH
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("AssetPackLoader: cannot read %s; banks will use manifest fallbacks" % path)
		_config = {"packs": [], "minimum_total_bytes": 0}
		return _config
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		_config = parsed as Dictionary
	else:
		push_warning("AssetPackLoader: invalid JSON in %s" % path)
		_config = {"packs": [], "minimum_total_bytes": 0}
	_info_cache.clear()
	return _config


func get_packs(tier: String = "", kind: String = "") -> Array:
	var packs: Variant = _config.get("packs", [])
	if not (packs is Array):
		return []
	var result: Array = []
	for entry in (packs as Array):
		if not (entry is Dictionary):
			continue
		var data: Dictionary = entry as Dictionary
		var pack_tier: String = String(data.get("tier", "all"))
		if tier != "" and pack_tier != "all" and pack_tier != tier:
			continue
		if kind != "" and String(data.get("kind", "")) != kind:
			continue
		result.append(data.duplicate(true))
	return result


func is_pack_available(path: String) -> bool:
	var info: Dictionary = get_pack_info(path)
	return bool(info.get("exists", false)) and bool(info.get("valid", false))


func get_pack_info(path: String) -> Dictionary:
	if path == "":
		return {}
	if _info_cache.has(path):
		return _info_cache[path]
	var info: Dictionary = {"path": path, "exists": false, "valid": false, "size": 0}
	if not FileAccess.file_exists(path):
		_info_cache[path] = info
		return info
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		_info_cache[path] = info
		return info
	info["exists"] = true
	info["size"] = int(file.get_length())
	if info["size"] >= 9:
		var magic: String = file.get_buffer(5).get_string_from_ascii()
		info["valid"] = magic == MAGIC
		var header_size: int = file.get_32()
		if magic == MAGIC and header_size > 0 and header_size < (1024 * 1024):
			var parsed: Variant = JSON.parse_string(file.get_buffer(header_size).get_string_from_utf8())
			if parsed is Dictionary:
				var header: Dictionary = parsed as Dictionary
				info["name"] = String(header.get("name", ""))
				info["tier"] = String(header.get("tier", ""))
				info["kind"] = String(header.get("kind", ""))
				info["slot"] = String(header.get("slot", ""))
				info["content"] = String(header.get("content", ""))
				info["payload_bytes"] = int(header.get("payload_bytes", 0))
	file.close()
	_info_cache[path] = info
	return info


func get_audio_pack_paths(zone_id: String = "") -> Array:
	var paths: Array = []
	for entry in get_packs("all", "audio"):
		if entry is Dictionary:
			var data: Dictionary = entry as Dictionary
			if zone_id == "" or String(data.get("slot", "")) == zone_id:
				paths.append(String(data.get("path", "")))
	return paths


func report() -> Dictionary:
	var total: int = 0
	var available: int = 0
	var valid: int = 0
	var details: Array = []
	for entry in get_packs():
		if entry is Dictionary:
			var data: Dictionary = entry as Dictionary
			var path: String = String(data.get("path", ""))
			var info: Dictionary = get_pack_info(path)
			var size: int = int(info.get("size", 0))
			total += size
			if bool(info.get("exists", false)):
				available += 1
			if bool(info.get("valid", false)):
				valid += 1
			details.append({
				"path": path,
				"tier": String(data.get("tier", "")),
				"kind": String(data.get("kind", "")),
				"bytes": size,
				"valid": bool(info.get("valid", false)),
			})
	var minimum: int = int(_config.get("minimum_total_bytes", 0))
	return {
		"count": details.size(),
		"available": available,
		"valid": valid,
		"total_bytes": total,
		"minimum_total_bytes": minimum,
		"minimum_met": minimum <= 0 or total >= minimum,
		"packs": details,
	}
