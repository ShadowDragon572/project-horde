extends Control

var _player : Player

@onready var soul_label: Label = %SoulLabel

var first_sync_done = false

var label_tween : Tween

func _on_souls_changed(amount: int) -> void:
	soul_label.text = "Souls: %d" % amount
	
	if first_sync_done == false: return # First time loading shouldn't do pop animation
	soul_label.pivot_offset = soul_label.size / 2.0 # Set pivot to the center to grow from center
	if label_tween:
		label_tween.kill()
	label_tween = create_tween()
	label_tween.tween_property(soul_label, "scale", Vector2(1.2, 1.2), 0.08)
	label_tween.tween_property(soul_label, "scale", Vector2(1, 1), 0.15)
	

func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player")
	if _player == null: return
	_player.souls_changed.connect(_on_souls_changed)
	_on_souls_changed(_player.souls)
	first_sync_done = true
