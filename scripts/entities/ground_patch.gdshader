// SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
// SPDX-License-Identifier: EUPL-1.2
// flat disc that looks like grown/stained ground: ragged edge + 2 mixed colors
// noise is in world space ∴ pattern stays put while patch shrinks
shader_type spatial;

uniform vec4 color : source_color = vec4(0.13, 0.3, 0.09, 1.0);
uniform vec4 patch_color : source_color = vec4(0.24, 0.36, 0.12, 1.0);
// how far edge is eaten inward, in metres. never outward ∴ on patch = really in area
uniform float raggedness : hint_range(0.0, 2.0) = 0.6;
// set to radius of disc mesh, in metres
instance uniform float patch_radius = 2.5;

varying vec3 world_position;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// 0-1, smooth between lattice points
float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x),
		f.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 ground = world_position.xz;
	float big = value_noise(ground * 0.9);
	float small = value_noise(ground * 7.0);
	float bite = (0.6 * big + 0.4 * small) * min(raggedness, patch_radius * 0.3);
	if (distance(ground, NODE_POSITION_WORLD.xz) > patch_radius - bite) {
		discard;
	}
	ALBEDO = mix(color.rgb, patch_color.rgb, smoothstep(0.3, 0.7, 0.65 * big + 0.35 * small));
	ROUGHNESS = 1.0;
}
