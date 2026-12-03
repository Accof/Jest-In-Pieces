shader_type spatial;
// (Witzkrieg A19, the opening) The supplied hurricane lantern: its own PBR
// textures, and its glass globe (the near-white, unsaturated part of the
// albedo). One shader, no extra geometry.
// (Andrew, 3 Dec: too glowy) No longer an evenly lit white shade: a small
// yellow flame at the wick seen through the glass (the view ray's closest
// pass to the flame, so it stays a flame from any side, the guard's wires dark
// across it), the glass lit amber around it and fading toward its edges, as
// the reference's. It flickers slightly. The lantern's own light does not
// fall on it (its mesh is on layer 3, outside the light's cull mask).
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mr_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;   // glTF: G roughness, B metal
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 flame : source_color = vec3(1.0, 0.55, 0.22);        // the warm amber through the glass
uniform vec3 flame_core : source_color = vec3(1.0, 0.8, 0.5);   // the flame itself, nearer yellow
uniform vec3 flame_local = vec3(0.0, 0.4, 0.0);    // the wick's flame, in the model's space (the globe spans 0.27-0.56)
uniform float flame_size = 0.011;    // the bright core's radius (m); it is twice as tall
uniform float flame_energy = 10.0;
uniform float flame_halo = 1.0;      // the flame's soft spread through the glass
uniform float glass_warmth = 0.35;   // the glass lit amber from inside, fading away from the flame
uniform float glass_reach = 0.035;   // how far that light spreads over the glass (m)
uniform vec3 glass : source_color = vec3(0.06, 0.055, 0.05);   // clear, sooted glass (what shows is reflection)
uniform float darken = 0.78;         // the tin, dulled and wet-dark
uniform float lit = 1.0;             // 0: an unlit lantern

varying vec3 wpos;
varying vec3 fpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	fpos = (MODEL_MATRIX * vec4(flame_local, 1.0)).xyz;
}

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb;
	// the glass: the near-white, unsaturated texels, judged as painted (sRGB;
	// the sampled value is linear, which left the mask a fraction of what it
	// should be, so it only ever glowed faintly all over)
	vec3 sa = pow(a, vec3(1.0 / 2.2));
	float lum = dot(sa, vec3(0.299, 0.587, 0.114));
	float sat = max(sa.r, max(sa.g, sa.b)) - min(sa.r, min(sa.g, sa.b));
	float globe = smoothstep(0.5, 0.68, lum) * (1.0 - smoothstep(0.06, 0.16, sat));
	vec4 mr = texture(mr_tex, UV);
	ALBEDO = mix(a * darken, glass, globe);
	ROUGHNESS = mix(clamp(mr.g * 0.85, 0.05, 1.0), 0.05, globe);
	METALLIC = mix(mr.b, 0.0, globe);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	// the flame, seen through the glass: how near the view ray passes it
	vec3 cam = CAMERA_POSITION_WORLD;
	vec3 dir = normalize(wpos - cam);
	vec3 off = fpos - (cam + dir * dot(fpos - cam, dir));
	float d = length(vec2(length(off.xz), off.y * 0.5));
	// never smaller than about a pixel and a half: far off it is still a point of light
	float fs = max(flame_size, length(fpos - cam) * 0.0016);
	float flick = 0.9 + 0.06 * sin(TIME * 11.3 + fpos.x * 7.0) + 0.04 * sin(TIME * 23.7 + fpos.z * 5.0);
	float core = exp(-pow(d / fs, 2.0));
	float halo = exp(-d / (fs * 3.0));
	float near = exp(-length(wpos - fpos) / glass_reach);
	EMISSION = (flame_core * core * flame_energy + flame * (halo * flame_halo + near * glass_warmth)) * globe * lit * flick;
}
