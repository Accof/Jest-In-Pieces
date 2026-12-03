// Layered rain wetness (Witzkrieg material milestone, 2 Dec 2026).
//
// Reusable on any opaque surface (timber, mud, earth, canvas): include it,
// work out the surface's own albedo, roughness and normal, then call
// wet_layers() and write its outputs. With `wl_wetness` 0 (the default) it
// returns at once and changes nothing.
//
// Four distinct things, each with its own mask, never one uniform gloss:
//   absorbed     water soaked into the material: darker and a little richer
//                (by `wl_absorb`: porous earth and old wood take most),
//                deepest in cracks and low down; the surface stays as rough
//                as it was, nearly (wet rough wood is still rough)
//   film         a thin layer of water on top, in irregular patches
//                (`wl_coverage`): a second, smooth specular layer (Godot's
//                clearcoat, which follows the surface's geometric normal, not
//                its normal map) over the unchanged rough surface beneath;
//                Fresnel makes it strongest at grazing angles
//   pooled       water gathered where gravity leaves it: upward faces,
//                rounded top edges, cracks near the ground. Here the water
//                fills the texture: the surface's own roughness falls and its
//                fine normal detail softens, under a stronger film
//   runoff       water running down vertical faces in thin lanes, gravity
//                aligned, creeping downward: darker stripes, a little sheen
//   sheltered    downward faces and covered places (`open_sky` low) take less
//                rain; some patches above the ground band stay relatively dry
//   ground       everything more saturated in the last `wl_ground_band`
//                metres above the ground
//
// Inputs the including shader supplies: world position and geometric
// normal, metres above the local ground, how open to the sky (1 if unknown),
// a cavity value (0..1: cracks, hollows; 0 if unknown), a per-instance seed
// (so repeated instances do not wear the same pattern) and TIME.
// Outputs: the modified albedo and roughness, how much of the fine normal
// detail to flatten (0..1), and the clearcoat amount and roughness.

uniform float wl_wetness : hint_range(0.0, 1.0) = 0.0;          // master: 0 dry (inert) .. 1 drenched
uniform float wl_absorb : hint_range(0.0, 1.0) = 0.85;          // how much water it soaks up (saturation)
uniform float wl_absorb_dark : hint_range(0.0, 1.0) = 0.5;      // albedo multiplier when saturated
uniform float wl_absorb_sat : hint_range(0.0, 1.0) = 0.25;      // richer colour when saturated
uniform float wl_coverage : hint_range(0.0, 1.0) = 0.45;        // how much of it has a film of water
uniform float wl_clearcoat : hint_range(0.0, 1.0) = 0.8;        // the film's specular strength
uniform float wl_film_rough : hint_range(0.0, 1.0) = 0.14;      // the film's roughness (clearcoat)
uniform float wl_wet_rough : hint_range(0.0, 1.0) = 0.32;       // the surface's roughness where water fills it
uniform float wl_pooling : hint_range(0.0, 1.0) = 0.8;          // water gathered on upward faces, edges, low cracks
uniform float wl_runoff : hint_range(0.0, 1.0) = 0.7;           // runs down vertical faces
uniform float wl_sheltered : hint_range(0.0, 1.0) = 0.65;       // how much drier downward/covered faces are
uniform float wl_dry_patches : hint_range(0.0, 1.0) = 0.3;      // relatively dry patches above the ground band
uniform float wl_ground_band = 0.9;                             // metres above the ground that are saturated
uniform float wl_scale = 1.0;                                   // the patterns' scale (1: patches ~1 m)
uniform sampler2D wl_noise : filter_linear_mipmap, repeat_enable;

void wet_layers(vec3 wp, vec3 wn, float above, float open_sky, float cavity, float seed, float t,
		inout vec3 alb, inout float rough, out float flatten, out float cc, out float ccr) {
	flatten = 0.0;
	cc = 0.0;
	ccr = wl_film_rough;
	if (wl_wetness <= 0.0) {
		return;
	}
	vec3 q = wp * wl_scale + vec3(seed * 13.7, 0.0, seed * 7.3);
	// one 2D projection that stays 2D on floors and on walls facing either way
	vec2 p2 = vec2(q.x + q.z * 0.6, q.y + q.z * 0.8);
	float big = texture(wl_noise, p2 * 0.07).r;
	float med = texture(wl_noise, p2 * 0.29 + 0.41).g;
	float fine = texture(wl_noise, p2 * 1.37 + 0.23).b;
	float ground = 1.0 - smoothstep(0.0, wl_ground_band, above);
	float up = smoothstep(0.55, 0.9, wn.y);
	float edge = smoothstep(0.15, 0.5, wn.y) * (1.0 - up);
	float down = smoothstep(0.2, 0.7, -wn.y);
	float vert = 1.0 - abs(wn.y);
	float exposed = clamp(open_sky, 0.0, 1.0) * (1.0 - down * wl_sheltered);
	float dry = wl_dry_patches * smoothstep(0.58, 0.8, big) * (1.0 - ground);

	// absorbed: saturated, darker, richer; deepest in the cracks
	float A = wl_wetness * clamp(0.6 + 0.4 * smoothstep(0.25, 0.7, big) + ground * 0.5, 0.0, 1.0)
			* mix(0.6, 1.0, exposed) * (1.0 - dry * 0.55);
	float sk = A * wl_absorb * (0.8 + 0.2 * cavity);
	float l = dot(alb, vec3(0.299, 0.587, 0.114));
	alb = mix(alb, max(mix(vec3(l), alb, 1.0 + wl_absorb_sat), vec3(0.0)) * wl_absorb_dark, sk);
	rough = mix(rough, rough * 0.88, A);

	// runoff: lanes down vertical faces (the same lane all the way down), beads
	// of water moving along them
	float R = 0.0;
	if (wl_runoff > 0.0 && vert > 0.3) {
		vec2 tang = normalize(vec2(-wn.z, wn.x) + vec2(1e-4));
		float along = dot(q.xz, tang);
		float lane = texture(wl_noise, vec2(along * 2.3 + seed, 0.37)).r * 0.65
				+ texture(wl_noise, vec2(along * 7.9, 0.71 + seed)).g * 0.35;
		float flow = texture(wl_noise, vec2(along * 2.3, q.y * 0.45 + t * 0.07)).b;
		R = smoothstep(0.56, 0.7, lane) * (0.5 + 0.5 * smoothstep(0.35, 0.75, flow))
				* smoothstep(0.3, 0.7, vert) * wl_runoff * wl_wetness * exposed;
	}
	alb *= mix(1.0, 0.7, R);

	// the film: irregular patches, more of it low down
	float pat = med * 0.6 + fine * 0.4 + ground * 0.12;
	float F = smoothstep(1.0 - wl_coverage - 0.07, 1.0 - wl_coverage + 0.07, pat)
			* wl_wetness * exposed * (1.0 - dry);
	// a film on rough material is not a sheet: it lies in the grooves and
	// cracks (cavity) and in small specks, the raised fibres break through it;
	// vertical faces drain, so theirs is thinner
	float speck = smoothstep(0.45, 0.75, texture(wl_noise, p2 * 4.3 + 0.11).r);
	F *= mix(0.15, 1.0, max(cavity, speck * 0.8)) * mix(0.5, 1.0, 1.0 - vert * 0.8);

	// pooled: where gravity leaves it
	// (beads and broken streaks on a rough edge, not a sheet: the same
	// grooves and specks as the film; flat upward faces hold more)
	float broken = mix(0.25, 1.0, max(cavity, speck));
	float P = wl_pooling * wl_wetness * exposed * clamp(up * mix(0.55, 1.0, broken)
			+ edge * 0.3 * smoothstep(0.45, 0.7, fine) * broken
			+ cavity * ground * 0.7
			+ cavity * F * 0.35, 0.0, 1.0);

	float filled = max(P, R * 0.7);
	rough = mix(rough, min(rough, wl_wet_rough), filled);
	flatten = clamp(P * 0.7 + R * 0.3, 0.0, 0.85);
	// the film's specular: patches, pools and runs; never everywhere
	cc = wl_clearcoat * clamp(F * 0.65 + P * 0.55 + R * 0.4, 0.0, 1.0);
	ccr = clamp(mix(wl_film_rough * 1.5, wl_film_rough * 1.2, clamp(P + R, 0.0, 1.0)) * mix(0.8, 1.3, fine), 0.02, 1.0);
}
