// SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
// SPDX-License-Identifier: EUPL-1.2
// Grain + light vignette always. Sanity loss tilts, warps, splits colors, tints + darkens screen, driven by SanityVisualsComponent.
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
// 0 = untouched, 1 = full effect.
uniform float strength : hint_range(0.0, 1.0) = 0.0;
// How far screen wobbles at full strength, as fraction of screen size.
uniform float distortion : hint_range(0.0, 0.02) = 0.003;
// Film grain at full sanity, doubles at full strength.
uniform float grain : hint_range(0.0, 0.2) = 0.03;
// Edge darkening at full sanity.
uniform float base_vignette : hint_range(0.0, 1.0) = 0.3;
// Max tilt at full strength, slowly swings both ways.
uniform float tilt_degrees : hint_range(0.0, 10.0) = 1.5;
// Color split at screen edge at full strength, as fraction of screen size.
uniform float aberration : hint_range(0.0, 0.02) = 0.004;
// Screen fades to grey × this at full strength.
uniform vec3 low_sanity_tint : source_color = vec3(0.9, 0.7, 1.0);

void fragment() {
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	// odd slow speed ∴ sway never lines up w/ wobble
	float angle = radians(tilt_degrees) * strength * sin(TIME * 0.37);
	// zoom in just enough that tilted screen still covers corners
	float zoom = 1.0 / (cos(abs(angle)) + sin(abs(angle)) * aspect);
	vec2 centered = (SCREEN_UV - 0.5) * zoom;
	// rotate in square space ∴ tilt doesnt squash on wide screens
	centered.x *= aspect;
	centered = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * centered;
	centered.x /= aspect;
	vec2 uv = centered + 0.5;

	// Each row and column slides back and forth, like looking through water.
	uv += sin(uv.yx * 30.0 + TIME * 2.0) * distortion * strength;
	// split grows toward edges, center stays sharp
	vec2 split = (uv - 0.5) * aberration * strength;
	vec3 screen = vec3(
			texture(screen_texture, uv + split).r,
			texture(screen_texture, uv).g,
			texture(screen_texture, uv - split).b);
	// Rec. 601 luma weights.
	float grey = dot(screen, vec3(0.299, 0.587, 0.114));
	vec3 color = mix(screen, grey * low_sanity_tint, strength);

	float vignette = smoothstep(0.3, 0.9, distance(SCREEN_UV, vec2(0.5)));
	color *= 1.0 - vignette * max(base_vignette, strength);

	// cheap hash noise, new pattern every frame
	float noise = fract(sin(dot(FRAGCOORD.xy + fract(TIME) * 100.0, vec2(12.9898, 78.233))) * 43758.5453);
	color += (noise - 0.5) * grain * (1.0 + strength);
	COLOR = vec4(color, 1.0);
}
