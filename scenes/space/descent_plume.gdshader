// Aquarius's descent engine. Integrate emission through a small box in nozzle space.
// The hot, narrow core and cooler expanding gas share a common flow field.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform float throttle = 0.0;
uniform float clock_s = 0.0;
uniform vec3 half_size;
varying vec3 local_position;
varying vec3 eye;

void vertex() {
	local_position = VERTEX;
	eye = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

void fragment() {
	// The box's back wall is the nozzle plane. Integrate to the ray's exit face.
	vec3 ray = normalize(local_position - eye);
	vec3 limit = (half_size - sign(ray) * local_position) / max(abs(ray), vec3(0.00001));
	float stride = min(limit.x, min(limit.y, limit.z)) / 18.0;
	vec3 point = local_position + vec3(0.0, 0.0, half_size.z) + ray * stride * 0.5;
	float length_m = mix(2.0, 12.0, sqrt(throttle));
	vec3 radiance = vec3(0.0);
	for (int i = 0; i < 18; i++) {
		float z = max(point.z, 0.0);
		float age = z / length_m;
		float width = 0.71 + z * (0.21 + throttle * 0.07);
		vec2 radial = point.xy / width;
		float phase = z * 2.8 - clock_s * 9.0;
		// A low-contrast wave advects away from the nozzle. No strobing.
		float drift = sin(phase + radial.y * 6.0) * cos(phase * 0.65 + radial.x * 8.0);
		float r2 = dot(radial, radial) * (1.0 + drift * 0.19);
		float envelope = (1.0 - smoothstep(0.08, 1.0, age)) * exp(-1.15 * age);
		float core = exp(-3.5 * r2 - 4.1 * age) * 4.2;
		float hot_gas = exp(-1.9 * r2 - 1.9 * age) * 0.87;
		float halo = exp(-1.25 * r2) * 0.28;
		vec3 emission = vec3(1.0, 0.92, 0.76) * core + vec3(1.0, 0.4, 0.105) * hot_gas;
		emission += mix(vec3(0.96, 0.18, 0.025), vec3(0.25, 0.38, 0.92), age) * halo;
		radiance += emission * envelope * (1.0 + 0.08 * drift) / width;
		point += ray * stride;
	}
	ALBEDO = radiance * stride * (0.3 + 0.72 * throttle);
	ALPHA = smoothstep(0.0, 0.12, throttle);
}
