shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;

// Depth-safe & fog-safe PSX spatial shader for skinned Skeleton3D characters.
// Applies screen-space XY vertex snapping while keeping clip-space Z/W untouched
// so Forward+ hardware depth buffers, shadow maps, and distance fog remain pristine.

// PSX screen-space vertex snapping & jitter parameters (aligned with psx_diablo_post.gdshader)
uniform bool enable_jitter = true;
uniform vec2 snap_resolution = vec2(560.0, 315.0);
uniform float jitter_intensity : hint_range(0.0, 1.0) = 0.13;

// Surface material controls
uniform sampler2D albedo_texture : source_color, filter_nearest;
uniform vec4 base_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.92;
uniform bool use_vertex_color = false;
uniform bool vertex_color_surface_code = true;

// Emission (for Ash-Walker ember tattoos / eyes and glowing weapon tips)
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 16.0) = 0.0;

uniform int wound_gore = 1;
uniform bool static_wounds = false;
uniform float wound_time = 0.0;
uniform int wound_count = 0;
uniform int wound_surface = 0;
uniform mat4 wound_mesh_to_rest;
// Position and type/severity, then tangent and campaign time of impact.
uniform vec4 wound_points[8];
uniform vec4 wound_tangents[8];
varying vec3 rest_position;

void vertex() {
	if (wound_count > 0) {
		rest_position = (wound_mesh_to_rest * vec4(CUSTOM0.xyz, 1.0)).xyz;
	} else {
		rest_position = vec3(0.0);
	}
	// Godot 4 automatically applies Skeleton3D GPU skinning to VERTEX before this function runs.
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 clip_pos = PROJECTION_MATRIX * view_pos;

	if (enable_jitter && snap_resolution.x > 0.0 && snap_resolution.y > 0.0 && abs(clip_pos.w) > 0.0001) {
		// Snap ONLY screen-space (X, Y) normalized device coordinates (NDC).
		// Leaving clip_pos.z and clip_pos.w untouched preserves the hardware depth buffer,
		// shadow map cascades, SSAO, and Forward+ volumetric/distance fog.
		vec2 ndc = clip_pos.xy / clip_pos.w;
		vec2 snap_grid = floor(snap_resolution * (1.0 - jitter_intensity * 0.7));
		snap_grid = max(snap_grid, vec2(1.0));
		// Convert NDC [-1, 1] to screen UV [0, 1] so snap_resolution maps 1:1 to full-viewport steps.
		vec2 screen_uv = ndc * 0.5 + 0.5;
		vec2 snapped_uv = floor(screen_uv * snap_grid + 0.5) / snap_grid;
		clip_pos.xy = (snapped_uv * 2.0 - 1.0) * clip_pos.w;
	}

	POSITION = clip_pos;
}

vec3 wound_color(vec3 base, int surf) {
	vec3 p = floor(rest_position * 64.0 + 0.5) / 64.0;
	float bruise = 0.0;
	float cut = 0.0;
	float blood = 0.0;
	float gore = wound_gore == 2 ? 1.0 : (wound_gore == 1 ? 0.4 : 0.0);
	for (int i = 0; i < wound_count; i++) {
		vec4 mark = wound_points[i];
		vec4 tangent = wound_tangents[i];
		float age = max(wound_time - tangent.w, 0.0);
		float fade = 1.0 - smoothstep(42.0, 60.0, age);
		float severity = fract(mark.w);
		vec3 d = p - mark.xyz;
		float grow = static_wounds ? 1.0 : clamp(age * 1.5, 0.16, 1.0);
		float radius = mix(0.075, 0.16, severity);
		int kind = int(mark.w);
		if (kind == 1) {
			radius *= mix(0.75, 1.12, grow);
			bruise = max(bruise, (1.0 - smoothstep(radius * 0.45, radius, length(d))) * fade);
		} else {
			float length_on_edge = kind == 2 ? radius * 0.9 : 0.0;
			vec3 edge = tangent.xyz * clamp(dot(d, tangent.xyz), -length_on_edge, length_on_edge);
			float seam = length(d - edge);
			float width = mix(0.032, 0.062, severity);
			cut = max(cut, (1.0 - smoothstep(width * 0.44, width, seam)) * fade);
			float run = edge.y - d.y;
			float runoff = radius * (kind == 3 ? 1.4 : 0.8) * grow * gore;
			float stain = 1.0 - smoothstep(width * 0.55, width * 1.55, seam);
			if (run > 0.0 && run < runoff) {
				stain = max(stain, 0.8 * (1.0 - smoothstep(width * 0.32, width * 0.74, length((d - edge).xz))));
			}
			blood = max(blood, stain * gore * fade);
		}
	}
	vec3 darkening = vec3(0.46, 0.27, 0.40);
	vec3 stain_color = vec3(0.35, 0.025, 0.024);
	vec3 seam_color = vec3(0.09, 0.06, 0.045);
	if (surf == 1) {
		darkening = vec3(0.67, 0.52, 0.55);
		stain_color = vec3(0.23, 0.025, 0.022);
	} else if (surf == 2) {
		darkening = vec3(0.57, 0.56, 0.49);
		seam_color = mix(seam_color, vec3(0.37, 0.19, 0.14), gore);
	} else if (surf == 3) {
		darkening = vec3(0.82, 0.78, 0.73);
		stain_color = vec3(0.22, 0.055, 0.033);
	}
	vec3 damaged = mix(base, base * darkening, bruise);
	damaged = mix(damaged, stain_color, blood);
	return mix(damaged, seam_color, cut * 0.84);
}

void fragment() {
	vec4 tex = texture(albedo_texture, UV);
	vec4 col = tex * base_color;
	if (use_vertex_color) {
		col.rgb *= COLOR.rgb;
	}
	int surf = use_vertex_color && vertex_color_surface_code ? int(round(COLOR.a * 4.0)) - 1 : wound_surface;

	ALBEDO = (wound_count > 0 && surf >= 0) ? wound_color(col.rgb, surf) : col.rgb;
	ROUGHNESS = max(roughness, 0.86);
	SPECULAR = 0.0;

	if (emission_energy > 0.0) {
		EMISSION = emission_color.rgb * emission_energy;
	}
}
