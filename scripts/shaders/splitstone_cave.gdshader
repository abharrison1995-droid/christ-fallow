shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform bool floor_surface = false;
uniform bool expedition_surface = false;
uniform bool painted_panel = false;
// The Waking Hollow (Job 14): per-room stone in place of Hollow Jaw's flood gallery. Positions are the
// opening cavern's local metres (scripts/systems/opening_cavern_layout.gd).
uniform bool hollow_surface = false;
uniform bool pillar_surface = false;
uniform vec3 stone_offset = vec3(0.0);
uniform sampler2D pigments : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 stone_pos;

float hash_cell(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float stone_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 q = fract(p);
	q = q * q * (3.0 - 2.0 * q);
	return mix(
		mix(mix(hash_cell(cell), hash_cell(cell + vec3(1, 0, 0)), q.x),
			mix(hash_cell(cell + vec3(0, 1, 0)), hash_cell(cell + vec3(1, 1, 0)), q.x), q.y),
		mix(mix(hash_cell(cell + vec3(0, 0, 1)), hash_cell(cell + vec3(1, 0, 1)), q.x),
			mix(hash_cell(cell + vec3(0, 1, 1)), hash_cell(cell + vec3(1, 1, 1)), q.x), q.y), q.z);
}

void vertex() {
	stone_pos = VERTEX + stone_offset;
}

void fragment() {
	vec3 p = stone_pos;
	float broad = stone_noise(p * 0.29);
	float chips = stone_noise(p * vec3(3.6, 5.7, 3.6));
	float grit = stone_noise(p * 19.0);
	float drift = (stone_noise(p * vec3(0.19, 0.15, 0.18)) - 0.5) * 2.62;
	float slant = p.y + p.x * 0.094 - p.z * 0.065 + drift + (broad - 0.5) * 0.7;
	float bed = fract(slant * 0.82 + chips * 0.11);
	float seam = 1.0 - smoothstep(0.008, 0.068 + fwidth(bed) * 0.4, min(bed, 1.0 - bed));
	float shelf = smoothstep(0.085, 0.55, bed) * (1.0 - smoothstep(0.65, 0.94, bed));
	float ochre = smoothstep(0.18, 0.77, broad * 0.73 + shelf * 0.27);
	float bedding = smoothstep(0.20, 0.74, stone_noise(vec3(p.x * 0.17, floor(slant * 0.82), p.z * 0.17)));
	vec3 slate = vec3(0.153, 0.131, 0.121);
	vec3 iron = vec3(0.30, 0.166, 0.097);
	vec3 strata = mix(slate, iron, ochre);
	strata *= mix(0.62, 1.42, broad * 0.3 + chips * 0.42 + grit * 0.28);
	strata *= mix(0.73, 1.08, bedding) * (1.0 - seam * (0.09 + 0.31 * bedding));
	// Moisture follows low fissures on the far wall and collects in sheltered floor patches.
	float damp = smoothstep(0.56, 0.77, broad * 0.75 + chips * 0.25) *
		(1.0 - smoothstep(1.0, 5.2, p.y)) * smoothstep(43.0, 54.0, p.x);
	if (floor_surface) {
		strata = mix(vec3(0.099, 0.084, 0.067), vec3(0.27, 0.201, 0.132), broad);
		strata *= mix(0.75, 1.25, chips * 0.65 + grit * 0.35);
	}
	vec3 tint = COLOR.rgb;
	if (expedition_surface && hollow_surface) {
		tint = clamp(tint * vec3(2.5, 2.85, 3.03), vec3(0.72), vec3(1.4));
		// Room zones: damp green-grey crawl and nook, pale limestone around the Fallen Hunter, cold blue-grey
		// gallery, iron-red den, warm ochre pen and a daylight-bleached exit slope.
		float crawl = smoothstep(3.0, 6.0, p.x) * (1.0 - smoothstep(23.0, 26.0, p.x))
			* smoothstep(15.0, 18.0, p.z) * (1.0 - smoothstep(36.0, 39.0, p.z));
		float hunter = smoothstep(8.0, 11.0, p.x) * (1.0 - smoothstep(29.0, 31.0, p.x))
			* smoothstep(-9.0, -6.0, p.z) * (1.0 - smoothstep(12.0, 16.0, p.z));
		float gallery = smoothstep(12.0, 15.0, p.x) * (1.0 - smoothstep(39.0, 42.0, p.x))
			* smoothstep(-34.0, -31.0, p.z) * (1.0 - smoothstep(-10.0, -7.0, p.z));
		float den = smoothstep(39.0, 44.0, p.x) * smoothstep(-44.0, -39.0, p.z);
		float pen = (1.0 - smoothstep(42.0, 46.0, p.x)) * (1.0 - smoothstep(-40.0, -37.0, p.z))
			* smoothstep(-53.0, -50.0, p.z);
		float exit_slope = 1.0 - smoothstep(-55.0, -50.0, p.z);
		vec3 zone = vec3(1.0);
		zone = mix(zone, vec3(0.86, 0.98, 0.9), crawl);
		zone = mix(zone, vec3(1.42, 1.52, 1.53), hunter);
		zone = mix(zone, vec3(0.66, 0.97, 1.41), gallery);
		zone = mix(zone, vec3(1.16, 0.86, 0.74), den);
		zone = mix(zone, vec3(1.12, 0.98, 0.82), pen);
		zone = mix(zone, vec3(1.08, 1.06, 1.0), exit_slope);
		strata *= zone;
		// Dry plates and damp fissures follow the local stone, never the camera.
		float fault = abs(fract((p.x + p.z * 0.43) * 0.39 + drift * 0.23 + chips * 0.045) - 0.5);
		float fissure = 1.0 - smoothstep(0.002, 0.021 + fwidth(fault), fault);
		float fine = fract(slant * 3.7 + chips * 0.18);
		if (floor_surface) {
			strata *= mix(0.74, 1.26, smoothstep(0.28, 0.71, chips)) * (1.0 - fissure * smoothstep(0.32, 0.75, broad) * 0.57);
			strata += vec3(0.105, 0.083, 0.057) * smoothstep(0.76, 0.87, grit);
		} else {
			strata *= (1.0 - 0.45 * seam - 0.25 * fissure) * mix(0.77, 1.1, smoothstep(0.0, 0.29, fine));
		}
		damp = smoothstep(0.42, 0.72, broad * 0.8 + chips * 0.2) * (1.0 - smoothstep(0.8, 3.6, p.y))
			* max(crawl, 0.55 * (1.0 - smoothstep(-41.0, -38.0, p.z)) * smoothstep(-37.0, -33.0, p.z) * gallery);
		// Soot climbs the rock above the ember pit and Bone-Tooth's two fires.
		float soot = 1.0 - smoothstep(1.5, 6.5, distance(p.xz, vec2(-3.0, 46.0)));
		soot = max(soot, 1.0 - smoothstep(2.0, 8.0, distance(p.xz, vec2(51.0, -22.6))));
		soot = max(soot, 1.0 - smoothstep(2.0, 8.0, distance(p.xz, vec2(61.2, -35.0))));
		soot *= smoothstep(1.2, 4.5, p.y) * (floor_surface ? 0.0 : 1.0);
		strata *= mix(1.0, 0.45, soot * (0.6 + 0.4 * chips));
		if (floor_surface) {
			// Trodden bone dust and grit pale the den and pen floors.
			float dust = smoothstep(0.78, 0.92, grit) * max(den, pen * 0.6);
			strata = mix(strata, vec3(0.52, 0.47, 0.38), dust * 0.55);
		}
	} else if (expedition_surface) {
		tint = clamp(tint * vec3(2.5, 2.85, 3.03), vec3(0.72), vec3(1.4));
		float flood_gallery = smoothstep(-37.0, -30.0, p.z) * (1.0 - smoothstep(-7.0, -3.0, p.z));
		damp = flood_gallery * smoothstep(0.36, 0.70, broad * 0.8 + chips * 0.2)
			* (1.0 - smoothstep(1.6, 4.1, p.y));
		strata = mix(strata * 1.25, strata * vec3(0.66, 1.03, 1.21), flood_gallery * 0.65);
	}
	ALBEDO = strata * tint * mix(1.0, 0.62, damp);
	if (pillar_surface) {
		EMISSION = ALBEDO * 0.14;
	}
	if (painted_panel) {
		vec2 mural_uv = vec2(0.5 + p.x / 3.05, 1.0 - (p.y - 0.30) / 1.48);
		vec3 pigment = texture(pigments, mural_uv).rgb;
		float ochre_mask = smoothstep(0.046, 0.088, pigment.r - pigment.g * 1.35);
		float chalk_mask = smoothstep(0.26, 0.39, pigment.b);
		float charcoal_mask = 1.0 - smoothstep(0.024, 0.051, pigment.r);
		float blue_mask = smoothstep(0.008, 0.026, pigment.b - pigment.r);
		vec2 inset = smoothstep(vec2(0.0), vec2(0.04), mural_uv)
			* (vec2(1.0) - smoothstep(vec2(0.96), vec2(1.0), mural_uv));
		float paint = max(max(ochre_mask, chalk_mask), max(charcoal_mask, blue_mask))
			* inset.x * inset.y * mix(0.82, 1.0, grit);
		ALBEDO = mix(strata * 1.3, pigment, paint);
		EMISSION = pigment * paint * 0.08;
	}
	ROUGHNESS = mix(0.94, 0.35, damp);
	SPECULAR = mix(0.24, 0.39, damp);
}
