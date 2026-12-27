// Flight dynamics plotting plane. Draw in world units so the grid follows the route.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

uniform vec2 earth;
uniform vec2 moon;
varying vec2 chart;

void vertex() {
	chart = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float ring(vec2 delta, float radius) {
	float dist = length(delta) - radius;
	return 1.0 - smoothstep(0.0, 1.1 * fwidth(dist), abs(dist));
}

void fragment() {
	vec2 cell = abs(fract(chart / 1.5 + 0.5) - 0.5);
	vec2 line = 1.0 - smoothstep(vec2(0.0), fwidth(chart) * 0.72, cell);
	float grid = max(line.x, line.y);
	float tick = max(line.x * step(cell.y, 0.035), line.y * step(cell.x, 0.035));
	float ranges = ring(chart - earth, 2.4) + ring(chart - moon, 1.65);
	float fade = 1.0 - smoothstep(0.48, 1.15, length(chart / vec2(19.0, 9.0)));
	ALBEDO = vec3(0.18, 0.33, 0.47);
	ALPHA = (0.01 + 0.066 * grid + 0.14 * tick + 0.26 * ranges) * fade;
}
