// SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
// SPDX-License-Identifier: EUPL-1.2
// 1 new thing /sanity zone, driven by SanityVisualsComponent: colors go > view hangs crooked > eyelids close
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
// 0 = untouched, 0.3 = colors gone, 0.6 = crooked too, 1 = eyelids too
uniform float strength : hint_range(0.0, 1.0) = 0.0;
// Sanity Effects option, softens every step
uniform float effects_scale : hint_range(0.0, 1.0) = 1.0;
// always on, also hides color banding in dark
uniform float grain : hint_range(0.0, 0.2) = 0.02;
uniform float tilt_degrees : hint_range(0.0, 10.0) = 2.5;
// part of screen each eyelid covers in middle, more at sides
uniform float eyelid_height : hint_range(0.0, 0.4) = 0.07;
// screen fades to grey × this, red stays
uniform vec3 low_sanity_tint : source_color = vec3(0.88, 0.85, 0.74);

void fragment() {
	float color_loss = smoothstep(0.0, 0.3, strength) * effects_scale;
	float crookedness = smoothstep(0.3, 0.6, strength) * effects_scale;
	float closing = smoothstep(0.6, 1.0, strength) * effects_scale;

	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float angle = radians(tilt_degrees) * crookedness;
	// zoom in just enough that tilted screen still covers corners
	float zoom = 1.0 / (cos(angle) + sin(angle) * aspect);
	vec2 centered = (SCREEN_UV - 0.5) * zoom;
	// rotate in square space ∴ tilt doesnt squash on wide screens
	centered.x *= aspect;
	centered = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * centered;
	centered.x /= aspect;
	vec3 screen = texture(screen_texture, centered + 0.5).rgb;

	// Rec. 601 luma weights
	float grey = dot(screen, vec3(0.299, 0.587, 0.114));
	// share of red over other colors ∴ dark reds stay too
	float redness = smoothstep(0.35, 0.65, (screen.r - max(screen.g, screen.b)) / max(screen.r, 0.02));
	vec3 color = mix(screen, grey * low_sanity_tint, color_loss * (1.0 - redness));

	float side = SCREEN_UV.x * 2.0 - 1.0;
	float lid_edge = (eyelid_height + 0.12 * side * side) * closing;
	float lid_distance = min(SCREEN_UV.y, 1.0 - SCREEN_UV.y) - lid_edge;
	color *= mix(1.0, smoothstep(-0.02, 0.06, lid_distance), closing);

	// cheap hash noise, new pattern 12x /second ∴ film, not tv static
	float noise = fract(sin(dot(FRAGCOORD.xy + fract(floor(TIME * 12.0) * 0.137) * 100.0, vec2(12.9898, 78.233))) * 43758.5453);
	color += (noise - 0.5) * grain;
	COLOR = vec4(color, 1.0);
}
