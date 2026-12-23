// SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
// SPDX-License-Identifier: EUPL-1.2
// whole tree look on plain meshes: twisted bark, light that climbs through it, face, crown of holes
// rot climbs from roots up + puts light out: holes w/ glowing edges below ragged front, set by TreeRot
// 1 material /part, rot_line + rot /mesh instance ∴ whole tree shares 1 front
// cull_disabled ∴ inside of part shows through holes
shader_type spatial;
render_mode cull_disabled;

uniform vec4 albedo : source_color = vec4(0.2, 0.17, 0.13, 1.0);
// how dark cracks are, 0 = smooth
uniform float crack_depth : hint_range(0.0, 1.0) = 0.8;
// share that is open while healthy, for leaves
uniform float open_amount : hint_range(0.0, 1.0) = 0.0;
// metres
uniform float sway : hint_range(0.0, 1.0) = 0.0;

// in mesh space, metres. ∅ holes right above it, else tree floats
uniform float ground_height = -4.5;

group_uniforms magic;
uniform vec4 magic_color : source_color = vec4(0.5, 0.85, 0.68, 1.0);
// 0 = no veins
uniform float vein_emission : hint_range(0.0, 10.0) = 0.0;
uniform float vein_width : hint_range(0.0, 0.3) = 0.045;
// light inside, seen through holes
uniform float inside_emission : hint_range(0.0, 10.0) = 0.6;
// outline against dark
uniform float rim_emission : hint_range(0.0, 10.0) = 0.25;

group_uniforms face;
uniform bool has_face = false;
// between eyes + mouth, in mesh space, metres
uniform float face_height = -2.1;

group_uniforms rot;
// bark around holes darkens to this
uniform vec4 rot_color : source_color = vec4(0.05, 0.045, 0.04, 1.0);
uniform vec4 edge_color : source_color = vec4(0.45, 0.5, 0.08, 1.0);
uniform float edge_emission : hint_range(0.0, 10.0) = 2.0;
// rim around holes, in noise units
uniform float edge_thickness : hint_range(0.0, 0.3) = 0.06;
// share of fully rotten surface
uniform float hole_amount : hint_range(0.0, 1.0) = 0.55;
// /metre, higher = smaller holes
uniform float hole_scale = 2.2;
// < 1 = holes stretch down, for hanging leaves
uniform float hole_squash = 1.0;
// rot patches /metre
uniform float noise_scale = 1.4;
// how far rot reaches above/below front, in metres
uniform float front_raggedness = 1.2;
group_uniforms;

// front height in world space, metres. default = healthy
instance uniform float rot_line = -1000.0;
// 0 = healthy, 1 = dead ∴ all light is out
instance uniform float rot = 0.0;

varying vec3 world_position;
// mesh space ∴ pattern stays on bark while tree breathes + sways
varying vec3 bark_position;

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

// grain runs up + winds around trunk
vec3 twist(vec3 p) {
	float angle = p.y * 0.22;
	return vec3(p.x * cos(angle) - p.z * sin(angle), p.y, p.x * sin(angle) + p.z * cos(angle));
}

// distance to 2 square eyes + mouth, metres. p = x around front, y from face_height
float get_face_distance(vec2 p) {
	vec2 eye = abs(vec2(abs(p.x) - 0.4, p.y - 0.55)) - vec2(0.16, 0.12);
	vec2 mouth = abs(vec2(p.x, p.y + 0.5)) - vec2(0.1, 0.4);
	return min(max(eye.x, eye.y), max(mouth.x, mouth.y));
}

void vertex() {
	bark_position = VERTEX;
	VERTEX.xz += sway * vec2(sin(TIME * 0.6 + VERTEX.y), cos(TIME * 0.45 + VERTEX.y * 1.3)) * 0.5;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// noise is most of cost ∴ every value_noise is skipped where it cant change result
	float below_front = rot_line - world_position.y;
	float rotten = step(0.0, below_front);
	if (abs(below_front - 0.2) < front_raggedness + 0.2) {
		float patches = value_noise(world_position * noise_scale);
		rotten = smoothstep(0.0, 0.4, below_front + (patches - 0.5) * 2.0 * front_raggedness);
	}
	// slow ∴ reads as breath, not flicker
	float breath = 0.75 + 0.25 * sin(TIME * 0.8);
	float life = (1.0 - rot) * breath;

	// face stays whole ∴ tree still looks at you while rest falls apart
	float face = has_face && bark_position.z > 0.0 ? get_face_distance(vec2(bark_position.x, bark_position.y - face_height)) : 1.0;

	float whole = smoothstep(0.1, 0.4, face) * smoothstep(0.2, 1.6, bark_position.y - ground_height);
	float hole_threshold = max(open_amount, rotten * hole_amount) * whole;
	// healthy = threshold 0 ∴ no hole + no rim there
	float hole_noise = 1.0;
	if (hole_threshold > 0.0) {
		// 2 octaves ∴ hole edges are ragged, not round blobs
		vec3 hole_position = bark_position * vec3(1.0, hole_squash, 1.0) * hole_scale;
		hole_noise = 0.65 * value_noise(hole_position) + 0.35 * value_noise(hole_position * 2.7);
	}

	if (FRONT_FACING) {
		float edge = (1.0 - step(hole_threshold + edge_thickness, hole_noise)) * step(0.01, hole_threshold);

		vec3 grain = twist(bark_position);
		float cracks = value_noise(grain * vec3(5.0, 0.7, 5.0)) * 0.7 + value_noise(grain * vec3(11.0, 1.8, 11.0)) * 0.3;
		vec3 bark = albedo.rgb * mix(1.0, smoothstep(0.2, 0.75, cracks) * 1.4, crack_depth);

		float glow = 0.0;
		if (vein_emission * (1.0 - rotten) > 0.0) {
			// thin lines where noise crosses its middle, light climbs through them in waves
			float vein_noise = value_noise(grain * vec3(2.1, 0.5, 2.1) + cracks * 0.8);
			float vein_distance = abs(vein_noise - 0.5) / vein_width;
			// thin core + soft halo
			float veins = exp(-vein_distance * vein_distance * 12.0) + 0.22 * exp(-vein_distance * 1.2);
			float climb = pow(0.5 + 0.5 * sin(bark_position.y * 1.1 - TIME * 0.9 + vein_noise * 4.0), 3.0);
			glow = veins * (0.25 + climb) * vein_emission * (1.0 - rotten);
		}

		float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0) * rim_emission;
		// face = black, ∅ light
		float not_face = step(0.0, face);

		vec3 rim_color = mix(magic_color.rgb * life, edge_color.rgb, rotten);
		ALBEDO = mix(mix(bark, rot_color.rgb, rotten * 0.7), rim_color, edge) * not_face;
		EMISSION = rim_color * edge * edge_emission * not_face;
		EMISSION += magic_color.rgb * life * (glow + rim) * not_face;
	} else {
		// smoke that drifts up inside
		float smoke = value_noise(world_position * 1.3 - vec3(0.0, TIME * 0.35, 0.0));
		ALBEDO = rot_color.rgb;
		EMISSION = magic_color.rgb * life * inside_emission * smoke * smoke * 2.0;
	}
	// rot is wet ∴ shinier
	ROUGHNESS = mix(0.9, 0.4, rotten);
	ALPHA = step(hole_threshold, hole_noise);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
