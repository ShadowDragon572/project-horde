extends Node
class_name Loadout

signal changed(two_handed: bool)

@export var starting_left: WeaponData
@export var starting_right: WeaponData

var _left : Hand
var _right : Hand

func setup(left_hand, right_hand):
	_left = left_hand
	_right = right_hand
	
	equip(_left.side, starting_left)
	equip(_right.side, starting_right)
	
func equip(side: Hand.Slot, base: WeaponData):
	if base == null:
		return null
	var copy := base.duplicate() as WeaponData
	
	if copy.two_handed: # Weapon we are equipping is two handed
		_right.equip(copy)
		_left.equip(null)
		_left.support(_right)
	else: # Weapon is one handed
		if is_two_handed():
			_right.equip(null)
			_left.support(null)
		
		if side == Hand.Slot.LEFT:
			_left.equip(copy)
		else:
			_right.equip(copy)
	changed.emit(is_two_handed())
	
func is_two_handed() -> bool:
	# Two Handed weapons only get equipped to the right hand
	# Check right hand first, to not error on checking two_handed on a null weapon
	return _right.weapon != null and _right.weapon.two_handed
