shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// (Andrew, 3 Dec) The opening's standing water, as the reference has it: a
// clear mirror of what stands over it, the parapet and posts dark in it and
// the sky beyond them bright, over murky brown silt that shows where the
// reflection is dark. Real water at these grazing angles reflects too little
// for the reference's bright sky in it (~10 %), so the reflection is driven
// directly: METALLIC sets how much is mirror (more looking across it than
// down into it), the warm-grey reflectance tints it as the silt does. Opaque,
// so the screen-space reflections take it; the trench's reflection probe
// gives the posts, parapet and sky off screen. A ragged edge cut with alpha
// scissor (UV.x: 0 middle, 1 rim, broken up by noise). Small rain rings;
// almost no other ripple, so the reflection stays sharp.
// patches > 0: the water under the duckboards, broken into patches.

#include "res://shaders/include/rain_rings.gdshaderinc"

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 reflectance : source_color = vec3(0.6, 0.53, 0.44);   // what the mirror passes (warm: the silt)
uniform vec3 silt : source_color = vec3(0.34, 0.25, 0.16);         // the murky water, where the reflection is dark
uniform float mirror_down = 0.4;       // looking straight down into it
uniform float mirror_across = 0.72;    // looking across it
uniform float roughness = 0.0;
uniform float rain = 0.6;
uniform float ripple = 0.006;
uniform float patches = 0.0;
// (Andrew, 4 Dec) the planar reflection: the scene mirrored in the water's
// plane by a second camera (WitzkriegOpening._mirror), so the water holds the
// parapet, posts and the sky beyond them exactly. When on, the reflection is
// that image (the probe and screen-space reflections are left out).
uniform sampler2D reflection : source_color, filter_linear, repeat_disable;
uniform float planar = 0.0;
uniform float reflection_gain = 0.6;   // the reference's sky in the water reads about two thirds as bright as the sky
uniform float distort = 0.025;        // how much the rain rings bend the mirrored image

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = texture(noise_tex, wpos.xz * 0.7).r;
	float m = texture(noise_tex, wpos.xz * 2.3 + 0.37).g;
	vec3 nw = vec3(0.0, 1.0, 0.0);
	if (rain > 0.0) {
		vec2 rg = rain_rings(wpos.xz, TIME) * rain;
		nw = normalize(nw + vec3(rg.x, 0.0, rg.y) * 0.15);
	}
	vec2 st = wpos.xz * 0.3 + vec2(TIME * 0.02, TIME * 0.013);
	nw = normalize(nw + vec3(texture(noise_tex, st).r - 0.5, 0.0, texture(noise_tex, st + 0.5).g - 0.5) * ripple);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	float across = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float mir = mix(mirror_down, mirror_across, across);
	// metallic: the base colour is the reflectance; what is left over is diffuse silt
	if (planar > 0.5) {
		vec2 ruv = vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + vec2(-nw.x, nw.z) * distort;
		vec3 refl = texture(reflection, clamp(ruv, vec2(0.001), vec2(0.999))).rgb;
		ALBEDO = silt * mix(0.8, 1.15, m) * (1.0 - mir);
		METALLIC = 0.0;
		EMISSION = refl * reflectance / max(reflectance.r, 0.01) * mir * reflection_gain;
	} else {
		ALBEDO = mix(silt * mix(0.8, 1.15, m), reflectance, mir);
		METALLIC = mir;
	}
	ROUGHNESS = roughness + 0.08 * smoothstep(0.6, 0.95, UV.x);     // scummed at the rim
	SPECULAR = planar > 0.5 ? 0.06 : 0.5;
	float a = 1.0 - smoothstep(0.78, 0.98, UV.x + (n - 0.5) * 0.45);
	if (patches > 0.0) {
		float pn = texture(noise_tex, wpos.xz * 0.35 + 0.21).b;
		a = min(a, smoothstep(0.42, 0.5, pn + (1.0 - patches) * 0.6));
	}
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
