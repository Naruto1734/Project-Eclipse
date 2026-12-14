class_name MenuKiosk
extends Area3D

## Interaction terminal that opens a specific HUD tab.
## Used in District_1_Ruins for skills, pet gear and the ad-free Custom Store.

var menu_tab: int = 0
var prompt_text: String = "Open menu"
var unique_id: String = ""

func configure(tab_index: int, label: String, kiosk_id: String = "") -> void:
	menu_tab = clampi(tab_index, 0, 4)
	prompt_text = label
	unique_id = kiosk_id

func _ready() -> void:
	monitoring = true
	monitorable = true
	add_to_group("interactable")

	var body := StaticBody3D.new()
	body.name = "KioskBody"
	add_child(body)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.1, 1.8, 0.5)
	var collision := CollisionShape3D.new()
	collision.name = "Shape"
	collision.shape = shape
	body.add_child(collision)

	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 1.7, 0.35)
	mesh.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.14, 0.2)
	material.metallic = 0.45
	material.roughness = 0.5
	material.emission_enabled = true
	material.emission = Color(0.25, 0.08, 0.65)
	material.emission_energy_multiplier = 0.35
	mesh.material_override = material
	mesh.position.y = 0.85
	add_child(mesh)

	var screen := MeshInstance3D.new()
	screen.name = "Screen"
	var plane := BoxMesh.new()
	plane.size = Vector3(0.72, 0.5, 0.04)
	screen.mesh = plane
	var screen_material := StandardMaterial3D.new()
	screen_material.albedo_color = Color(0.22, 0.05, 0.45)
	screen_material.emission_enabled = true
	screen_material.emission = Color(0.55, 0.25, 1.0)
	screen_material.emission_energy_multiplier = 1.2
	screen.material_override = screen_material
	screen.position = Vector3(0.0, 1.15, -0.2)
	add_child(screen)

func get_prompt(_player: Node) -> String:
	return prompt_text

func interact(_player: Node) -> void:
	AudioManager.play("ui_tap")
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("open_menu"):
		hud.call("open_menu", menu_tab)
		return
	UIManager.notify(self, "Menu unavailable in this context.")
