// SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
// SPDX-License-Identifier: EUPL-1.2
// Rot that climbs from roots up: black wet bark w/ glowing ooze in cracks below ragged front, set by TreeRot.
// color only, no textures. 1 material /part, rot_line /mesh instance ∴ whole tree shares 1 front.
shader_type spatial;

uniform vec4 albedo : source_color = vec4(0.2, 0.17, 0.13, 1.0);
uniform vec4 rot_color : source_color = vec4(0.05, 0.045, 0.04, 1.0);
// in cracks of rot, glows a bit
uniform vec4 ooze_color : source_color = vec4(0.32, 0.36, 0.06, 1.0);
// Rot patches /metre.
uniform float noise_scale = 1.4;
// How far tongues of rot reach above/below front, in metres.
uniform float front_raggedness = 1.2;
// Rot front height in world space, metres. Below = rotten. Default = healthy.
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
	float cracks = smoothstep(0.66, 0.74, value_noise(world_position * noise_scale * 3.5)) * rotten;
	ALBEDO = mix(mix(albedo.rgb, rot_color.rgb, rotten), ooze_color.rgb, cracks);
	EMISSION = ooze_color.rgb * cracks * 0.8;
	// rot is wet ∴ shinier
	ROUGHNESS = mix(0.9, 0.3, rotten);
}
