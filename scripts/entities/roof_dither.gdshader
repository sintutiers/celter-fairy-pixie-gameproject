// SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
// SPDX-License-Identifier: EUPL-1.2
// roof you look through in 4x4 Bayer dots, set by RoofZone
// most dots gone around line from camera to player, roof stays readable farther away
// discard, not ALPHA ∴ stays opaque: ∅ sorting issues + still casts shadow
shader_type spatial;

uniform vec3 albedo : source_color = vec3(1.0);
// 0 = solid, 1 = see through
uniform float roof_fade : hint_range(0.0, 1.0) = 0.0;
// part of dots gone, near line to player / everywhere else
uniform float hole_near : hint_range(0.0, 1.0) = 0.85;
uniform float hole_far : hint_range(0.0, 1.0) = 0.4;
// meters from line to player
uniform float hole_radius = 3.0;
// screen pixels per dot
uniform float dot_pixels = 3.0;
uniform vec3 player_position;
// while roof dissolves ∴ room under it stays dark
uniform bool keeps_shadow = true;

const float BAYER_4X4[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

varying vec3 world_position;


void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}


void fragment() {
	ALBEDO = albedo;
	if (!(keeps_shadow && IN_SHADOW_PASS)) {
		vec3 to_player = player_position - CAMERA_POSITION_WORLD;
		vec3 to_roof = world_position - CAMERA_POSITION_WORLD;
		float along_line = clamp(dot(to_roof, to_player) / max(dot(to_player, to_player), 0.001), 0.0, 1.0);
		float line_distance = distance(to_roof, to_player * along_line);
		float hole = mix(hole_near, hole_far, smoothstep(hole_radius * 0.3, hole_radius, line_distance));
		ivec2 dot_cell = ivec2(FRAGCOORD.xy / dot_pixels) % 4;
		if (roof_fade * hole > (BAYER_4X4[dot_cell.x + dot_cell.y * 4] + 0.5) / 16.0) {
			discard;
		}
	}
}
