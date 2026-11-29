// SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
// SPDX-License-Identifier: EUPL-1.2
// threat vignette + damage flash, set by ThreatFeedbackComponent. draws color only, no screen read
shader_type canvas_item;

// edge darkness 0-1, pulse already in
uniform float vignette : hint_range(0.0, 1.0) = 0.0;
uniform vec4 vignette_color : source_color = vec4(0.35, 0.0, 0.04, 1.0);
// distance from center (0 = middle, 1 = corner) where edges start
uniform float vignette_start : hint_range(0.0, 1.0) = 0.35;
// whole screen cover 0-1
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(0.8, 0.05, 0.05, 1.0);

void fragment() {
	float edge = smoothstep(vignette_start, 1.0, distance(UV, vec2(0.5)) * 1.4142) * vignette;
	vec4 color = vec4(vignette_color.rgb, edge * vignette_color.a);
	float flash_alpha = flash * flash_color.a;
	color.rgb = mix(color.rgb, flash_color.rgb, flash_alpha / max(color.a + flash_alpha, 0.0001));
	color.a = max(color.a, flash_alpha);
	COLOR = color;
}
