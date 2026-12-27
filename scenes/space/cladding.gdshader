// Circumferential seams, reflective tape and fuel-line rings on the three surfaces of revolution.
shader_type spatial;
render_mode cull_disabled;

uniform int section = 0; // Service module, command module, engine bell.
varying vec3 local;
varying vec3 across;

void vertex() {
	local = VERTEX;
	across = MODELVIEW_NORMAL_MATRIX * vec3(-VERTEX.y, VERTEX.x, 0.0);
}

float grain(vec2 p) {
	vec3 h = fract(vec3(p.x, p.y, p.x) * 0.1031);
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

float flake(vec2 p) {
	vec2 id = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(grain(id),grain(id+vec2(1.,0.)),f.x),
		mix(grain(id+vec2(0.,1.)),grain(id+1.),f.x),f.y);
}

// Retain subpixel seams, attenuating them at a distance.
float seam(float coordinate, float width) {
	float distance_to_edge = abs(fract(coordinate + 0.5) - 0.5);
	float pixel = max(0.0001, fwidth(coordinate));
	return (1.0 - smoothstep(width - 0.5 * pixel, width + 0.5 * pixel, distance_to_edge))
		* min(1.0, width * 2.5 / pixel);
}

void fragment() {
	float angle = atan(local.y, local.x + 0.00001) / TAU;
	float z = local.z;
	vec3 base;
	float rough;
	float tilt;
	float metal;
	if (section == 3) {
		// Charred ablator, exposed patches of foil and vertical rain streaks.
		float a = angle + 0.5;
		float wash = flake(vec2(a*57., z*2.3));
		float ash = flake(vec2(a*120.,z*6.5));
		float streak = flake(vec2(a*292.+ash*1.3,z*2.));
		float pits = flake(vec2(a*321.,z*62.));
		float erosion = wash*0.36 + ash*0.22 + streak*0.27 + pits*0.15;
		float hot = 0.10 * smoothstep(2.2,3.1,z) - 0.11*(1.-smoothstep(0.4,1.2,z));
		float foil = smoothstep(0.63,0.78,erosion + hot);
		float seamline = max(seam(a*18., 0.018),seam((z-0.112)*1.14,0.007));
		float rivet = seam(a*18.+0.049,0.031)*seam(z*13.,0.16);
		float carbon = smoothstep(0.3,0.59,erosion + hot);
		base = mix(vec3(0.026,0.022,0.019),vec3(0.26,0.165,0.094),carbon);
		base = mix(base,vec3(0.37,0.35,0.32),foil)*(0.83+0.31*pits);
		base *= 1.-0.72*seamline;
		base += vec3(0.30,0.27,0.22)*rivet;
		rough = mix(0.81,0.46,foil) - 0.18*(1.-smoothstep(0.65,1.3,z));
		tilt = (streak-0.5)*0.06 + (pits-0.5)*0.05;
		metal = 0.18+foil*0.27;
	} else if (section == 1) {
		// Strips of aluminized tape follow the capsule's taper.
		float tape = angle * 114.0;
		float strip = grain(vec2(floor(tape), 41.0));
		float tile = grain(vec2(floor(tape), floor(z * 3.6+strip*0.7)));
		float bond = 0.34 * seam(tape, 0.042) + 0.23 * seam(z * 3.6+strip*0.7, 0.023);
		float joint = seam((z - 0.2) / 2.25, 0.006);
		float pads = joint * seam(angle * 28.0, 0.11);
		float panel = (0.80 + strip * 0.16 + tile * 0.18) * (1.0 - bond);
		base = mix(vec3(0.61, 0.65, 0.69) * panel, vec3(0.045), joint * 0.75 + pads * 0.25);
		rough = 0.18 + 0.10 * tile;
		metal = 0.87;
		tilt = (strip - 0.5) * 0.034 + (tile - 0.5) * 0.018;
	} else if (section == 2) {
		float rib = seam(z * 9.0, 0.10);
		float throat = smoothstep(-4.55, -3.75, z);
		base = mix(vec3(0.36, 0.32, 0.29), vec3(0.05, 0.044, 0.041), throat);
		base *= 1.0 - rib * 0.45 - 0.3 * seam(angle * 16.0, 0.014) - 0.14*seam(z*85.0,0.12);
		base = mix(base, vec3(0.10,0.064,0.037), smoothstep(0.10,0.95,fract(z*2.25))*0.35);
		rough = 0.46;
		metal = 0.64;
		tilt = 0.008 * sin(angle * 192.0 * PI);
	} else {
		// Aluminum panels and their fastener rows.
		float sector = angle * 12.0;
		float tile = grain(vec2(floor(sector), floor(z + 3.0)));
		float joins = max(seam(sector, 0.009), seam(z + 3.0, 0.009));
		float fasteners = max(seam(sector - 0.032, 0.012),seam(sector+0.032,0.012)) * seam(z * 10.5, 0.1);
		float scuff = flake(vec2(angle*26.0,z*55.0));
		float rim = seam(z+2.976,0.009)+seam(sector+0.015,0.008);
		base = vec3(0.49, 0.5, 0.52) * (0.80 + tile * 0.23 + scuff*0.14) * (1.0 - joins * 0.72 - fasteners * 0.65 + rim*0.19);
		metal = 0.63;
		rough = 0.285 + 0.075 * tile + scuff*0.05;
		tilt = (tile - 0.5) * 0.016;
	}
	if (!FRONT_FACING) {
		base *= 0.075;
	}
	NORMAL = normalize(NORMAL + normalize(across + vec3(0.00001)) * tilt);
	ALBEDO = base;
	METALLIC = metal;
	ROUGHNESS = rough;
	// A cool edge from the planet below, strongest on the reflective tape.
	vec3 ray = reflect(-VIEW, NORMAL);
	float earth = smoothstep(0.13, 0.2, -ray.y) * (1.0 - smoothstep(0.22, 0.67, -ray.y));
	float fresnel = pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 3.0);
	// A curved, broken horizon and a thin reflected solar edge across the foil.
	float horizon = ray.y + 0.28 - 0.28*ray.x*ray.x;
	float stripe = exp(-abs(horizon)*24.0);
	float glint = pow(max(0.0,dot(ray,normalize(vec3(-.32,.62,.72)))),26.);
	float reflection = section == 1 ? 1.0 : (section == 3 ? 0.05 : 0.3);
	EMISSION = vec3(0.43, 0.66, 1.0) * (earth * 0.18 + fresnel * 0.23) * base * metal;
	EMISSION += (vec3(.64,.79,1.)*stripe*.7 + vec3(1.,.88,.69)*glint*.8) * reflection*base;
}
