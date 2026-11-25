shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

uniform sampler2D grit : filter_nearest_mipmap, repeat_enable;
uniform sampler2D regional_ground : source_color, filter_linear, repeat_disable;
uniform vec2 world_min = vec2(-3000.0);
uniform float world_size = 6000.0;
uniform bool enable_jitter = true;
uniform vec2 snap_resolution = vec2(560.0, 315.0);

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec4 clip_pos = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	if (enable_jitter && abs(clip_pos.w) > 0.0001) {
		vec2 uv = clip_pos.xy / clip_pos.w * 0.5 + 0.5;
		clip_pos.xy = ((floor(uv * snap_resolution + 0.5) / snap_resolution) * 2.0 - 1.0) * clip_pos.w;
	}
	POSITION = clip_pos;
}

void fragment() {
	vec3 normal = normalize(world_normal);
	float slope = 1.0 - clamp(normal.y, 0.0, 1.0);
	float coarse = texture(grit, world_pos.xz / 58.0).r;
	float grit_sample = texture(grit, world_pos.xz / 5.0).r;
	if (slope > 0.15) {
		vec3 weight = normal * normal;
		weight *= weight;
		weight /= max(dot(weight, vec3(1.0)), 0.001);
		float projected = texture(grit, world_pos.yz / 5.0).r * weight.x
			+ grit_sample * weight.y + texture(grit, world_pos.xy / 5.0).r * weight.z;
		grit_sample = mix(grit_sample, projected, smoothstep(0.15, 0.30, slope));
	}
	vec3 ground = texture(regional_ground, (world_pos.xz - world_min) / world_size).rgb;
	vec3 stone = mix(vec3(0.24, 0.19, 0.14), vec3(0.42, 0.35, 0.26), coarse);
	vec3 color = mix(ground * (0.84 + coarse * 0.38), stone, smoothstep(0.19, 0.43, slope));
	float high = smoothstep(380.0, 495.0, world_pos.y + coarse * 23.0) * (1.0 - smoothstep(0.16, 0.43, slope));
	color = mix(color, vec3(0.63, 0.66, 0.67), high);
	ALBEDO = color * (0.82 + grit_sample * 0.29);
	ROUGHNESS = 0.97;
}
