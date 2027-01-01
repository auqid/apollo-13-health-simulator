// Incandescent shock layer wrapping from the bow of Odyssey into its turbulent wake.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float strength;
uniform float progress;
varying float distance_aft;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 uv) {
	vec2 p = floor(uv);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(uv));
	return mix(mix(hash(p), hash(p + vec2(1, 0)), f.x),
		mix(hash(p + vec2(0, 1)), hash(p + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	distance_aft = VERTEX.z;
}

void fragment() {
	float z = max(distance_aft, 0.0);
	vec2 stream = vec2(UV.x * 40.0, z * 0.65 - progress * 34.0);
	stream.x += 1.2 * noise(stream * vec2(0.5, 0.63)) * smoothstep(0.0, 6.0, z);
	float trails = noise(stream) * 0.55 + noise(stream * vec2(4.0, 1.3)) * 0.32 + noise(stream * vec2(12.0, 2.0)) * 0.13;
	float bow = exp(-z * 1.75);
	float flow = mix(pow(trails, 2.0), 0.9, bow);
	float lobe = 1.0 - abs(dot(VIEW, NORMAL));
	float edge = smoothstep(0.04, 0.4, 1.0 - lobe);
	float heat = clamp(bow + trails * 0.75 - z * 0.053, 0.0, 1.0);
	vec3 plasma = mix(vec3(1.0, 0.08, 0.018), vec3(1.0, 0.33, 0.05), heat);
	plasma = mix(plasma, vec3(1.0, 0.89, 0.61), smoothstep(0.65, 1.0, heat));
	ALBEDO = plasma * (1.7 + 1.5 * lobe);
	ALPHA = strength * edge * flow * (1.0 - smoothstep(0.0, 10.0, z)) * (0.45 + 0.55 * lobe);
}
