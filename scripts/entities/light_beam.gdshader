// SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
// SPDX-License-Identifier: EUPL-1.2
// light that goes straight up, for side of CylinderMesh w/o caps: bright at ground, ∅ at top, soft edges
// fog_disabled ∴ seen from whole level, LevelBorder takes it away in its mist
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

// alpha = strength at ground
instance uniform vec4 beam_color : source_color = vec4(0.5, 0.85, 0.68, 0.6);
// 1 = ∅ visible, set by LevelBorder
instance uniform float mist_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// side of cylinder is 0 at top, 0.5 at bottom
	float near_ground = clamp(UV.y * 2.0, 0.0, 1.0);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = beam_color.rgb;
	ALPHA = beam_color.a * near_ground * facing * (1.0 - mist_amount);
}
