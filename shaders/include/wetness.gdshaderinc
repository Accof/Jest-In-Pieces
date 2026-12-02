// Witzkrieg's reusable wetness (2 Dec 2026; the environmental art pass, §7-8).
// Rain-soaked surfaces for any material: earth, timber, canvas, stone, iron.
// Include it, then call wet_surface() at the end of fragment(), before ALBEDO
// and ROUGHNESS are written. With `wetness` 0 (the default) it returns at once
// and the material is exactly as it was: every existing shader that includes
// it (the Drowned Front's terrain and timber) is unchanged until a level turns
// it up.
//
// What it does, all of it in patches rather than uniformly (no plastic gloss):
//   saturation   water fills the pores: darker and more saturated, by how
//                porous the surface is (earth most, timber less, iron little)
//   sheen        irregular wet highlights: roughness falls in patches, never
//                everywhere; the micro-normal smooths where water lies
//   ground       saturated towards the ground (the last metre up a wall), damp
//                higher up: "greater saturation near ground level"
//   streaks      water running down vertical faces: thin dark, glossy runs,
//                creeping slowly down
//   mud          mud stained on low down, splashed and soaked in
//
// Inputs the including shader supplies: the world position, the world normal
// (the geometric one is best), the height above the local ground (metres; a
// large number where there is no ground nearby), TIME and the albedo,
// roughness and normal-map strength to modify.

uniform float wetness : hint_range(0.0, 1.0) = 0.0;           // 0 dry (no change) .. 1 soaked through
uniform float wet_porosity : hint_range(0.0, 1.0) = 0.7;      // how far water darkens it: earth 0.8, timber 0.6, canvas 0.7, iron 0.15
uniform float wet_sheen : hint_range(0.0, 1.0) = 0.6;         // how much of it has standing water's sheen
uniform float wet_sheen_rough : hint_range(0.0, 1.0) = 0.22;  // roughness where it is sheened
uniform float wet_streaks : hint_range(0.0, 1.0) = 0.0;       // water running down vertical faces
uniform float wet_ground_band = 0.9;                          // metres above the ground that are soaked
uniform float wet_mud_stain : hint_range(0.0, 1.0) = 0.0;     // mud stained up from the ground
uniform vec3 wet_mud_col : source_color = vec3(0.13, 0.10, 0.07);
uniform sampler2D wet_noise : filter_linear_mipmap, repeat_enable;

void wet_surface(vec3 wp, vec3 wn, float above, float t, inout vec3 alb, inout float rough, inout float nstrength) {
	if (wetness <= 0.0) {
		return;
	}
	// how wet, here: large damp-to-saturated patches, more towards the ground
	float n1 = texture(wet_noise, wp.xz * 0.19 + vec2(wp.y * 0.11, 0.0)).r;
	float n2 = texture(wet_noise, wp.zx * 0.77 + vec2(0.37, wp.y * 0.39)).g;
	float ground = 1.0 - smoothstep(0.0, wet_ground_band, above);
	float w = wetness * clamp(0.4 + 0.6 * smoothstep(0.32, 0.68, n1) + ground * 0.7, 0.0, 1.0);
	// runs of water down vertical faces
	float vert = clamp(1.0 - abs(wn.y) * 1.6, 0.0, 1.0);
	float s = 0.0;
	if (wet_streaks > 0.0 && vert > 0.0) {
		vec2 tang = normalize(vec2(-wn.z, wn.x) + vec2(1e-4));
		float along = dot(wp.xz, tang);
		float runs = texture(wet_noise, vec2(along * 1.9, wp.y * 0.09 + t * 0.012)).b;
		float fine = texture(wet_noise, vec2(along * 6.3, wp.y * 0.3 + t * 0.03)).r;
		s = smoothstep(0.6, 0.74, runs * 0.75 + fine * 0.35) * vert * wet_streaks;
	}
	// water in the pores: darker, more saturated (not just darker)
	float lum = dot(alb, vec3(0.299, 0.587, 0.114));
	vec3 sat = max(mix(vec3(lum), alb, 1.0 + 0.4 * w), vec3(0.0));
	alb = mix(alb, sat * mix(1.0, 0.42, wet_porosity), w);
	alb *= mix(1.0, 0.72, s);
	// mud soaked in low down, splashed in blotches above that
	float mud = wet_mud_stain * clamp(ground * 1.2 * smoothstep(0.3, 0.62, n2 + ground * 0.35), 0.0, 1.0);
	alb = mix(alb, wet_mud_col, mud * 0.85);
	// irregular sheen: some of it glistens, most of it is just dark and damp
	float sheen = wet_sheen * w * smoothstep(0.42, 0.72, n2 + ground * 0.25 - mud * 0.2);
	float wet_r = mix(wet_sheen_rough * 0.7, wet_sheen_rough * 1.4, n1);
	float g = max(sheen, s * 0.9);
	rough = mix(rough, min(rough, wet_r), g);
	rough = mix(rough, rough * 0.8, w * (1.0 - g));
	nstrength *= mix(1.0, 0.6, g);
}
