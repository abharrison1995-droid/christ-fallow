shader_type spatial;
// Soft additive daylight shaft for cave cracks and openings (Waking Hollow, Job 14). Drawn on an open cone
// whose UV.y runs from the bright opening (0) to the floor (1). It fades at both ends and toward the cone's
// silhouette, so it reads as lit dust rather than a solid. No depth write and no shadows.
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 shaft_color : source_color = vec4(0.93, 0.95, 0.9, 1.0);
uniform float strength = 0.22;
uniform float drift = 0.35;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void fragment() {
	float along = UV.y;
	float ends = smoothstep(0.0, 0.12, along) * (1.0 - smoothstep(0.55, 1.0, along));
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float edge = smoothstep(0.08, 0.7, facing);
	// Slow vertical streaks of lit dust.
	float streak = 0.75 + 0.25 * sin(UV.x * 37.0 + TIME * drift + hash(vec2(floor(UV.x * 23.0), 1.0)) * 6.28);
	// Fade out close to the camera so standing inside a shaft (or the chase camera behind the Chieftain)
	// does not wash the whole view.
	float near_fade = smoothstep(2.0, 7.0, -VERTEX.z);
	ALBEDO = shaft_color.rgb * strength * ends * edge * streak * near_fade;
}
