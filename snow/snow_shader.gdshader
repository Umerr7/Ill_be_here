shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
uniform float snow_max_height;
uniform float press_strength = 2.0;
uniform sampler2D dynamic_snow_mask: source_color, filter_linear;

uniform vec4 up_snow_color: source_color;
uniform vec4 bottom_snow_color: source_color;

uniform sampler2D snow_albedo;
uniform sampler2D snow_normal;
uniform sampler2D snow_roughness;
uniform sampler2D dirt_albedo;
uniform sampler2D dirt_normal;
uniform sampler2D dirt_roughness;

uniform float roughness : hint_range(0.0, 5.0) = 1.;
uniform float uv_scale = 1.0;

uniform vec2 vertices;
uniform vec2 mesh_size;
varying vec3 displaced_position;
varying vec3 object_normal;

vec3 displace(vec2 _UV) {
	float pressed = clamp(textureLod(dynamic_snow_mask, _UV, 0.0).r * press_strength, 0.0, 1.0);
	return vec3(0.0, (1.0 - pressed) * snow_max_height, 0.0);
}

void fragment() {
	vec2 base_uv = UV * uv_scale;
	float snow_mask = textureLod(dynamic_snow_mask, vec2(UV.x, UV.y), 1.0).r;
	vec4 up_snow_tex = texture(snow_albedo, base_uv);
	vec4 bottom_snow_tex = texture(dirt_albedo, base_uv);
	
	float snow_r = texture(snow_roughness, base_uv).r;
	float dirt_r = texture(dirt_roughness, base_uv).r;
	vec3 snow_norm = texture(snow_normal, base_uv).rgb;
	
	ALBEDO = mix(up_snow_tex.rgb * up_snow_color.rgb, bottom_snow_tex.rgb * bottom_snow_color.rgb, snow_mask);
	ROUGHNESS = mix(dirt_r, snow_r, snow_mask) * roughness;
	SSS_STRENGTH = 0.1;
	
//	vec3 snow_norm_tangent = snow_norm * 2.0 - 1.0;
//	mat3 model_matrix_inverse_transpose = inverse(transpose(mat3(MODEL_MATRIX)));
//	vec3 world_space_normal = normalize(model_matrix_inverse_transpose * object_normal);
//	vec3 view_space_normal = normalize(mat3(VIEW_MATRIX) * world_space_normal);
//	NORMAL = view_space_normal;
}

void vertex() {
	float yUV = UV.y;
	vec2 _UV = vec2(UV.x, yUV);
	vec2 texture_size = vec2(textureSize(dynamic_snow_mask, 0));
	vec2 texel_size = 1.0 / texture_size;
	vec2 vertex_distance = mesh_size / vertices;
	vec3 center_displacement = displace(_UV);
	
	VERTEX.y += center_displacement.y;
	displaced_position = VERTEX;
	
	vec3 right = vec3(vertex_distance.x, 0.0, 0.0) + displace(_UV + vec2(texel_size.x, 0.0)) - center_displacement;
	vec3 left = vec3(-vertex_distance.x, 0.0, 0.0) + displace(_UV + vec2(-texel_size.x, 0.0)) - center_displacement;
	vec3 forward = vec3(0.0, 0.0, -vertex_distance.y) + displace(_UV + vec2(0.0, -texel_size.y)) - center_displacement;
	vec3 back = vec3(0.0, 0.0, vertex_distance.y) + displace(_UV + vec2(0.0, texel_size.y)) - center_displacement;
	vec3 forwardRight = normalize(cross(right, forward));
	vec3 forwardLeft =  normalize(cross(forward, left));
	vec3 backLeft =  normalize(cross(left, back));
	vec3 backRight =  normalize(cross(back, right));
	
	object_normal = normalize(forwardRight + forwardLeft + backLeft + backRight);
    NORMAL = object_normal;
}