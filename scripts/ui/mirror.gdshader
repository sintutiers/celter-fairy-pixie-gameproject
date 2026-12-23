// SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
// SPDX-License-Identifier: EUPL-1.2
// hides pixels in colors of lost parts + darkens arm w/ debt, set by MirrorPage
shader_type canvas_item;

uniform vec4 lost_colors[8] : source_color;
uniform int lost_count = 0;
uniform vec4 debt_colors[2] : source_color;
// 1 = arm fully dark
uniform float debt : hint_range(0.0, 1.0) = 0.0;
uniform vec4 debt_dark : source_color = vec4(0.03, 0.01, 0.01, 1.0);
// rgb distance, rounding only
uniform float tolerance = 0.05;

void fragment() {
	vec3 original = COLOR.rgb;
	for (int i = 0; i < lost_count; i++) {
		if (distance(original, lost_colors[i].rgb) < tolerance) {
			COLOR.a = 0.0;
		}
	}
	for (int i = 0; i < 2; i++) {
		if (distance(original, debt_colors[i].rgb) < tolerance) {
			COLOR.rgb = mix(original, debt_dark.rgb, debt);
		}
	}
}
