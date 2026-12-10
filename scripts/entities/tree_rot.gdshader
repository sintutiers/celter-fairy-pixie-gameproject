// SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
// SPDX-License-Identifier: EUPL-1.2
// Rot that climbs from roots up: eats holes w/ glowing edges below ragged front, set by TreeRot.
// color only, no textures. 1 material /part, rot_line /mesh instance ∴ whole tree shares 1 front.
// cull_disabled ∴ inside of part shows through holes
shader_type spatial;
render_mode cull_disabled;

uniform vec4 albedo : source_color = vec4(0.2, 0.17, 0.13, 1.0);
// bark around holes darkens to this
uniform vec4 rot_color : source_color = vec4(0.05, 0.045, 0.04, 1.0);
uniform vec4 edge_color : source_color = vec4(0.45, 0.5, 0.08, 1.0);
uniform float edge_emission : hint_range(0.0, 10.0) = 2.0;
// width of glowing rim around holes, in noise units
uniform float edge_thickness : hint_range(0.0, 0.3) = 0.06;
// share of fully rotten surface that is hole
uniform float hole_amount : hint_range(0.0, 1.0) = 0.55;
// holes /metre, higher = smaller holes
uniform float hole_scale = 2.2;
// rot patches /metre, shapes front
uniform float noise_scale = 1.4;
// how far tongues of rot reach above/below front, in metres
uniform float front_raggedness = 1.2;
// rot front height in world space, metres. below = rotten. default = healthy
instance uniform float rot_line = -1000.0;

varying vec3 world_position;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

// 0-1, smooth between lattice points
float value_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(cell), hash(cell + vec3(1, 0, 0)), f.x), mix(hash(cell + vec3(0, 1, 0)), hash(cell + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(cell + vec3(0, 0, 1)), hash(cell + vec3(1, 0, 1)), f.x), mix(hash(cell + vec3(0, 1, 1)), hash(cell + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float patches = value_noise(world_position * noise_scale);
	float rotten = smoothstep(0.0, 0.4, rot_line - world_position.y + (patches - 0.5) * 2.0 * front_raggedness);
	// 2 octaves ∴ hole edges are ragged, not round blobs
	float hole_noise = 0.65 * value_noise(world_position * hole_scale) + 0.35 * value_noise(world_position * hole_scale * 2.7);
	float hole_threshold = rotten * hole_amount;
	// healthy = threshold 0 ∴ no rim there
	float edge = (1.0 - step(hole_threshold + edge_thickness, hole_noise)) * step(0.01, hole_threshold);
	ALBEDO = mix(mix(albedo.rgb, rot_color.rgb, rotten * 0.7), edge_color.rgb, edge);
	EMISSION = edge_color.rgb * edge * edge_emission;
	// rot is wet ∴ shinier
	ROUGHNESS = mix(0.9, 0.4, rotten);
	ALPHA = step(hole_threshold, hole_noise);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
