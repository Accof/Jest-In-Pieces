shader_type spatial;
// (Witzkrieg A19, the opening) The supplied hurricane lantern: its own PBR
// textures, and its glass globe (the near-white, unsaturated part of the
// albedo) lit warm from inside. One shader, no extra geometry.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mr_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;   // glTF: G roughness, B metal
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 glow : source_color = vec3(1.0, 0.6, 0.28);
uniform float glow_energy = 4.5;     // the lit globe (exposure ~1; the light itself is an OmniLight3D)
uniform float darken = 0.78;         // the tin, dulled and wet-dark
uniform float lit = 1.0;             // 0: an unlit lantern

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb;
	float lum = dot(a, vec3(0.299, 0.587, 0.114));
	float sat = max(a.r, max(a.g, a.b)) - min(a.r, min(a.g, a.b));
	float globe = smoothstep(0.58, 0.78, lum) * (1.0 - smoothstep(0.06, 0.18, sat));
	vec4 mr = texture(mr_tex, UV);
	ALBEDO = mix(a * darken, glow * 0.55, globe);
	ROUGHNESS = mix(clamp(mr.g * 0.85, 0.05, 1.0), 0.12, globe);
	METALLIC = mix(mr.b, 0.0, globe);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	EMISSION = glow * glow_energy * globe * lit;
}
