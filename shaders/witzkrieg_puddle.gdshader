shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;
// Witzkrieg's standing rainwater (the art pass, 2 Dec 2026): murky brown,
// clear at its shallow edge (the mud shows through) and darker and opaque
// where it is deeper (measured from the depth buffer under it), its ragged
// edge (the mesh's UV.x, 0 middle to 1 edge, broken up by noise) fading into
// the saturated mud; rain rings on it; and real water's reflectance (F0 2 %),
// so it catches the sky and a lantern's glint without turning into a mirror.

#include "res://shaders/include/rain_rings.gdshaderinc"

uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 murk : source_color = vec3(0.16, 0.12, 0.085);    // shallow, silty
uniform vec3 deep : source_color = vec3(0.055, 0.045, 0.032);  // a hand's depth and more
uniform float murk_depth = 0.14;       // metres of water to be opaque
uniform float rain = 1.0;
uniform float roughness = 0.1;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float scene_z = -v.z / v.w;
	float surf_z = -VERTEX.z;
	// the water's thickness along the view, made roughly vertical
	vec3 vdir = normalize(-VERTEX);
	float cosv = abs(dot(vdir, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)));
	float depth = max(scene_z - surf_z, 0.0) * max(cosv, 0.15);
	float thick = clamp(depth / murk_depth, 0.0, 1.0);
	float n = texture(noise_tex, wpos.xz * 0.6).r;
	float edge = smoothstep(0.62, 0.98, UV.x + (n - 0.5) * 0.35);
	ALBEDO = mix(murk, deep, sqrt(thick));
	ALPHA = clamp((0.35 + 0.6 * thick) * smoothstep(0.0, 0.02, depth) * (1.0 - edge), 0.0, 0.96);
	ROUGHNESS = roughness;
	SPECULAR = 0.16;          // a touch under real water: the trench hides most of the sky it would mirror
	METALLIC = 0.0;
	vec3 nw = vec3(0.0, 1.0, 0.0);
	if (rain > 0.0) {
		vec2 rg = rain_rings(wpos.xz, TIME) * rain;
		nw = normalize(nw + vec3(rg.x, 0.0, rg.y) * 0.3);
	}
	vec2 st = wpos.xz * 0.3 + vec2(TIME * 0.02, TIME * 0.013);
	nw = normalize(nw + vec3(texture(noise_tex, st).r - 0.5, 0.0, texture(noise_tex, st + 0.5).g - 0.5) * 0.05);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
