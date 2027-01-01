// Two concentric shells scatter sunlight just above Earth's daylit horizon.
shader_type spatial;
render_mode blend_add, depth_draw_never, ambient_light_disabled, shadows_disabled;

uniform float horizon;
uniform float intensity;

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float relative = facing / horizon;
	float density = pow(clamp(relative, 0.0, 1.0), 3.5) * exp(-max(0.0, relative - 1.0) * 3.2);
	ALBEDO = mix(vec3(0.02, 0.17, 0.95), vec3(0.3, 0.72, 1.0), density);
	ALPHA = density * intensity;
}

void light() {
	float day = smoothstep(-0.18, 0.36, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += day * LIGHT_COLOR / PI;
}
