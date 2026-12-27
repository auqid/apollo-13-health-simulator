// Shallow curved instrument covers. The two soft highlights follow the view
// direction in the face's own tangent frame, independently of cabin attitude.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

void fragment() {
	vec2 face = UV * 2.0 - 1.0;
	float r2 = dot(face, face);
	vec2 slope = vec2(dot(VIEW, TANGENT), -dot(VIEW, BINORMAL));
	vec2 ray = face - slope * 0.82;
	float rim = smoothstep(0.55, 0.96, r2) * (1.0 - smoothstep(0.96, 1.0, r2));
	float edge = 1.0 - smoothstep(0.96, 1.0, r2);
	float arc = ray.y + 0.15 * ray.x + 0.32 * ray.x * ray.x;
	float sky = 1.0 - smoothstep(-0.69, -0.22, arc);
	float strip = 1.0 - smoothstep(0.02, 0.09, abs(arc + 0.69));
	float hood = (1.0 - smoothstep(-0.65, 0.45, ray.x)) * (1.0 - smoothstep(0.5, 1.0, r2));
	float bounce = max(0.0, face.y - 0.6);
	ALBEDO = vec3(0.57,0.75,1.0) * ((0.027 * sky + 0.06 * strip) * hood + 0.013 * rim)
		+ vec3(1.0,0.71,0.34) * (0.044 * bounce * rim);
	ALPHA = edge;
}
