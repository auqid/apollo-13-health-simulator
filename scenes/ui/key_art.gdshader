shader_type canvas_item;
render_mode unshaded;

uniform float aspect = 1.7778;
uniform float shade = 0.0;
uniform float seconds = 0.0;

float hash(vec2 p) {
	vec3 p3 = fract(p.xyx * vec3(.1031,.1030,.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// A sparse, slow star field, confined to open sky.
float sky(vec2 coord, float density) {
	vec2 tile = coord * density;
	vec2 cell = floor(tile);
	float lum = hash(cell);
	vec2 off = vec2(hash(cell+0.4), hash(cell+2.1)) * 0.8 + 0.1;
	float dist = length(fract(tile)-off) / density;
	return pow(lum, 7.0) * (0.52 + 0.1*sin(seconds*0.85+lum*100.0)) * exp(-dist*1350.0);
}

varying float modulation;

void vertex() { modulation = COLOR.a; }

void fragment() {
	vec2 uv = UV;
	// Preserve the spacecraft at 16:10, 4:3 and ultrawide aspect ratios.
	float image_ratio = 1.77778;
	uv.y = (uv.y-0.5)*image_ratio/aspect + 0.5;
	if (aspect > image_ratio) {
		uv = (UV-vec2(0.5))*vec2(aspect/image_ratio,1.0)+0.5;
	}
	vec2 crop = clamp(uv,vec2(0.001),vec2(.999));
	vec3 photo = texture(TEXTURE, crop).rgb;
	float edge = length(uv-crop);
	photo *= exp(-edge*17.0);
	float vignette = 1.0-smoothstep(0.45,0.82,length(UV-vec2(.56,.45)));
	float bottom = 1.0 - 0.91*smoothstep(0.78,1.04,UV.y);
	vec2 point = vec2(UV.x*aspect, UV.y);
	float sky_mask = 1.0 - smoothstep(.31,.47,uv.x);
	float stars = sky(point, 37.) + sky(point, 75.)*0.45;
	float light = exp(-2.6*length(point-vec2(.20,.65)));
	vec3 deep = vec3(.004,.009,.017) + vec3(.03,.052,.076)*light;
	float grain = hash(floor(FRAGCOORD.xy) + floor(seconds * 12.0)) - 0.5;
	vec3 base = (photo * (0.55 + 0.45*vignette) * bottom) + deep + stars * sky_mask * bottom;
	COLOR.rgb = mix(base, vec3(.012,.026,.044), shade) + grain*0.017;
	COLOR.a = modulation;
}
