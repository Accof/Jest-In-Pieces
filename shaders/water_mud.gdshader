shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_always;
// Standing water after the rain: opaque, muddy brown-grey, mostly calm,
// a slow shiver of wind across it, soft where it meets the mud.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear;
uniform vec3 colour : source_color = vec3(0.15, 0.135, 0.12);   // dark, muddy: it shows the sky by reflection, not by colour
uniform vec3 deep : source_color = vec3(0.075, 0.07, 0.065);
uniform float wind = 0.012;
instance uniform float round = 0.0;       // 1: a disc (shell-hole water), fading at its edge
uniform float rain = 0.0;                 // (Witzkrieg) rain rings: 0 none (the Front), 1 steady

// (Witzkrieg, 2 Dec) Rain falling on standing water: rings spreading from
// where drops land, a fresh place each time. `rain` 0 (the default, the
// Drowned Front) leaves the water exactly as it was.
vec2 rr_hash(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}
// the slope (world xz) the rings put on still water at p (m)
vec2 rain_rings(vec2 p, float t) {
	vec2 g = vec2(0.0);
	for (int layer = 0; layer < 2; layer++) {
		float cell = layer == 0 ? 0.42 : 0.27;
		float rate = layer == 0 ? 0.85 : 1.15;
		vec2 q = p / cell + float(layer) * 13.7;
		vec2 i0 = floor(q);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 c = i0 + vec2(float(i), float(j));
				vec2 h = rr_hash(c);
				float tt = t * rate + h.x * 9.0;
				float age = fract(tt);
				vec2 ctr = c + 0.15 + 0.7 * rr_hash(c + 17.31 * floor(tt) + 3.7);
				vec2 d = q - ctr;
				float r = length(d);
				float x = (r - age * 1.1) * 7.0;
				float env = (1.0 - age) * (1.0 - age) * step(abs(x), 3.14159);
				g += (d / max(r, 0.001)) * cos(x) * env * (0.5 + 0.5 * cos(x * 0.5));
			}
		}
	}
	return g * 0.5;
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 t = vec2(TIME * wind, TIME * wind * 0.6);
	float a = texture(noise_tex, wp.xz * 0.35 + t).b;
	float b = texture(noise_tex, wp.xz * 0.9 - t * 1.7).b;
	vec3 n = normalize(vec3((a - 0.5) * 0.06 + (b - 0.5) * 0.03, 1.0, (b - 0.5) * 0.06 - (a - 0.5) * 0.03));
	if (rain > 0.0) {
		vec2 rg = rain_rings(wp.xz, TIME) * rain;
		n = normalize(n + vec3(rg.x, 0.0, rg.y) * 0.35);
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// how deep the water is here: the mud under it from the depth buffer
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 ndc = vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	vec4 vpos = INV_PROJECTION_MATRIX * ndc;
	vpos.xyz /= vpos.w;
	float depth = clamp((VERTEX.z - vpos.z), 0.0, 1.0);
	ALBEDO = mix(colour, deep, smoothstep(0.02, 0.25, depth));
	ROUGHNESS = 0.16;      // the sky in it, but no hard white sun spot
	SPECULAR = 0.32;
	ALPHA = smoothstep(0.0, 0.05, depth) * 0.97;
	if (round > 0.5) {
		float r = length(UV - 0.5) * 2.0;
		ALPHA *= 1.0 - smoothstep(0.75, 1.0, r);
	}
}

// Direct light by hand: the sun is behind cloud, so the water takes a soft
// sheen from it, never a hard white spot (the stock GGX peak on a smooth
// surface blew out to a disc). The sky reflection itself is untouched.
void light() {
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += ndl * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(VIEW + LIGHT);
	float sheen = pow(clamp(dot(NORMAL, h), 0.0, 1.0), 40.0) * 0.05;
	SPECULAR_LIGHT += sheen * ATTENUATION * LIGHT_COLOR / PI;
}

