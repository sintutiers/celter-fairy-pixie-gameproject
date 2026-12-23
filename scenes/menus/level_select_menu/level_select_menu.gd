extends Control

## Lists levels as buttons. Pressing one makes it the checkpoint level in GameState
## and emits a signal. The main menu node will trigger a load action from that signal.

signal level_selected

@onready var level_buttons_container: VBoxContainer = %LevelButtonsContainer
@onready var scene_lister: SceneLister = $SceneLister

func _ready() -> void:
	add_levels_to_container()
	
## Adds a button for each level, with a cleaned up file name as text
func add_levels_to_container() -> void:
	# temporary for dev: every level of every loaded mod, player version: only reached ones (GameState.level_states)
	for level_id: String in ModLoader.get_content_ids(ModLoader.LEVEL_KIND):
		var file_path: String = ModLoader.get_content_path(ModLoader.LEVEL_KIND, level_id)
		var file_name : String = file_path.get_file()  # e.g., "level_1.tscn"
		file_name = file_name.trim_suffix(".tscn")  # Remove the ".tscn" extension
		file_name = file_name.replace("_", " ")  # Replace underscores with spaces
		file_name = file_name.capitalize()  # Convert to proper case
		var level_button := Button.new()
		level_button.text = file_name
		level_button.pressed.connect(_on_level_button_pressed.bind(file_path))
		level_buttons_container.add_child(level_button)

func _on_level_button_pressed(level_path: String) -> void:
	GameState.set_checkpoint_level_path(level_path)
	level_selected.emit()
