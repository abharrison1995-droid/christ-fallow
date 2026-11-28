shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_lambert, specular_disabled;

uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 shallow_tint : source_color;
uniform vec4 deep_tint : source_color;
uniform float wading_limit = 0.8;

varying vec3 water_point;

void vertex() {
	water_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Forward+ uses reversed Z. Reconstruct the opaque bed in world space so the
	// shore keeps the same apparent depth when viewed from above or at eye level.
	float z = texture(scene_depth, SCREEN_UV).r;
	float depth = wading_limit;
	if (z > 0.000001) {
		vec4 view_bed = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
		vec3 bed = (INV_VIEW_MATRIX * vec4(view_bed.xyz / view_bed.w, 1.0)).xyz;
		depth = max(water_point.y - bed.y, 0.0);
	}
	float deep = smoothstep(wading_limit * 0.44, wading_limit, depth);
	vec3 tint = mix(shallow_tint.rgb, deep_tint.rgb, deep);
	// Static, world-space ripple highlights leave the path legible with Reduced Motion.
	float ribbon = sin(water_point.x * 0.42 + sin(water_point.z * 0.21) * 0.58);
	float ripple = smoothstep(0.91, 0.996, ribbon) * (0.5 + 0.5 * sin(water_point.z * 0.93));
	ALBEDO = tint * (0.97 + ripple * 0.18);
	ROUGHNESS = 0.76;
	ALPHA = mix(0.41, 1.0, deep);
}
