shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Witzkrieg's material for scanned / generated (Tripo) models: their own glTF
// textures (base colour, metal-rough, OpenGL normal), toned toward the
// trench's palette, with the reusable wetness (shaders/include/wetness.gdshaderinc)
// and a per-instance weathering colour (MultiMesh instance colour: rgb a tint,
// a how much of it). One material per model, shared by every instance.
// Optional per-instance clip (MultiMesh custom data: x..y the model-space x
// kept, z > 0.5 on): a long model cut cleanly at one of its own posts, so a
// wall run shows only as many bays of it as fit (WitzkriegDressing._run).

#include "res://shaders/include/wetness.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mr_tex : hint_default_white, filter_linear_mipmap, repeat_enable;    // glTF: G roughness, B metal
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_strength = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float saturation = 0.85;
uniform float darken = 0.9;
uniform float rough_scale = 1.0;
uniform float metal_scale = 1.0;
// the trench floor's ground height (TrenchMaze.sky_texture G), for "near the ground"
uniform sampler2D sky_tex : filter_linear, repeat_disable;
uniform bool sky_on = false;
uniform vec2 sky_origin = vec2(0.0);
uniform vec2 sky_size = vec2(1.0);
uniform float ground_y = -2.2;          // used where there is no sky_tex
uniform float sky_floor = 0.35;
uniform float sky_occlusion = 0.0;      // >0: down in the trench, less of the sky's light
uniform float sky_curve = 1.0;          // how the sky opens up the wall: 1 linear, >1 dark low down, light near the top

varying vec3 wpos;
varying vec3 wnrm;
varying vec4 inst;
varying vec4 clip;
varying float mx;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	inst = COLOR;
	clip = INSTANCE_CUSTOM;
	mx = VERTEX.x;
}

void fragment() {
	if (clip.z > 0.5 && (mx < clip.x || mx > clip.y)) {
		discard;
	}
	vec3 alb = texture(albedo_tex, UV).rgb * tint;
	float lum = dot(alb, vec3(0.299, 0.587, 0.114));
	alb = mix(vec3(lum), alb, saturation) * darken;
	alb = mix(alb, alb * inst.rgb, inst.a);
	vec4 mr = texture(mr_tex, UV);
	float rough = clamp(mr.g * rough_scale, 0.04, 1.0);
	float metal = clamp(mr.b * metal_scale, 0.0, 1.0);
	float ns = normal_strength;
	float g = ground_y;
	float vis = 1.0;
	if (sky_on) {
		vec2 gs = texture(sky_tex, (wpos.xz - sky_origin) / sky_size).rg;
		g = gs.g;
		float up = clamp((wpos.y - g) / max(-g + 0.2, 0.3), 0.0, 1.0);
		vis = mix(1.0, mix(max(gs.r, sky_floor), 1.0, pow(up, sky_curve)), sky_occlusion);
	}
	wet_surface(wpos, normalize(wnrm), max(wpos.y - g, 0.0), TIME, alb, rough, ns);
	ALBEDO = alb;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.45;
	AO = vis;
	AO_LIGHT_AFFECT = 0.1;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = ns;
}
