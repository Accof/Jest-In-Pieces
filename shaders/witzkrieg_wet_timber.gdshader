shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Witzkrieg's rain-drenched timber (the material milestone, 2 Dec 2026).
//
// The surface, then the water on it:
//   base     either the model's own PBR maps by UV (the Tripo walls: albedo,
//            glTF metal-rough, GL normal; untouched by any blanket tint), or,
//            with `base_planar`, the wood scan itself laid along the grain in
//            metres (duckboards, slats, anything without good textures)
//   detail   shaders/include/wood_detail.gdshaderinc: the shared wood scan as
//            fine grain, cracks and relief along the grain, faded with distance
//   water    shaders/include/wet_layers.gdshaderinc: absorbed, film
//            (clearcoat), pooled, runoff, sheltered, ground
// Per instance: MultiMesh colour (rgb a tint, a how much); each instance's
// wetness pattern is offset by a seed from its position, so repeated models do
// not wear the same water. (3 Dec) Panels are cut at their posts in the mesh
// (WitzkriegKit.clipped), not by a `discard` here, which cost 5.6 ms on the M2.

#include "res://shaders/include/wood_detail.gdshaderinc"
#include "res://shaders/include/wet_layers.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mr_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;    // glTF: G roughness, B metal
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_strength = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float darken = 1.0;
uniform float saturation = 1.0;              // (the opening) toward grey: the reference's silvered timber
uniform float rough_scale = 1.0;
uniform float metal_scale = 1.0;
// planar base (no UV textures): the wood scan along the grain
uniform bool base_planar = false;
uniform float base_tile = 1.0;
uniform float base_rough = 0.85;

// "near the ground" and "open to the sky" from the trench's sky texture
uniform sampler2D sky_tex : filter_linear, repeat_disable;
uniform bool sky_on = false;
uniform vec2 sky_origin = vec2(0.0);
uniform vec2 sky_size = vec2(1.0);
uniform float ground_y = -2.2;
uniform float sky_floor = 0.35;
uniform float sky_occlusion = 0.0;
uniform float sky_curve = 1.0;          // how the sky opens up the wall: 1 linear, >1 dark low down, light near the top

varying vec3 wpos;
varying vec3 wnrm;
varying vec3 mpos;
varying vec3 mnrm;
varying vec3 mscale;
varying vec3 vax;
varying vec3 vay;
varying vec3 vaz;
varying vec4 inst;
varying float seed;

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
	seed = fract(sin(dot(MODEL_MATRIX[3].xyz, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void fragment() {
	float dist = length(CAMERA_POSITION_WORLD - wpos);
	// --- the detail (shared scan), also the planar base's source ---
	float dk;
	vec3 tilt;
	float rd;
	float cavity;
	float dao;
	float fade;
	wood_detail(mpos, mnrm, mscale, dist, dk, tilt, rd, cavity, dao, fade);

	// --- the base surface ---
	vec3 alb;
	float rough;
	float metal = 0.0;
	vec3 nb;
	if (base_planar) {
		// the scan itself, laid along the grain at base_tile (the same axes as
		// the detail, a larger repeat so the two do not line up)
		int g = wd_max_axis(wd_mesh_size * mscale);
		int f = wd_max_axis(abs(mnrm / max(mscale, vec3(1e-4))));
		int a = f == 0 ? 1 : 0;
		int b = f == 2 ? 1 : 2;
		int vi = (g == f) ? b : g;
		int ui = (vi == a) ? b : a;
		vec3 U = wd_axis(ui);
		vec3 V = wd_axis(vi);
		vec3 p = mpos * mscale / base_tile;
		vec2 uv = vec2(dot(p, U), dot(p, V)) + vec2(seed * 7.0, seed * 3.0);
		alb = texture(wd_albedo, uv).rgb * tint;
		vec4 ard = texture(wd_ard, uv);
		rough = clamp(base_rough + (ard.g - 0.51), 0.04, 1.0);
		vec2 bn = texture(wd_normal, uv).rg * 2.0 - 1.0;
		vec3 bt = (U * bn.x - V * bn.y) * normal_strength;
		nb = normalize(NORMAL + vax * bt.x + vay * bt.y + vaz * bt.z);
	} else {
		alb = texture(albedo_tex, UV).rgb * tint;
		vec4 mr = texture(mr_tex, UV);
		rough = clamp(mr.g * rough_scale, 0.04, 1.0);
		metal = clamp(mr.b * metal_scale, 0.0, 1.0);
		vec2 nm = texture(normal_tex, UV).rg * 2.0 - 1.0;
		vec3 nt = vec3(nm, sqrt(max(0.0, 1.0 - dot(nm, nm))));
		nb = normalize(mix(NORMAL, TANGENT * nt.x + BINORMAL * nt.y + NORMAL * nt.z, normal_strength));
	}
	alb *= darken;
	alb = mix(vec3(dot(alb, vec3(0.299, 0.587, 0.114))), alb, saturation);
	alb = mix(alb, alb * inst.rgb, inst.a);
	alb *= dk;
	rough = clamp(rough + rd, 0.04, 1.0);

	// --- the water ---
	float g0 = ground_y;
	float vis = 1.0;
	float open_sky = 1.0;
	if (sky_on) {
		vec2 gs = texture(sky_tex, (wpos.xz - sky_origin) / sky_size).rg;
		g0 = gs.g;
		float up = clamp((wpos.y - g0) / max(-g0 + 0.2, 0.3), 0.0, 1.0);
		open_sky = mix(max(gs.r, sky_floor), 1.0, pow(up, sky_curve));
		vis = mix(1.0, open_sky, sky_occlusion);
	}
	float flat_k;
	float cc;
	float ccr;
	wet_layers(wpos, normalize(wnrm), max(wpos.y - g0, 0.0), open_sky, cavity, seed, TIME, alb, rough, flat_k, cc, ccr);

	// --- the normal: the base's, then the detail's tilt; water flattens both ---
	float keep = 1.0 - flat_k;
	vec3 n = normalize(mix(NORMAL, nb, keep));
	vec3 tv = vax * tilt.x + vay * tilt.y + vaz * tilt.z;
	NORMAL = normalize(n + tv * keep);

	ALBEDO = alb;
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	METALLIC = metal;
	SPECULAR = 0.5;
	AO = vis * dao;
	AO_LIGHT_AFFECT = 0.15;
	CLEARCOAT = cc;
	CLEARCOAT_ROUGHNESS = ccr;
}
