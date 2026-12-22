// SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
// SPDX-License-Identifier: EUPL-1.2
// rim glow, set by InteractHighlight. additive ∴ never darkens
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;

uniform vec4 glow_color : source_color = vec4(0.88, 0.85, 0.78, 1.0);
// higher = thinner rim
uniform float rim_power : hint_range(0.5, 8.0) = 2.5;
// light on faces looking at camera, 0 = only rim
uniform float base_strength : hint_range(0.0, 1.0) = 0.12;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	ALBEDO = glow_color.rgb * (rim + base_strength);
}
