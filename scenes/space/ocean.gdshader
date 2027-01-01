// Pacific wind sea. The resolving power of the mesh falls with range. Finer
// capillary waves live in the normal field and gradually blend into roughness.
shader_type spatial;

uniform float elapsed;
uniform float splash = -1.0;
uniform float cell_size = 12.46;
uniform sampler2D turbulence : repeat_enable, filter_linear_mipmap;
uniform bool spray = false;
varying vec2 position;
varying vec2 gradient;
varying float peak;
varying float ring;
varying float shadow;

const vec4 SWELLS[5] = vec4[5](
	vec4(0.95, 0.31, 47.0, 0.22), vec4(-0.42, 0.91, 24.0, 0.20), vec4(0.71, -0.7, 11.0, 0.13),
	vec4(0.8, 0.6, 6.5, 0.10), vec4(-0.27, 0.96, 4.1, 0.056)
);

void vertex() {
	gradient = vec2(0.0);
	ring = 0.0;
	shadow = 0.0;
	peak = 0.0;
	position = vec2(0.0);
	if (spray) {
		// Impact throws out a crown of discrete drops on ballistic arcs.
		vec4 seed = INSTANCE_CUSTOM;
		float t = splash * 5.28 - seed.w * 0.27;
		float a = seed.x * TAU;
		vec2 dir = vec2(cos(a), sin(a));
		float v = 2.8 + seed.y * 4.7 + cos(9.0 * a) * 0.85;
		float h = 0.15 + t * (v - 4.905 * t);
		float size = mix(0.009, 0.042, seed.z * seed.z) * step(0.0,t) * smoothstep(-0.15, 0.35, h);
		VERTEX *= vec3(size, size * (1.0 + 0.21 * abs(v - 9.81 * t)), size);
		VERTEX.xz += dir * (1.8 + seed.w * 0.55 + t * (2.2 + 3.5 * seed.z));
		VERTEX.y += h;
	} else {
		vec2 norm = VERTEX.xz / 2000.0;
		VERTEX.xz *= 0.0125 + 0.9875 * norm * norm;
		position = VERTEX.xz;
		// Fade swells as their wavelength falls below the local mesh resolution.
		// This keeps the distant ocean from reflecting the sun in a grid.
		vec2 spacing = cell_size * (0.0125 + 2.9625 * norm * norm);
		for (int i = 0; i < 5; i++) {
			vec2 dir = SWELLS[i].xy;
			float k = TAU / SWELLS[i].z;
			float phase = dot(position, dir) * k - elapsed * sqrt(9.81 * k);
			float amplitude = SWELLS[i].w * (1.0 - smoothstep(0.94, 2.75, k * length(dir * spacing)));
			float s = sin(phase);
			float c = cos(phase);
			VERTEX.y += s * amplitude;
			VERTEX.xz += dir * c * amplitude * 0.68;
			gradient += dir * c * amplitude * k;
			peak += s * amplitude * k;
		}
		float radius = length(position);
		if (splash >= 0.0 && radius < 28.0) {
			float t = sqrt(splash);
			float front = radius - mix(1.78, 13.5, t);
			float lobes = sin(position.x * 4.0 + position.y * 2.0) * sin(position.y * 4.0);
			float amp = (0.38 + 0.48 * exp(-splash * 12.0)) * (1.0 - t);
			float width = 0.45 + t;
			float pulse = exp(-front * front / width);
			VERTEX.y += amp * pulse * (1.0 + 0.45 * lobes);
			gradient -= position / max(radius, 0.01) * (2.0 * front / width) * amp * pulse;
			ring = front;
			shadow = 1.0 - smoothstep(1.2, 2.9, length(position - vec2(0.54,0.36)));
		}
	}
}

void fragment() {
	if (spray) {
		ALBEDO = vec3(0.56, 0.69, 0.75);
		ROUGHNESS = 0.23;
		EMISSION = vec3(0.23, 0.29, 0.34);
	} else {
		vec2 along = vec2(0.82, 0.57);
		vec2 across = vec2(-along.y, along.x);
		vec2 uv = vec2(dot(position, along), dot(position, across));
		vec2 drift = uv + vec2(-elapsed * 0.43, elapsed * 0.12);
		float chop = texture(turbulence, drift * 0.018).r;
		float small = texture(turbulence, drift.yx * 0.09 + vec2(-elapsed * 0.022,0.23)).r;
		float capillary = texture(turbulence, drift * vec2(0.4,0.24)).r;
		vec2 cross_sea = vec2(texture(turbulence, drift * 0.0037).r, texture(turbulence, drift.yx * 0.0061).r) - 0.5;
		vec2 slope = gradient;
		float k = 2.75;
		float amount = 0.115;
		for (int i = 0; i < 6; i++) {
			float phase = dot(position, along) * k - elapsed * sqrt(9.81 * k);
			float amplitude = amount / (1.0 + fwidth(phase) * 0.45);
			slope += along * cos(phase + chop * 2.4 + 6.2 * dot(along, cross_sea)) * amplitude;
			along = mat2(vec2(0.39, 0.92), vec2(-0.92, 0.39)) * along;
			amount *= 0.83;
			k *= 1.66;
		}
		float distance_mask = 1.0 - smoothstep(14.0,115.0,length(position));
		slope += vec2(small - 0.5, capillary - 0.5) * 0.37 * distance_mask;
		slope *= 1.0 + peak * 0.29;
		NORMAL = mat3(VIEW_MATRIX) * normalize(vec3(-slope.x, 1.0, -slope.y));
		float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float bubbles = 0.45 * chop + 0.32 * small + 0.23 * capillary;
		float crest = smoothstep(0.92,1.18,peak * 0.88 + bubbles);
		if (splash >= 0.0 && length(position) < 21.0) {
			float radius = length(position);
			float front = ring + (chop - 0.5) * 2.1;
			float band = exp(-abs(front) * 0.88);
			float wake = (1.0 - smoothstep(-1.5, 0.3, front)) * exp(-radius * 0.135);
			float contact = 1.0 - smoothstep(1.35, 2.65, radius);
			float churn = (band + 0.95 * wake) * (1.0 - splash * 0.77) + contact * 0.66;
			crest = max(crest, smoothstep(0.68, 1.10, bubbles + churn * 0.64));
			crest += (1.0 - crest) * 0.21 * churn;
		}
		float scatter = smoothstep(-0.18, 0.54, peak + 0.18 * small);
		vec3 water = mix(vec3(0.001, 0.013, 0.026), vec3(0.008, 0.065, 0.089), scatter);
		water += vec3(0.005, 0.024, 0.06) * pow(1.0 - facing, 3.0);
		ALBEDO = mix(water * (1.0 - shadow * 0.77), vec3(0.62, 0.78, 0.81), crest);
		ROUGHNESS = mix(0.30 - distance_mask * 0.085 + small * 0.067, 0.68, crest);
		SPECULAR = 0.26 * (1.0 - shadow * 0.7);
	}
}
