shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

varying flat vec3 cue;

void vertex() {
	cue = INSTANCE_CUSTOM.xyz;
}

float point_shape(vec2 p, float base_width, float base, float tip) {
	float width = base_width * (1.0 - clamp((p.y - base) / (tip - base), 0.0, 1.0));
	return step(base, p.y) * (1.0 - step(tip, p.y)) * (1.0 - smoothstep(width - 0.04, width + 0.04, abs(p.x)));
}

void fragment() {
	if (cue.y >= 1.0) {
		discard;
	}
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float shape;
	vec3 tint;
	if (cue.x < 0.25) {
		float shaft = (1.0 - smoothstep(0.16, 0.24, abs(p.x))) * step(-0.88, p.y) * (1.0 - step(0.31, p.y));
		shape = max(shaft, point_shape(p, 0.70, 0.28, 0.94));
		tint = vec3(0.40, 0.83, 0.74);
	} else if (cue.x < 0.75) {
		float shafts = (1.0 - smoothstep(0.10, 0.17, abs(abs(p.x) - 0.32))) * step(-0.87, p.y) * (1.0 - step(0.19, p.y));
		shape = max(shafts, point_shape(p, 0.86, 0.15, 0.94));
		tint = vec3(1.0, 0.60, 0.17);
	} else {
		float radius = cue.z > 0.5 ? 0.75 : mix(0.55, 0.83, sqrt(cue.y));
		float extent = length(p);
		float axis = min(abs(p.x), abs(p.y));
		float ring = (1.0 - smoothstep(0.065, 0.105, abs(extent - radius))) * smoothstep(0.08, 0.20, axis);
		float rays = (1.0 - smoothstep(0.035, 0.09, axis)) * smoothstep(radius - 0.23, radius - 0.13, extent);
		rays *= 1.0 - smoothstep(radius + 0.02, radius + 0.11, extent);
		shape = max(ring, rays);
		tint = vec3(1.0, 0.34, 0.075);
	}
	ALBEDO = tint;
	ALPHA = shape * (1.0 - smoothstep(0.08, 1.0, cue.y)) * 0.88;
}
