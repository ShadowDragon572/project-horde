extends Control

var _player : Player

@onready var interact_label: Label = %InteractLabel

func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player")
	if _player:
		_player.interact_target_changed.connect(_on_interact_target_changed)
	hide()

func _on_interact_target_changed(target : Interactable) -> void:
	if target != null:
		interact_label.text = "[%s] %s" % [UIKit.key_text("interact"), target.get_prompt()]
		show()
	else:
		hide()
