// Ribbed nylon gores. While loaded, keep each line attachment at the skirt
// fixed and let the fabric billow between them. After release it gathers up.
shader_type spatial;
render_mode cull_disabled;

uniform vec4 orange : source_color;
uniform vec4 white : source_color;
uniform float collapse = 0.0;
uniform float elapsed;
varying float wet;

void vertex() {
	float a = UV.x * TAU;
	float rib = 0.5 - 0.5 * cos(a * 32.0);
	float fold = sin(a * 6.0 + UV.y * 5.0 + elapsed) * cos(a * 3.0);
	float bellow = sin(a * 4.0 + elapsed * 2.7 + UV.y * 3.0);
	float amplitude = length(VERTEX.xy);
	VERTEX.xy *= 1.0 + (0.024 + 0.009 * bellow) * rib + collapse * (fold * 0.16 - UV.y * 0.19);
	VERTEX.z += amplitude * (collapse * fold * 0.38 + 0.038 * rib);
	float wave = sin(a * 15.0 + elapsed * 1.7) * sin(a * 5.0 + UV.y * 0.83);
	VERTEX.z += amplitude * wave * 0.16 * collapse;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wet = 1.0 - smoothstep(-0.25, 0.66, world.y);
	float ripple = sin(world.x * 0.6 - elapsed * 2.4) * cos(world.z * 0.8 + elapsed * 2.0);
	VERTEX.z += wet * ripple * 2.6;
}

void fragment() {
	float angle = UV.x * TAU;
	float line = 0.5 + 0.5 * cos(angle * 32.0);
	float seam = smoothstep(0.88, 1.0, 0.5 + 0.5 * cos(UV.y * TAU * 10.0));
	float thread = 0.5 + 0.5 * sin(angle * 96.0 + sin(UV.y * 34.0 + angle * 19.0));
	float scallop = sin(angle * 32.0) * 0.11;
	float band = fract(UV.x * 4.0);
	vec3 cloth = mix(orange.rgb, white.rgb, step(0.5, band));
	float edge = 1.0 - smoothstep(0.0, 0.042, min(UV.y, 1.0 - UV.y));
	float shade = 1.0 - 0.17 * line - 0.13 * seam - 0.22 * pow(line, 9.0) - 0.18 * edge;
	shade += scallop + 0.045 * thread - 0.32 * wet;
	shade *= 0.87 + 0.13 * sin(UV.y * PI);
	ALBEDO = cloth * shade;
	ROUGHNESS = 0.85 - wet * 0.47;
	EMISSION = cloth * shade * (FRONT_FACING ? 0.05 : 0.13);
}
