# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Sanity of local player as bar, colored /zone. HUD widget, works alone.
## Shows always/only when low/never as Sanity Bar option says, see [GameSettings].
## Jolts on hit ([signal SanityComponent.damaged]) w/ meter jolt numbers of player
## [ThreatFeedbackProfile], ∅ profile/jolt off = ∅ jolt.
class_name SanityMeter
extends ProgressBar

## When bar shows, GDD HUD question: always, only at/below low_zone/never (world only).
## Values are saved in options ∴ dont reorder.
enum ShownWhen { ALWAYS, LOW, NEVER }

## Fill color /[member SanityComponent.zone], 0 = lowest. Needs [member SanityComponent.thresholds] size + 1 entries.
@export var zone_colors: PackedColorArray = PackedColorArray([
	Color(0.55, 0.05, 0.12),
	Color(0.7, 0.35, 0.2),
	Color(0.7, 0.68, 0.5),
	Color(0.8, 0.86, 0.92),
])
## Recolored by zone. Own copy /instance, see resource_local_to_scene in scene.
@export var fill_style: StyleBoxFlat
## Highest zone bar shows in w/ [constant ShownWhen.LOW].
@export var low_zone: int = 1

var _zone: int = 0
# false = wrong zone_colors size, bar keeps scene color
var _has_zone_colors: bool = false
var _shown_when: ShownWhen = ShownWhen.ALWAYS
var _profile: ThreatFeedbackProfile
var _jolt_tween: Tween


func _ready() -> void:
	var api: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	if not api or not api.sanity:
		Log.error("%s: no player with SanityComponent in scene" % name)
		hide()
		return
	_has_zone_colors = api.sanity.has_one_value_per_zone(zone_colors.size(), self, "zone_colors")
	api.sanity.changed.connect(_on_sanity_changed)
	api.sanity.zone_changed.connect(_on_sanity_zone_changed)
	api.sanity.damaged.connect(_on_sanity_damaged)
	var feedback: ThreatFeedbackComponent = Component.find_local_player_component(get_tree(), ThreatFeedbackComponent) as ThreatFeedbackComponent
	_profile = feedback.profile if feedback else null
	# player ready before this already sent its load signal
	_on_sanity_changed(api.sanity.value, api.sanity.get_current_sanity_ratio())
	_shown_when = GameSettings.get_sanity_bar_shown_when()
	_on_sanity_zone_changed(api.sanity.zone)


# options only change in pause menu ∴ read again on unpause
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_shown_when = GameSettings.get_sanity_bar_shown_when()
		_update_bar_visibility()


func _update_bar_visibility() -> void:
	visible = _shown_when == ShownWhen.ALWAYS or (_shown_when == ShownWhen.LOW and _zone <= low_zone)


func _on_sanity_changed(_value: float, sanity_ratio: float) -> void:
	value = sanity_ratio


# shakes sideways + tints, container puts bar back on next sort ∴ ends w/ queue_sort
func _on_sanity_damaged(amount: float) -> void:
	if not _profile or not _profile.meter_jolt_enabled:
		return
	var reach: float = _profile.meter_jolt_distance * _profile.get_damage_strength(amount)
	var rest: float = position.x
	if _jolt_tween:
		_jolt_tween.kill()
	_jolt_tween = create_tween()
	_jolt_tween.set_parallel(true)
	modulate = _profile.meter_jolt_color
	_jolt_tween.tween_property(self, ^"modulate", Color.WHITE, _profile.meter_jolt_time)
	var shakes: PackedFloat32Array = PackedFloat32Array([1.0, -0.7, 0.4, -0.2, 0.0])
	var step_time: float = _profile.meter_jolt_time / shakes.size()
	for index: int in shakes.size():
		_jolt_tween.tween_property(self, ^"position:x", rest + reach * shakes[index], step_time).set_delay(step_time * index)
	_jolt_tween.chain().tween_callback(_end_damage_jolt)


func _end_damage_jolt() -> void:
	var container: Container = get_parent() as Container
	if container:
		container.queue_sort()


func _on_sanity_zone_changed(zone: int) -> void:
	_zone = zone
	_update_bar_visibility()
	if not _has_zone_colors or not fill_style:
		return
	fill_style.bg_color = zone_colors[zone]
