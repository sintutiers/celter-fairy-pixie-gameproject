extends MainMenu
## Main menu extension that adds options.
## The scene adds a 'Continue' button if a game is in progress.

## Optional scene to open when the player clicks a 'Level Select' button.
@export var level_select_packed_scene: PackedScene
## If true, have the player confirm before starting a new game if a game is in progress.
@export var confirm_new_game : bool = true
## [ModsWindow] scene, opened on start when new mods were found.
@export var mods_packed_scene: PackedScene

@onready var continue_game_button = %ContinueGameButton
@onready var level_select_button = %LevelSelectButton
@onready var new_game_confirmation = %NewGameConfirmation

func load_game_scene() -> void:
	GameState.start_game()
	super.load_game_scene()

func new_game() -> void:
	if confirm_new_game and continue_game_button.visible:
		new_game_confirmation.show()
	else:
		GameState.reset()
		load_game_scene()

func _add_level_select_if_set() -> void: 
	if level_select_packed_scene == null: return
	# temporary dev button, player version: if GameState.get_levels_reached() <= 1: return
	if not OS.is_debug_build(): return
	level_select_button.show()

func _show_continue_if_set() -> void:
	if GameState.get_current_level_path().is_empty(): return
	continue_game_button.show()

func _ready() -> void:
	super._ready()
	_add_level_select_if_set()
	_show_continue_if_set()
	if not GeneralMods.find_new_mods().is_empty():
		_open_sub_menu(mods_packed_scene)

func _on_continue_game_button_pressed() -> void:
	GameState.continue_game()
	load_game_scene()

func _on_level_select_button_pressed() -> void:
	var window: PopupWindowSceneContainer = _open_sub_menu(level_select_packed_scene)
	window.instance.connect("level_selected", _on_level_selected.bind(window))

func _on_level_selected(window: PopupWindowSceneContainer) -> void:
	await window.close()
	# close resumes inside tree_entered of window, scene change in there crashes engine
	await get_tree().process_frame
	load_game_scene()

func _on_new_game_confirmation_confirmed() -> void:
	# popup moves back under menu deferred while closing, scene change before that = owner warning
	await get_tree().process_frame
	GameState.reset()
	load_game_scene()
