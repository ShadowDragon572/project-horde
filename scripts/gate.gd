extends Interactable

class_name Gate

@export var cost: int = 500
@export var display_name: String = "Gate"

@onready var collision_shape_3d: CollisionShape3D = %CollisionShape3D
@onready var csg_box_3d: CSGBox3D = $CSGBox3D
@onready var gate_open_sound: AudioStreamPlayer3D = %GateOpenSound

func get_prompt() -> String:
	var display: String = "%s - %d souls" % [display_name, cost]
	return display
	
func interact(player : Player) -> void:
	if player.spend_souls(cost):
		can_interact = false
		
		collision_shape_3d.set_deferred("disabled", true)
		gate_open_sound.play()
		var dissapear_tween = create_tween()
		dissapear_tween.tween_property(csg_box_3d.material, "shader_parameter/dissolve_amount", 1.0, 2).set_ease(Tween.EASE_IN)
		await dissapear_tween.finished
		await gate_open_sound.finished

		queue_free()
	else:
		print("Not Enough Souls")
