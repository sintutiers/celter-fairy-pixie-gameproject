// SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
// SPDX-License-Identifier: EUPL-1.2
// only grain of sanity_visuals.gdshader, for full sanity. ∅ screen_texture ∴ screen isnt copied every frame
shader_type canvas_item;
// premul ∴ 1 pass can add light (rgb) + take it away (alpha)
render_mode blend_premul_alpha;

// set by SanityVisualsComponent from sanity_visuals.gdshader
uniform float grain : hint_range(0.0, 0.2) = 0.02;

void fragment() {
	// same noise as sanity_visuals.gdshader ∴ swap cant be seen
	float noise = fract(sin(dot(FRAGCOORD.xy + fract(floor(TIME * 12.0) * 0.137) * 100.0, vec2(12.9898, 78.233))) * 43758.5453);
	float offset = (noise - 0.5) * grain;
	// alpha darkens by share of screen color, × 2 = same as subtracting at mid grey
	COLOR = vec4(vec3(max(offset, 0.0)), max(-offset, 0.0) * 2.0);
}
