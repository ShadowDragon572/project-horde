## Wires the HUD pieces that need the player's hands and loadout.
## Attach to the CanvasLayer in main.tscn.
extends CanvasLayer

# % unique names keep working even if these nodes get moved into a container later.
@onready var left_panel = %HandPanel
@onready var right_panel = %HandPanel2
@onready var pause_menu = %PauseMenu
@onready var health_hud = $HealthHUD
@onready var upgrade_menu = $UpgradeMenu

func _ready() -> void:
	# The player lives in main_level.tscn, so find it by group instead of an export.
	var player : Player = get_tree().get_first_node_in_group("player")
	if player == null:
		push_error("HUD: no node in group 'player'")
		return
		# Wait for the player if it isn't ready yet, so its hands are set up.
	if not player.is_node_ready():
		await player.ready

	left_panel.bind(player.hand_left, player.loadout)
	right_panel.bind(player.hand_right, player.loadout)
	pause_menu.opened.connect(_set_hud_hidden.bind(true, pause_menu))
	pause_menu.closed.connect(_set_hud_hidden.bind(false, pause_menu))
	upgrade_menu.opened.connect(_set_hud_hidden.bind(true, upgrade_menu))
	upgrade_menu.closed.connect(_set_hud_hidden.bind(false, upgrade_menu))
	# On death only the death screen stays (it lives in HealthHUD): no crosshair or ammo behind it.
	player.died.connect(_set_hud_hidden.bind(true, health_hud))


## Fades every other HUD piece out while a full-screen menu (`keep`) is open, so nothing shows through it.
## This uses modulate instead of visible on purpose: the left hand panel hides itself
## while a two-handed weapon is held, and turning modulate back to white can't undo that choice.
func _set_hud_hidden(hidden: bool, keep: CanvasItem) -> void:
	for child in get_children():
		if child != keep and child is CanvasItem:
			child.modulate.a = 0.0 if hidden else 1.0
