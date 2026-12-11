shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform bool ring = true;

void fragment() {
	float rim = smoothstep(0.88, 0.97, UV.x);
	if (!ring) {
		rim = max(rim, smoothstep(0.84, 0.97, abs(UV.y * 2.0 - 1.0)));
	}
	float front = 1.0 - smoothstep(0.025, 0.10, abs(UV.x - progress));
	ALBEDO = mix(vec3(0.86, 0.15, 0.02), vec3(1.0, 0.66, 0.15), max(front, rim));
	ALPHA = max(rim * 0.82, 0.18 + front * 0.43);
}
