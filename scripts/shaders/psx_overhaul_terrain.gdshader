shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

uniform sampler2D grit : filter_nearest_mipmap, repeat_enable;
uniform sampler2D regional_ground : source_color, filter_linear, repeat_disable;
uniform sampler2D snow_biome : filter_nearest, repeat_disable;
uniform sampler2D feature_mask : filter_linear_mipmap, repeat_disable;
uniform sampler2D ford_gravel : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform vec2 gravel_origin = vec2(0.0);
uniform vec2 gravel_extent = vec2(1.0);
uniform vec2 world_min = vec2(-3000.0);
uniform float world_size = 6000.0;
uniform bool enable_jitter = true;
uniform bool winter_snow_enabled = false;
uniform float snowline_start = 380.0;
uniform float snowline_full = 495.0;
uniform float snow_visible_threshold = 0.5;
uniform float snow_visible_full = 0.75;
// 6R R1: the snow mask's green channel lowers the snowline by up to this much (the Earthroot ridge).
uniform float snowline_drop = 0.0;
// Seasonal ground on green biomes: rgb multiplies, alpha desaturates. Winter adds patchy rime.
uniform vec4 season_ground = vec4(1.0, 1.0, 1.0, 0.0);
uniform float season_rime = 0.0;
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
	vec2 world_uv = (world_pos.xz - world_min) / world_size;
	vec4 regional = texture(regional_ground, world_uv);
	vec3 stone = mix(vec3(0.24, 0.19, 0.14), vec3(0.42, 0.35, 0.26), coarse);
	vec3 color = mix(regional.rgb * (0.84 + coarse * 0.38), stone, smoothstep(0.19, 0.43, slope));
	float green = clamp((regional.g - max(regional.r, regional.b)) * 14.0, 0.0, 1.0) * (1.0 - smoothstep(0.19, 0.43, slope));
	float luminance = dot(color, vec3(0.30, 0.59, 0.11));
	color = mix(color, vec3(luminance), season_ground.a * green);
	color *= mix(vec3(1.0), season_ground.rgb, green);
	color = mix(color, vec3(0.62, 0.65, 0.64), season_rime * green * smoothstep(0.40, 0.80, coarse));
	float high = smoothstep(380.0, 495.0, world_pos.y + coarse * 23.0) * (1.0 - smoothstep(0.16, 0.43, slope));
	color = mix(color, vec3(0.63, 0.66, 0.67), high * regional.a);
	vec2 feature = texture(feature_mask, world_uv).rg;
	color = mix(color, color * 0.60 + vec3(0.16, 0.11, 0.06), feature.r * 0.82);
	vec2 gravel_uv = (world_pos.xz - gravel_origin) / gravel_extent;
	if (all(greaterThan(gravel_uv, vec2(0.0))) && all(lessThan(gravel_uv, vec2(1.0)))) {
		float bed = texture(ford_gravel, gravel_uv).r;
		if (bed > 0.001) {
			float small_grain = texture(grit, world_pos.xz * 1.28).r;
			float bars = texture(grit, world_pos.xz / 4.6).r;
			float shade = clamp((bars - 0.55) * 1.7 + (small_grain - 0.79) * 0.82, 0.0, 1.0);
			vec3 shingle = mix(vec3(0.19, 0.17, 0.125), vec3(0.355, 0.305, 0.215), shade);
			float broken_edge = clamp(bed + (small_grain - 0.80) * 0.40, 0.0, 1.0);
			color = mix(color, shingle, broken_edge * (0.63 + bars * 0.27));
		}
	}
	vec3 lava = mix(vec3(0.34, 0.035, 0.008), vec3(0.85, 0.21, 0.025), coarse);
	color = mix(color, lava, feature.g);
	if (winter_snow_enabled) {
		vec2 snow_mask = texture(snow_biome, world_uv).rg;
		float drop = snow_mask.g * snowline_drop;
		float snow_coverage = snow_mask.r * smoothstep(snowline_start - drop, snowline_full - drop, world_pos.y);
		// Rock shows through only past the 40 degree walking limit, so every walkable cell keeps the shared
		// coverage the snow footstep reads.
		float snow = smoothstep(snow_visible_threshold, snow_visible_full, snow_coverage) * (1.0 - smoothstep(0.234, 0.38, slope));
		vec3 winter_snow = mix(vec3(0.57, 0.62, 0.68), vec3(0.85, 0.88, 0.90), clamp(grit_sample * 0.55 + coarse * 0.45, 0.0, 1.0));
		color = mix(color, winter_snow, snow);
	}
	EMISSION = lava * feature.g * 0.32;
	ALBEDO = color * (0.82 + grit_sample * 0.29);
	ROUGHNESS = 0.97;
}
