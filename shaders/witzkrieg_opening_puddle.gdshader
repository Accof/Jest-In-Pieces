shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// (Andrew, 3 Dec) The opening's standing water, as the reference has it: still,
// silt-brown, and a clear mirror of what stands over it (the posts, the sky)
// with the silt tinting the reflection brown. Opaque, so the screen-space
// reflections take it (they skip transparent surfaces); its ragged edge is cut
// with alpha scissor (UV.x: 0 middle, 1 rim, broken up by noise). Rain rings.

#include "res://shaders/include/rain_rings.gdshaderinc"

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 silt : source_color = vec3(0.47, 0.35, 0.23);   // what the reflection is tinted by
uniform float mirror = 0.7;             // how much of the light is reflection (metallic, tinted by the silt)
uniform float roughness = 0.025;
uniform float rain = 1.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = texture(noise_tex, wpos.xz * 0.7).r;
	float m = texture(noise_tex, wpos.xz * 2.3 + 0.37).g;
	ALBEDO = silt * mix(0.8, 1.1, m);
	METALLIC = mirror;
	ROUGHNESS = roughness + 0.04 * smoothstep(0.55, 0.95, UV.x);     // a little scummed at the rim
	SPECULAR = 0.5;
	ALPHA = 1.0 - smoothstep(0.78, 0.98, UV.x + (n - 0.5) * 0.45);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 nw = vec3(0.0, 1.0, 0.0);
	if (rain > 0.0) {
		vec2 rg = rain_rings(wpos.xz, TIME) * rain;
		nw = normalize(nw + vec3(rg.x, 0.0, rg.y) * 0.25);
	}
	vec2 st = wpos.xz * 0.3 + vec2(TIME * 0.02, TIME * 0.013);
	nw = normalize(nw + vec3(texture(noise_tex, st).r - 0.5, 0.0, texture(noise_tex, st + 0.5).g - 0.5) * 0.03);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
