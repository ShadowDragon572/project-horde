@tool
extends StaticBody3D
class_name Interactable

var can_interact: bool = true

func get_prompt() -> String:
	return ""
	
func interact(player) -> void:
	pass
