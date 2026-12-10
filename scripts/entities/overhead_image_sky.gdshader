// SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
// SPDX-License-Identifier: EUPL-1.2
// dark gradient sky like ProceduralSkyMaterial + 1 image in sky, centered on overhead_image_direction
// creepiness knobs (opacity, breathe, wobble, flicker, tint) are set /level ∴ it gets worse each level
shader_type sky;

uniform vec3 sky_top_color : source_color = vec3(0.03, 0.06, 0.05);
uniform vec3 sky_horizon_color : source_color = vec3(0.12, 0.2, 0.15);
uniform vec3 ground_bottom_color : source_color = vec3(0.01, 0.02, 0.02);
uniform vec3 ground_horizon_color : source_color = vec3(0.12, 0.2, 0.15);
// same curves + energy as ProceduralSkyMaterial defaults
uniform float sky_curve : hint_range(0.001, 1.0) = 0.15;
uniform float ground_curve : hint_range(0.001, 1.0) = 0.02;
uniform float sky_energy = 1.0;

group_uniforms overhead_image;
// sheet + region of current frame are set by OverheadImageSkyMaterial from its overhead_frames
// transparent by default ∴ ∅ image = plain sky
uniform sampler2D overhead_image_sheet : source_color, hint_default_transparent, filter_linear, repeat_disable;
// part of sheet in pixels (x, y, width, height) like AtlasTexture region, 0 size = whole sheet
uniform vec4 overhead_image_region = vec4(0.0);
// sky direction image is centered on, set every frame by OverheadImageSkyMaterial ∴ it follows camera
uniform vec3 overhead_image_direction = vec3(0.0, 1.0, 0.0);
// half width of image in sky, radians: 0.2 ≈ 11° from its center
uniform float overhead_image_size : hint_range(0.02, 1.4) = 0.2;
uniform float overhead_image_opacity : hint_range(0.0, 1.0) = 1.0;
// > 1 = image glows through glow
uniform float overhead_image_energy = 1.0;
uniform vec3 overhead_image_tint : source_color = vec3(1.0);
// size change at breath peak, 0.05 = 5% bigger, 0 = still
uniform float overhead_image_breathe : hint_range(0.0, 0.3) = 0.0;
// breaths /second
uniform float overhead_image_breathe_speed = 0.25;
// uv warp, 0 = still, 0.02 = image crawls
uniform float overhead_image_wobble : hint_range(0.0, 0.05) = 0.0;
// share of time image drops out, 0 = never
uniform float overhead_image_flicker : hint_range(0.0, 1.0) = 0.0;
group_uniforms;


float get_flicker_brightness() {
	// new random value 12x /second
	float random_value = fract(sin(floor(TIME * 12.0) * 12.9898) * 43758.5453);
	return random_value < overhead_image_flicker ? 0.15 : 1.0;
}


vec2 get_region_uv(vec2 uv) {
	if (overhead_image_region.z <= 0.0 || overhead_image_region.w <= 0.0) {
		return uv;
	}
	vec2 sheet_size = vec2(textureSize(overhead_image_sheet, 0));
	return (overhead_image_region.xy + uv * overhead_image_region.zw) / sheet_size;
}


// image uv of sky direction, outside 0-1 = not on image
// flat projection onto plane facing center ∴ image keeps its shape, stays upright
vec2 get_overhead_image_uv(vec3 direction) {
	vec3 center = normalize(overhead_image_direction);
	vec3 right = cross(center, vec3(0.0, 1.0, 0.0));
	// straight up/down has ∅ horizon to stand on, any right works
	right = length(right) < 0.001 ? vec3(1.0, 0.0, 0.0) : normalize(right);
	vec3 up = cross(right, center);
	float facing = dot(direction, center);
	if (facing <= 0.0) {
		return vec2(-1.0);
	}
	float breath = 1.0 + overhead_image_breathe * sin(TIME * TAU * overhead_image_breathe_speed);
	vec2 offset = vec2(dot(direction, right), -dot(direction, up)) / (facing * tan(overhead_image_size) * breath);
	return offset * 0.5 + 0.5;
}


void sky() {
	float vertical_angle = acos(clamp(EYEDIR.y, -1.0, 1.0));
	if (EYEDIR.y < 0.0) {
		float depth = (vertical_angle - PI * 0.5) / (PI * 0.5);
		COLOR = mix(ground_horizon_color, ground_bottom_color, clamp(1.0 - pow(1.0 - depth, 1.0 / ground_curve), 0.0, 1.0));
	} else {
		float height = 1.0 - vertical_angle / (PI * 0.5);
		COLOR = mix(sky_horizon_color, sky_top_color, clamp(1.0 - pow(1.0 - height, 1.0 / sky_curve), 0.0, 1.0)) * sky_energy;
	}
	// image stays out of radiance cubemap ∴ it never lights level + animation doesnt rebake lighting
	if (!AT_CUBEMAP_PASS) {
		vec2 uv = get_overhead_image_uv(EYEDIR);
		uv += overhead_image_wobble * vec2(sin(uv.y * 23.0 + TIME * 1.3), cos(uv.x * 19.0 + TIME * 1.1));
		if (all(greaterThanEqual(uv, vec2(0.0))) && all(lessThanEqual(uv, vec2(1.0)))) {
			vec4 image = texture(overhead_image_sheet, get_region_uv(uv));
			vec3 image_color = image.rgb * overhead_image_tint * overhead_image_energy * get_flicker_brightness();
			COLOR = mix(COLOR, image_color, image.a * overhead_image_opacity);
		}
	}
}
