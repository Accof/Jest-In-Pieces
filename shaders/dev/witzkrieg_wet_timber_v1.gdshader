shader_type spatial;
// (dev) The first proposed timber material (2 Dec, commit 3b878d3), kept for the
// controlled comparison only. The game uses shaders/witzkrieg_wet_timber.gdshader.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Witzkrieg's rain-saturated timber (2 Dec 2026, Andrew's material review):
// the supplied (Tripo) timber models, old, rough and soaked, not varnished.
//
// The model's own PBR maps are the foundation and stay in charge:
//   albedo     its colour, untouched by any blanket desaturation
//   roughness  its own map (glTF G), modified only where water is
//   normal     its own map, at full strength except under a water film
// Two things are added:
//   detail     the trench's rough_wood scan, tiled ~1 m in the wood's own
//              metres along the grain (boards horizontal, posts vertical): a
//              model stretched over a 6 m wall has ~260 texels per metre,
//              which goes soft at arm's length; the scan puts the grain, the
//              cracks and the fibres back
//   wetness    in masks, never everywhere:
//     soak     water in the wood: darker and a little richer, more so in the
//              cracks and low down; multiplied in, so the grain keeps its
//              contrast
//     damp     the rest of the roughness falls only a little (rough wood that
//              is wet is still rough)
//     film     standing or running water: runs down the face, the cracks
//              near the ground, upward faces and a few small scattered
//              patches; only here does roughness drop far and the normal
//              detail soften (water filling the texture)
// Per-instance: MultiMesh colour (rgb a tint, a how much) and custom data (a
// clip in model x, as witzkrieg_wet_pbr).

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mr_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;    // glTF: G roughness, B metal
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_strength = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float saturation = 1.0;
uniform float darken = 1.0;
uniform float rough_scale = 1.0;
uniform float metal_scale = 1.0;

// the detail scan (art/trench/pbr/rough_wood): grain along its texture's V
uniform sampler2D detail_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_ard : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;  // R ao, G rough, B height
uniform float detail_tile = 1.0;              // metres per repeat
uniform float detail_albedo_mix = 0.85;        // how much of the scan's light and dark comes through
uniform float detail_lum_mean = 0.133;        // the scan's mean linear luminance (measured)
uniform float detail_normal_strength = 1.4;
uniform float detail_rough_mix = 0.6;
uniform float detail_ao_mix = 0.5;
// the posts in model x (left, right edges): their grain runs up, the boards' along
uniform vec2 posts[5];
uniform int post_count = 0;

// wetness
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float wet_soak_dark : hint_range(0.0, 1.0) = 0.55;    // albedo multiplier where fully soaked
uniform float wet_soak_sat : hint_range(0.0, 1.0) = 0.2;      // extra saturation where soaked
uniform float wet_damp_drop : hint_range(0.0, 0.5) = 0.06;    // roughness fall where only damp
uniform float wet_film : hint_range(0.0, 1.0) = 0.6;         // how much water film there is
uniform float wet_film_rough : hint_range(0.0, 1.0) = 0.3;   // roughness under a film
uniform float wet_film_flatten : hint_range(0.0, 1.0) = 0.55; // normal detail lost under a film
uniform float wet_streaks : hint_range(0.0, 1.0) = 0.7;
uniform float wet_ground_band = 0.9;
uniform float wet_mud_stain : hint_range(0.0, 1.0) = 0.0;
uniform vec3 wet_mud_col : source_color = vec3(0.13, 0.10, 0.07);
uniform sampler2D wet_noise : filter_linear_mipmap, repeat_enable;

// "near the ground" from the trench's sky texture, as witzkrieg_wet_pbr
uniform sampler2D sky_tex : filter_linear, repeat_disable;
uniform bool sky_on = false;
uniform vec2 sky_origin = vec2(0.0);
uniform vec2 sky_size = vec2(1.0);
uniform float ground_y = -2.2;
uniform float sky_floor = 0.35;
uniform float sky_occlusion = 0.0;

varying vec3 wpos;
varying vec3 wnrm;
varying vec3 mpos;
varying vec3 mnrm;
varying vec3 mscale;
varying vec3 vax;     // the model's axes in view space
varying vec3 vay;
varying vec3 vaz;
varying vec4 inst;
varying vec4 clip;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	mpos = VERTEX;
	mnrm = NORMAL;
	mscale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vax = normalize((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	vay = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vaz = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	inst = COLOR;
	clip = INSTANCE_CUSTOM;
}

// one plane of the detail: uv in metres/tile; u_ax, v_ax the model axes the
// texture's U and V run along. Returns the sample in `alb`, `ard` and the
// normal's model-space tilt (from the GL normal: red -dh/du, green +dh/dv-down)
void detail_plane(vec2 uv, vec3 u_ax, vec3 v_ax, float wgt, inout vec3 alb, inout vec3 ard, inout vec3 tilt) {
	alb += texture(detail_albedo, uv).rgb * wgt;
	ard += texture(detail_ard, uv).rgb * wgt;
	vec2 n = texture(detail_normal, uv).rg * 2.0 - 1.0;
	tilt += (u_ax * n.x - v_ax * n.y) * wgt;
}

void fragment() {
	if (clip.z > 0.5 && (mpos.x < clip.x || mpos.x > clip.y)) {
		discard;
	}
	// --- the model's own maps ---
	vec3 alb = texture(albedo_tex, UV).rgb * tint;
	if (saturation != 1.0) {
		float l0 = dot(alb, vec3(0.299, 0.587, 0.114));
		alb = mix(vec3(l0), alb, saturation);
	}
	alb *= darken;
	alb = mix(alb, alb * inst.rgb, inst.a);
	vec4 mr = texture(mr_tex, UV);
	float rough = clamp(mr.g * rough_scale, 0.04, 1.0);
	float metal = clamp(mr.b * metal_scale, 0.0, 1.0);
	vec2 nm = texture(normal_tex, UV).rg * 2.0 - 1.0;
	vec3 nt = vec3(nm, sqrt(max(0.0, 1.0 - dot(nm, nm))));

	// --- the detail, in the wood's own metres, along its grain ---
	vec3 p = mpos * mscale / detail_tile;
	bool post = false;
	for (int i = 0; i < post_count; i++) {
		post = post || (mpos.x > posts[i].x && mpos.x < posts[i].y);
	}
	vec3 an = abs(normalize(mnrm));
	vec3 bw = pow(an, vec3(4.0));
	bw /= max(bw.x + bw.y + bw.z, 1e-4);
	vec3 d_alb = vec3(0.0);
	vec3 d_ard = vec3(0.0);
	vec3 tilt = vec3(0.0);
	vec3 X = vec3(1.0, 0.0, 0.0);
	vec3 Y = vec3(0.0, 1.0, 0.0);
	vec3 Z = vec3(0.0, 0.0, 1.0);
	if (post) {
		// grain up the post (the scan's V down = model -y)
		detail_plane(vec2(p.x, -p.y), X, -Y, bw.z, d_alb, d_ard, tilt);
		detail_plane(vec2(p.z, -p.y), Z, -Y, bw.x, d_alb, d_ard, tilt);
		detail_plane(vec2(p.x, p.z) + 0.37, X, Z, bw.y, d_alb, d_ard, tilt);
	} else {
		// grain along the board (the scan's V = model x)
		detail_plane(vec2(-p.y, p.x), -Y, X, bw.z, d_alb, d_ard, tilt);
		detail_plane(vec2(p.z, p.x), Z, X, bw.y, d_alb, d_ard, tilt);
		detail_plane(vec2(p.z, -p.y) + 0.61, Z, -Y, bw.x, d_alb, d_ard, tilt);
	}
	// light and dark of the scan multiplied onto the model's colour
	float dl = dot(d_alb, vec3(0.2126, 0.7152, 0.0722));
	alb *= mix(1.0, clamp(dl / detail_lum_mean, 0.35, 2.2), detail_albedo_mix);
	float cavity = 1.0 - smoothstep(0.55, 0.88, d_ard.b);         // the cracks and the open grain
	rough = clamp(rough + (d_ard.g - 0.51) * detail_rough_mix + cavity * 0.06, 0.04, 1.0);
	float ao = mix(1.0, d_ard.r / 0.78, detail_ao_mix);

	// --- wetness, in masks ---
	float g = ground_y;
	float vis = 1.0;
	if (sky_on) {
		vec2 gs = texture(sky_tex, (wpos.xz - sky_origin) / sky_size).rg;
		g = gs.g;
		float up = clamp((wpos.y - g) / max(-g + 0.2, 0.3), 0.0, 1.0);
		vis = mix(1.0, mix(max(gs.r, sky_floor), 1.0, up), sky_occlusion);
	}
	float above = max(wpos.y - g, 0.0);
	float film = 0.0;
	if (wetness > 0.0) {
		float n1 = texture(wet_noise, wpos.xz * 0.19 + vec2(wpos.y * 0.11, 0.0)).r;
		float n2 = texture(wet_noise, wpos.zx * 0.77 + vec2(0.37, wpos.y * 0.39)).g;
		float n3 = texture(wet_noise, vec2(dot(wpos.xz, vec2(0.71, 0.7)) * 2.9, wpos.y * 2.3)).b;
		float ground = 1.0 - smoothstep(0.0, wet_ground_band, above);
		// how soaked: everywhere damp, saturated in large patches and low down
		float soak = wetness * clamp(0.55 + 0.45 * smoothstep(0.3, 0.7, n1) + ground * 0.6, 0.0, 1.0);
		// runs of water down the faces
		vec3 wn = normalize(wnrm);
		float vert = clamp(1.0 - abs(wn.y) * 1.6, 0.0, 1.0);
		float s = 0.0;
		if (wet_streaks > 0.0 && vert > 0.0) {
			vec2 tang = normalize(vec2(-wn.z, wn.x) + vec2(1e-4));
			float along = dot(wpos.xz, tang);
			float runs = texture(wet_noise, vec2(along * 1.9, wpos.y * 0.09 + TIME * 0.012)).b;
			float fine = texture(wet_noise, vec2(along * 6.3, wpos.y * 0.3 + TIME * 0.03)).r;
			s = smoothstep(0.62, 0.76, runs * 0.75 + fine * 0.35) * vert * wet_streaks * wetness;
		}
		// soaked: darker, richer, deepest in the cracks; the grain kept
		float sk = soak * (0.75 + 0.25 * cavity);
		float l1 = dot(alb, vec3(0.299, 0.587, 0.114));
		alb = mix(alb, max(mix(vec3(l1), alb, 1.0 + wet_soak_sat), vec3(0.0)) * wet_soak_dark, sk);
		alb *= mix(1.0, 0.78, s);
		// mud low down
		float mud = wet_mud_stain * clamp(ground * 1.2 * smoothstep(0.3, 0.62, n2 + ground * 0.35), 0.0, 1.0);
		alb = mix(alb, wet_mud_col * (0.7 + 0.3 * clamp(dl / detail_lum_mean, 0.0, 2.0)), mud * 0.8);
		// the film: runs, the cracks near the ground, upward faces, a few spots
		float upf = smoothstep(0.5, 0.85, wn.y);
		float spot = smoothstep(0.74, 0.9, n3) * smoothstep(0.35, 0.7, n2);
		film = clamp(s * 0.3 + cavity * ground * 0.6 + upf * 0.3 + spot * 0.55, 0.0, 1.0) * wet_film * wetness * (1.0 - mud * 0.6);
		// damp everywhere: a little smoother; under the film: smooth, in patches
		rough = rough - wet_damp_drop * soak * (1.0 - cavity * 0.5);
		float fr = mix(wet_film_rough * 0.75, wet_film_rough * 1.35, n1);
		rough = mix(rough, min(rough, fr), film);
	}

	// --- the normal: the model's, then the scan's tilt (view space) ---
	float flat_k = 1.0 - wet_film_flatten * film;
	vec3 nb = normalize(mix(NORMAL, TANGENT * nt.x + BINORMAL * nt.y + NORMAL * nt.z, normal_strength * flat_k));
	vec3 tv = vax * tilt.x + vay * tilt.y + vaz * tilt.z;
	NORMAL = normalize(nb + tv * detail_normal_strength * flat_k);

	ALBEDO = alb;
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	METALLIC = metal;
	SPECULAR = 0.5;
	AO = vis * ao;
	AO_LIGHT_AFFECT = 0.15;
}
