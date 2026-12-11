// SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
// SPDX-License-Identifier: EUPL-1.2
// Roof that dissolves in 4x4 Bayer dots while player is under it, set by RoofZone.
// discard, not ALPHA ∴ stays opaque: ∅ sorting issues + still casts shadow
shader_type spatial;

uniform vec3 albedo : source_color = vec3(1.0);
// 0 = solid, 1 = gone
uniform float roof_fade : hint_range(0.0, 1.0) = 0.0;
// on = shadow stays while roof dissolves ∴ room under it stays dark
uniform bool keeps_shadow = true;

const float BAYER_4X4[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);


void fragment() {
	ALBEDO = albedo;
	if (!(keeps_shadow && IN_SHADOW_PASS)) {
		int index = int(mod(FRAGCOORD.x, 4.0)) + int(mod(FRAGCOORD.y, 4.0)) * 4;
		if (roof_fade > (BAYER_4X4[index] + 0.5) / 16.0) {
			discard;
		}
	}
}
