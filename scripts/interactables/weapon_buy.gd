@tool
extends Interactable

class_name WeaponBuy

@export var weapon: WeaponData: set = _set_weapon
@export var cost: int = 500

@onready var weapon_holder: Marker3D = %WeaponHolder

var display_model: Node3D

func _set_weapon(value: WeaponData) -> void:
	weapon = value
	if not is_node_ready(): return
	_show_weapon()

func _show_weapon():
	if display_model:
			display_model.queue_free()
	
	if weapon and weapon.viewmodel != null:
		display_model = weapon.viewmodel.instantiate()
		weapon_holder.add_child(display_model)
	
	
func _ready() -> void:
	_show_weapon()

func get_prompt() -> String:
	if weapon == null: # Makes sure if pedastal isn't set up, doesn't crash
		return ""
		
	var display: String = "%s - %d souls" % [weapon.display_name, cost]
	if not weapon.two_handed:
		display += " [F] Left hand"
	return display


func interact(player : Player) -> void:
	_buy(player, Hand.Slot.RIGHT)
func interact_alt(player : Player) -> void:
	_buy(player, Hand.Slot.LEFT)
	
func _buy(player : Player, side : Hand.Slot):
		if weapon == null: return
	
		if player.spend_souls(cost):
			var stances := player.stance_manager
			var weapon_copy := stances.add_weapon(weapon)
			stances.assign(stances.active, side, weapon_copy)
			stances.apply_active()
		else:
			print("Not Enough Souls")
	
