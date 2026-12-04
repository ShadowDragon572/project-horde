extends Node

signal area_unlocked(area_id)
signal door_opened(door_id)

var unlocked_areas: Array[StringName] = [&"spawn"]
var unlocked_doors: Array[StringName] = []

func is_unlocked(area_id: StringName) -> bool:
	return area_id in unlocked_areas # Returns true or false directly if area_id is in the array
	
func unlock_area(area_id: StringName):
	if area_id in unlocked_areas:
		return
	
	unlocked_areas.append(area_id)
	area_unlocked.emit(area_id)

# When player interacts and purchases door
func open_door(door_id: StringName, areas: Array[StringName]):
	# Return if door was already checked
	if door_id in unlocked_doors: return
		
	unlocked_doors.append(door_id)
	door_opened.emit(door_id)
	
	for area in areas:
		unlock_area(area)
