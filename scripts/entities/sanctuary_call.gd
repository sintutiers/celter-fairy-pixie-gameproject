# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Loud area that teaches where quiet is: once player walks in, sanctuary glows + pulses until player stands in it.
## Then this area is off for good ∴ walking back through it costs ∅. Set its drain w/ profile.
## ⚠ Only stays off after reload when sanctuary has persistent_id + first_entry_sanity above 0.
class_name SanctuaryCall
extends SanityArea

@export var sanctuary: SanityArea
## Glows in its own color.
@export var disc: CSGCylinder3D
## Lights things around sanctuary, energy set in level = brightest.
@export var light: OmniLight3D
## Shows how far loud area goes, gone once its quiet. ∅ = none.
@export var ground: Node3D
@export var glow_energy: float = 2.5
## Part of glow left between pulses.
@export_range(0.0, 1.0) var glow_low: float = 0.35
## Seconds, dark to bright.
@export var pulse_seconds: float = 0.7
## Seconds, once player is safe.
@export var fade_seconds: float = 1.5

var _material: StandardMaterial3D
var _light_energy: float
var _glow: float = 0.0
var _tween: Tween


func _ready() -> void:
	super()
	_material = disc.material.duplicate() as StandardMaterial3D if disc and disc.material else null
	if not sanctuary or not _material or not light:
		Log.error("%s: needs sanctuary, disc w/ StandardMaterial3D + light" % name)
		return
	_light_energy = light.light_energy
	_material.emission_enabled = true
	_material.emission = _material.albedo_color
	disc.material = _material
	_set_glow(0.0)
	if sanctuary.persistent_id != "" and GameState.get_placed_level_flag(sanctuary, sanctuary.get_entered_flag_key()):
		monitoring = false
		_hide_ground()
		return
	sanctuary.body_entered.connect(_on_sanctuary_entered)


func _on_player_entered(body: Node3D, api: PlayerApi) -> void:
	super(body, api)
	if _material and not _tween:
		_start_pulse()


func _on_sanctuary_entered(body: Node3D) -> void:
	if not body.get(&"api") is PlayerApi:
		return
	sanctuary.body_entered.disconnect(_on_sanctuary_entered)
	# off emits body_exited ∴ extra drain is taken back
	set_deferred(&"monitoring", false)
	_hide_ground()
	if _tween:
		_tween.kill()
		_tween = create_tween()
		_tween.tween_method(_set_glow, _glow, 0.0, fade_seconds)


func _hide_ground() -> void:
	if ground:
		ground.hide()


func _start_pulse() -> void:
	_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_set_glow, glow_low, 1.0, pulse_seconds)
	_tween.tween_method(_set_glow, 1.0, glow_low, pulse_seconds)


func _set_glow(glow: float) -> void:
	_glow = glow
	_material.emission_energy_multiplier = glow_energy * glow
	light.light_energy = _light_energy * glow
