extends SceneTree

## Headless validation for the wired asset layer.
## Run: godot --headless --path . --script res://tools/smoke_asset_wiring.gd

const ZONES: Array[String] = [
	"Subway_SafeHouse",
	"Ashfall_Outskirts",
	"District_1_Ruins",
	"Lab_Checkpoint_Arena",
]

var _errors: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var manifest: Node = root.get_node_or_null("AssetManifest")
	var loader: Node = root.get_node_or_null("AssetPackLoader")
	var bank: Node = root.get_node_or_null("MaterialPresetBank")
	if manifest == null or loader == null or bank == null:
		_errors.append("missing asset autoload")
		_finish()
		return

	var audio_db: Node = root.get_node_or_null("AudioDatabase")
	if audio_db == null:
		_errors.append("missing AudioDatabase autoload")
	else:
		var cues: Array = audio_db.call("get_all_cues")
		print("audio cues: ", cues.size())
		if cues.size() < 130:
			_errors.append("expected 130+ audio cues, got %d" % cues.size())

	var manifest_report: Dictionary = manifest.call("report")
	print("manifest: ", manifest_report)
	var loader_report: Dictionary = loader.call("report")
	print("packs: ", loader_report.get("count"), " configured; total bytes ", loader_report.get("total_bytes"))
	if int(loader_report.get("count", 0)) != 8:
		_errors.append("expected 8 configured packs")

	var graphics: Node = root.get_node_or_null("GraphicsSettingsManager")
	if graphics == null:
		_errors.append("missing GraphicsSettingsManager autoload")
	else:
		for preset_index in [0, 2, 1]:
			graphics.call("apply_preset", preset_index)
			var expected_tier: String = manifest.call("tier_name", preset_index)
			var actual_tier: String = manifest.call("current_tier")
			var material_tier: String = String(bank.call("report").get("tier", ""))
			print("preset ", preset_index, ": ", actual_tier, " / ", material_tier)
			if actual_tier != expected_tier or material_tier != expected_tier:
				_errors.append("tier mismatch for preset %d" % preset_index)

	var router: Node = root.get_node_or_null("ZoneRouter")
	if router == null:
		_errors.append("missing ZoneRouter autoload")
		_finish()
		return

	for zone in ZONES:
		router.call("goto_zone", zone)
		await _wait_frames(4)
		var zone_node: Node = router.get("current_zone_node") as Node
		if zone_node == null:
			_errors.append("zone did not load: %s" % zone)
			continue
		var wired: Node = zone_node.get_node_or_null("WiredAssetSlot_%s" % zone)
		if wired == null:
			_errors.append("missing wired asset slot: %s" % zone)
		var pack_path: Variant = zone_node.get_meta("audio_pack_path", "")
		if String(pack_path) == "":
			_errors.append("missing zone audio pack: %s" % zone)
		var material_report: Dictionary = bank.call("report")
		print("zone %s: tier=%s slots=%d" % [zone, material_report.get("tier", "?"), material_report.get("slots_in_scene", 0)])
		if int(material_report.get("slots_in_scene", 0)) <= 0:
			_errors.append("no wired material slots in %s" % zone)

	_finish()


func _wait_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _finish() -> void:
	if _errors.is_empty():
		print("SMOKE OK")
		quit(0)
	else:
		for message in _errors:
			push_error(message)
		quit(1)
