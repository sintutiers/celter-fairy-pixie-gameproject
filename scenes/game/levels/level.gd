extends Node

@warning_ignore("unused_signal")
signal level_lost
@warning_ignore("unused_signal")
signal level_won(level_path : String)
@warning_ignore("unused_signal")
signal level_changed(level_path : String)

## Optional path to the next level if using an open world level system.
@export_file("*.tscn") var next_level_path : String
## Winning goes straight to next_level_path, ∅ won screen.
@export var skips_won_screen : bool = false
## Off = something else in level decides what sanity 0 does, see [SanityZeroRule].
@export var loses_on_sanity_zero : bool = true
## Set = level won, e.g. [member InteractableThing.finished_fact] of last chest. ∅ = none.
@export var win_fact : String = ""
## Fact > fact that blocks it (∅ = never). Set = end credits, e.g. finished_fact of door.
@export var end_facts : Dictionary[String, String] = {}

## Cutscene player spawns in: starts black, tutorials wait until it finished. ∅ = none.
@export var intro : InteractableThing

var level_state : LevelState

## Wins the level. Connect any signal to it in the level scene, such as
## [signal InteractableThing.finished]. Goes to [member next_level_path], or when empty
## to the next level in the level manager's list.
func win(_by: PlayerApi = null) -> void:
	if skips_won_screen:
		change_level_to(next_level_path)
		return
	level_won.emit(next_level_path)

## Goes straight to [param level_path], ∅ won screen. For doors between levels:
## connect [signal InteractableThing.finished] w/ path as bind + unbinds 1.
## Run from editor = ∅ level manager ∴ changes scene itself.
func change_level_to(level_path : String) -> void:
	if level_changed.get_connections().is_empty():
		get_tree().change_scene_to_file(ModLoader.get_level_path(level_path))
		return
	level_changed.emit(level_path)

## End credits, see end_facts. blocking_fact set in save = door stays shut, ∅ ending.
func end_game(blocking_fact: String = "") -> void:
	if not blocking_fact.is_empty() and GameState.get_fact(blocking_fact):
		return
	SceneLoader.load_scene(MaaacksGameTemplate.get_ending_scene_path())

func open_tutorials() -> void:
	%TutorialManager.open_tutorials()
	if level_state:
		level_state.tutorial_read = true
		GameState.save()

# not in _ready: swapped + mod spawned entities must exist before any _ready looks them up
func _enter_tree() -> void:
	PlaceholderResolver.resolve_placeholders(self)
	ModLoader.spawn_level_additions(self)

func _ready() -> void:
	# Null without a game state, e.g. when the level is run straight from the editor.
	level_state = GameState.get_or_create_level_state(scene_file_path)
	# freed = played in earlier visit
	var plays_intro : bool = intro and intro.enabled and not intro.is_queued_for_deletion()
	if level_state and not level_state.tutorial_read:
		if plays_intro:
			intro.finished.connect(open_tutorials.unbind(1), CONNECT_ONE_SHOT)
		else:
			open_tutorials()
	# Placeholder rule until the FDD decides what sanity 0 does: the level is lost.
	# A player placed in the level scene is ready before this runs.
	var player: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	if loses_on_sanity_zero and player and player.sanity:
		player.sanity.depleted.connect(level_lost.emit)
	# else level shows for few frames before intro starts
	if plays_intro and player and player.stage:
		player.stage.fade_out(0.0)
	GameState.events.fact_changed.connect(_on_fact_changed)

# facts, not signals from chest/door ∴ those can be placeholders/replaced by mods
func _on_fact_changed(key: String, _value: Variant) -> void:
	if key == win_fact:
		win()
	elif end_facts.has(key):
		end_game(end_facts[key])

func _on_tutorial_button_pressed() -> void:
	open_tutorials()
