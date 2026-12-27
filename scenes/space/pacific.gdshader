// Broad banks of trade-wind cloud above the Pacific, projected on two high layers.
shader_type sky;

float hash(vec2 p) {
	vec3 v = fract(p.xyx * 0.1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float field(vec2 p) {
	vec2 cell = floor(p);
	vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1, 0)), t.x),
		mix(hash(cell + vec2(0, 1)), hash(cell + vec2(1, 1)), t.x), t.y);
}

float cloud(vec2 p) {
	float value = 0.0;
	float weight = 0.53;
	for (int i = 0; i < 6; i++) {
		value += field(p) * weight;
		p = mat2(vec2(1.62, 1.23), vec2(-1.23, 1.62)) * p;
		weight *= 0.5;
	}
	return value;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = max(d.y, 0.0);
	float sun = max(dot(d, normalize(vec3(-0.94, 0.8, -0.34))), 0.0);
	vec3 haze = vec3(0.32, 0.455, 0.59) + vec3(0.20, 0.15, 0.11) * pow(sun, 6.0);
	vec3 color = mix(haze, vec3(0.022, 0.105, 0.26), 1.0 - exp(-h * 5.2));
	if (h > 0.0) {
		// The high, wispy veil uses a horizontal projection. The lower banks
		// are projected on a shallow dome so they retain height at the horizon.
		vec2 p = d.xz / (h + 0.17);
		float veil = smoothstep(0.53, 0.81, cloud(p * vec2(1.9, 3.3) + 71.3));
		vec2 q = vec2(d.x - d.z, h * 1.28) * 4.3 + d.xz * 0.58;
		q += vec2(0.19, 0.25) * field(q * 2.1);
		float bank = cloud(q + vec2(2.3, -1.37));
		float vapor = smoothstep(0.54, 0.68, bank);
		float lift = smoothstep(0.52, 0.81, bank - 0.095 * field(q * 5.0));
		vec3 cumulus = mix(vec3(0.26,0.34,0.45),vec3(0.87,0.86,0.81),lift);
		cumulus += vec3(0.14,0.125,0.08) * smoothstep(0.4,0.7,bank) * sun;
		color = mix(color, vec3(0.75, 0.83, 0.95), 0.24 * veil * smoothstep(0.0, 0.35, h));
		color = mix(color, cumulus, vapor * smoothstep(0.0, 0.135, h));
		color += vec3(1.0, 0.88, 0.69) * (0.14 * pow(sun, 12.0) + 0.9 * pow(sun, 138.0));
	}
	COLOR = mix(vec3(0.018, 0.055, 0.097), color, smoothstep(-0.15, 0.0, d.y));
}
