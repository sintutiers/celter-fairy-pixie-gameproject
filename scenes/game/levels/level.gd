extends Node

@warning_ignore("unused_signal")
signal level_lost
@warning_ignore("unused_signal")
signal level_won(level_path : String)
@warning_ignore("unused_signal")
signal level_changed(level_path : String)

## Optional path to the next level if using an open world level system.
@export_file("*.tscn") var next_level_path : String
## Off = something else in level decides what sanity 0 does, see [SanityZeroRule].
@export var loses_on_sanity_zero : bool = true

var level_state : LevelState

## Wins the level. Connect any signal to it in the level scene, such as
## [signal InteractableThing.finished]. Goes to [member next_level_path], or when empty
## to the next level in the level manager's list.
func win(_by: PlayerApi = null) -> void:
	level_won.emit(next_level_path)

## Goes straight to [param level_path], ∅ won screen. For doors between levels:
## connect [signal InteractableThing.finished] w/ path as bind + unbinds 1.
## Run from editor = ∅ level manager ∴ changes scene itself.
func change_level_to(level_path : String) -> void:
	if level_changed.get_connections().is_empty():
		get_tree().change_scene_to_file(level_path)
		return
	level_changed.emit(level_path)

## End credits. For ending doors: connect [signal InteractableThing.finished].
## [param blocking_fact] set in save = door stays shut, ∅ ending.
func end_game(by: PlayerApi, blocking_fact: String = "") -> void:
	if not blocking_fact.is_empty() and by.get_fact(blocking_fact):
		return
	SceneLoader.load_scene(MaaacksGameTemplate.get_ending_scene_path())

func open_tutorials() -> void:
	%TutorialManager.open_tutorials()
	if level_state:
		level_state.tutorial_read = true
		GameState.save()

# not in _ready: swapped entities must exist before any _ready looks them up
func _enter_tree() -> void:
	PlaceholderResolver.resolve_placeholders(self)

func _ready() -> void:
	# Null without a game state, e.g. when the level is run straight from the editor.
	level_state = GameState.get_or_create_level_state(scene_file_path)
	if level_state and not level_state.tutorial_read:
		open_tutorials()
	# Placeholder rule until the FDD decides what sanity 0 does: the level is lost.
	# A player placed in the level scene is ready before this runs.
	var player: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	if loses_on_sanity_zero and player and player.sanity:
		player.sanity.depleted.connect(level_lost.emit)

func _on_tutorial_button_pressed() -> void:
	open_tutorials()
