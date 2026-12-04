shader_type sky;
// Witzkrieg's overcast (the art pass, 2 Dec 2026): a low, layered rain sky, not
// a flat plate. Three cloud layers drift at different speeds: a high, pale
// broad sheet; heavy grey masses with darker undersides; low scud racing
// under them. Brighter and hazier toward the horizon, a faint brightening
// where the sun is behind it all. A stand-in for an overcast HDRI panorama
// (none in the project, and Poly Haven is not reachable from here: listed in
// docs/witzkrieg/ART_DIRECTION.md as a missing asset).

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 zenith : source_color = vec3(0.33, 0.35, 0.36);
uniform vec3 horizon : source_color = vec3(0.60, 0.62, 0.60);
uniform vec3 cloud_light : source_color = vec3(0.60, 0.62, 0.62);
uniform vec3 cloud_dark : source_color = vec3(0.17, 0.18, 0.19);
uniform vec3 ground : source_color = vec3(0.24, 0.24, 0.22);
uniform vec3 glow_dir = vec3(0.25, 0.42, -0.87);
uniform float glow = 0.1;
uniform float energy = 1.0;
uniform vec2 wind = vec2(0.004, 0.0015);
// (Andrew, 3 Dec, the opening) more defined cloud: crisper edges to the masses
// and bellies (0: as before), and more contrast between them (1: as before)
uniform float crisp = 0.0;
uniform float cloud_contrast = 1.0;
// (4 Dec pm, the opening) how much of the sky the heavy masses cover (0: as
// before), and how dark they are between the lit sheets and the bellies (0.4: as before)
uniform float cover = 0.0;
uniform float mass_dark = 0.4;
// the noise's contrast before the masses are cut from it (1: as before): the
// five-octave noise varies little, so low in the sky every mass ran together
uniform float cloud_gain = 1.0;

// fractal noise, each octave turned and shifted so the texture's tiling never lines up
float fbm(vec2 p) {
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float a = 0.0;
	float w = 0.5;
	for (int i = 0; i < 5; i++) {
		vec4 n = texture(noise_tex, p);
		a += (i % 2 == 0 ? n.r : n.g) * w;
		p = rot * p * 2.07 + vec2(0.37, 0.71);
		w *= 0.5;
	}
	return a / 0.96875;
}

void sky() {
	vec3 d = EYEDIR;
	float h = clamp(d.y, 0.0, 1.0);
	vec2 p = d.xz / (h + 0.14);
	float t = TIME;
	mat2 r1 = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94));
	mat2 r2 = mat2(vec2(0.57, 0.82), vec2(-0.82, 0.57));
	float l1 = fbm(p * 0.13 + t * wind);
	float l2 = fbm(r1 * p * 0.29 + t * wind * 1.8 + vec2(3.1, 1.7));
	float l3 = fbm(r2 * p * 0.71 + t * wind * 3.2 + vec2(7.7, 2.3));
	l1 = (l1 - 0.5) * cloud_gain + 0.5;
	l2 = (l2 - 0.5) * cloud_gain + 0.5;
	l3 = (l3 - 0.5) * cloud_gain + 0.5;
	vec3 base = mix(horizon, zenith, pow(h, 0.55));
	float sheet = smoothstep(0.25, 0.75, l1);
	float mass = smoothstep(0.38 + 0.1 * crisp - cover, 0.68 - 0.12 * crisp - cover, l2 * 0.65 + l1 * 0.35);
	float under = smoothstep(0.48 + 0.08 * crisp - cover * 0.8, 0.74 - 0.1 * crisp - cover * 0.8, l2 * 0.5 + l3 * 0.5);
	float scud = smoothstep(0.52, 0.78, l3) * (0.3 + 0.7 * h);
	// light sheets between, heavy grey masses with dark bellies, scud below
	vec3 c = mix(base, cloud_light, sheet * 0.45);
	c = mix(c, mix(cloud_light, cloud_dark, mass_dark), mass * 0.8);
	c = mix(c, cloud_dark, under * 0.8 * (0.4 + 0.6 * h));
	c = mix(c, cloud_dark * 1.1, scud * 0.45);
	c = max((c - vec3(0.42)) * cloud_contrast + vec3(0.42), vec3(0.0));
	c += vec3(pow(max(dot(d, normalize(glow_dir)), 0.0), 5.0) * glow);
	c = mix(c, horizon, pow(1.0 - h, 7.0) * 0.85);
	if (d.y < 0.0) {
		c = mix(c, ground, smoothstep(0.0, 0.08, -d.y));
	}
	COLOR = c * energy;
}
