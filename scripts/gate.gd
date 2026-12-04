@tool
extends Interactable

class_name Gate

@export var door_id: StringName
@export var connects: Array[StringName]
@export var cost: int = 500
@export var display_name: String = "Gate"
@export var size: Vector3 = Vector3(10, 8, 1): set = _set_size


@onready var collision_shape_3d: CollisionShape3D = %CollisionShape3D
@onready var csg_box_3d: CSGBox3D = $CSGBox3D
@onready var gate_open_sound: AudioStreamPlayer3D = %GateOpenSound
@onready var omni_light_3d: OmniLight3D = %OmniLight3D

func _apply_size(value: Vector3):
	collision_shape_3d.shape.size = value
	csg_box_3d.size = value
	csg_box_3d.material.set_shader_parameter("front_extent", value.y / 2.0)
	

func _set_size(value: Vector3) -> void:
	size = value
	if not is_node_ready():
		return
	_apply_size(value)

# Gates are grouped outside NavRegion, during runtime add a box where in place of it to block enemies
func add_nav_blocker(data: NavigationMeshSourceGeometryData3D):
	if can_interact == false: return
	var box := BoxMesh.new()
	box.size = size
	data.add_mesh(box, csg_box_3d.global_transform)
	
func _ready() -> void:
	_apply_size(size)
	if Engine.is_editor_hint(): return
	Areas.door_opened.connect(_on_door_unlocked)
	add_to_group("gates")

func get_prompt() -> String:
	var display: String = "%s - %d souls" % [display_name, cost]
	return display

func _on_door_unlocked(opened_id: StringName):
	if opened_id == door_id:
		open()

func open():
	can_interact = false
	# Enemies can start pathing as soon as gate is not interactable
	get_tree().call_group("nav_region", "rebake") 
	
	collision_shape_3d.set_deferred("disabled", true)
	gate_open_sound.play()
	var dissapear_tween = create_tween()
	dissapear_tween.tween_property(csg_box_3d.material, "shader_parameter/dissolve_amount", 1.0, 2).set_ease(Tween.EASE_IN)
	var light_tween = create_tween()
	light_tween.tween_property(omni_light_3d, "light_energy", 0, 2).set_ease(Tween.EASE_IN)
	await dissapear_tween.finished
	await gate_open_sound.finished

	queue_free()

func interact(player : Player) -> void:
	if player.spend_souls(cost):
		Areas.open_door(door_id, connects)
	else:
		print("Not Enough Souls")
