// LRO terrain with a grazing-angle lunar reflectance model, or Earth seen through the atmosphere.
shader_type spatial;
render_mode ambient_light_disabled, shadows_disabled;

uniform sampler2D surface_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D elevation : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform bool lunar = false;
varying vec3 sphere_normal;

void vertex() {
	sphere_normal = MODELVIEW_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 color = texture(surface_map, UV).rgb;
	if (lunar) {
		// Central differences in the 16 px/degree height field. One texel at
		// the equator is about 1.9 km, the full height range about 32.8 km.
		vec2 texel = 1.0 / vec2(textureSize(elevation, 0));
		vec2 step_uv = max(texel, fwidth(UV) * 0.65);
		vec2 slope = vec2(
			texture(elevation, UV + vec2(step_uv.x, 0.0)).r - texture(elevation, UV - vec2(step_uv.x, 0.0)).r,
			texture(elevation, UV + vec2(0.0, step_uv.y)).r - texture(elevation, UV - vec2(0.0, step_uv.y)).r
		) * texel / step_uv;
		slope.x /= max(sin(UV.y * PI), 0.3);
		NORMAL_MAP = 0.5 + 0.5 * normalize(vec3(-slope * 13.5, 1.0));
		ALBEDO = color * vec3(0.43, 0.47, 0.55);
	} else {
		// Separate deep water from land and ice by the relative blue signal.
		float water = smoothstep(0.002, 0.07, color.b - color.r);
		color += water * vec3(0.002, 0.024, 0.1);
		ALBEDO = color * vec3(0.62, 0.72, 0.82);
	}
	EMISSION = ALBEDO * vec3(0.003, 0.005, 0.011);
}

void light() {
	float sun = dot(normalize(sphere_normal), LIGHT);
	float incidence = max(dot(NORMAL, LIGHT), 0.0);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (lunar) {
		float scatter = incidence / max(incidence + facing, 0.07);
		float daylight = smoothstep(-0.028, 0.04, sun);
		DIFFUSE_LIGHT += mix(incidence, scatter, 0.55) * daylight * LIGHT_COLOR / PI;
	} else {
		float sunlit = smoothstep(-0.11, 0.22, sun);
		float rim = pow(1.0 - facing, 2.6);
		float scattering = 0.043 + rim * 0.35 + 0.075 * (1.0 - facing);
		DIFFUSE_LIGHT += max(incidence, 0.02) * sunlit * LIGHT_COLOR / PI;
		SPECULAR_LIGHT += vec3(0.08, 0.33, 1.0) * scattering * sunlit * LIGHT_COLOR / PI;
	}
}
