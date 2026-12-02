extends Interactable

class_name Gate

@export var cost: int = 500
@export var display_name: String = "Gate"

func get_prompt() -> String:
	var display: String = "%s - %d souls" % [display_name, cost]
	return display
	
func interact(player : Player) -> void:
	if player.spend_souls(cost):
		can_interact = false
		# Remember me: Add animation for when the gate gets bought
		queue_free()
	else:
		print("Not Enough Souls")
