shader_type spatial;
render_mode unshaded, fog_disabled;
uniform float depth_start_percentage: hint_range(0.0, 1.0, 0.1);
uniform float fill_amount = 0.0;
uniform vec2 snap_offset;
uniform sampler2D depth_texture : hint_depth_texture, filter_linear;
uniform sampler2D previous_frame_texture : source_color, hint_default_black, filter_linear;
uniform int NUM_SAMPLES = 8;

vec4 texture_gaussian_blur(sampler2D p_sampler, vec2 p_uv) {
	
	const float GAUSSIAN_SIGMA = 1.5;

	vec2 dx = dFdx(p_uv);
	vec2 dy = dFdy(p_uv);

	vec4 color = vec4(0.0);
	float weight_total = 0.0;

	for (int i = -NUM_SAMPLES / 2; i <= NUM_SAMPLES / 2; i++) {
		for (int j = -NUM_SAMPLES / 2; j <= NUM_SAMPLES / 2; j++) {
			vec2 offset = float(i) * dx + float(j) * dy;
			float distance2 = float(i * i + j * j);
			float weight = exp(-distance2 / (2.0 * GAUSSIAN_SIGMA * GAUSSIAN_SIGMA));
			color += texture(p_sampler, p_uv + offset) * weight;
			weight_total += weight;
		}
	}
	return color / weight_total;
}

float normalize_float(float value, float min_val, float max_val) {
	if (value > max_val) {
		return 1.0;
	}
	if (value < min_val) {
		return 0.0;
	}
	return (value - min_val) / (max_val - min_val);
}

void fragment() {
	float depth = texture_gaussian_blur(depth_texture, vec2(SCREEN_UV.x, 1. - SCREEN_UV.y)).x;
//	float depth = textureLod(depth_texture, vec2(SCREEN_UV.x, SCREEN_UV.y), 5.0).r;

	vec2 prev_uv = UV + snap_offset;
	float prev = textureLod(previous_frame_texture, prev_uv, 0.0).r;
	if (prev_uv.x < 0.0 || prev_uv.x > 1.0 || prev_uv.y < 0.0 || prev_uv.y > 1.0) { prev = 0.0; }
	
	float closest_depth = 1.0 - depth_start_percentage;
	float furthest_depth = 0.0;
	depth = normalize_float(depth, furthest_depth, closest_depth);
	
	
	float faded = max(prev - fill_amount, 0.0);
	
	if (depth >= faded) {
		ALBEDO.r = depth;
	} else {
		ALBEDO.r = faded;
	}
	ALBEDO.gb = vec2(0.0, 0.0);
}