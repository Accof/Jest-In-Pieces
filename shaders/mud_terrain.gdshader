shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The Drowned Trenches ground. Four muds, blended by where a point is:
//   trench floor     Poly Haven brown_mud_03 (a scanned PBR set: albedo,
//                    GL normal, AO/roughness/height packed), with parallax
//                    occlusion from the height map, wet glossy hollows
//                    holding water, rough crumbs on top, darkened and
//                    saturated toward wet Flanders mud
//   walls            Poly Haven brown_mud (the wall set), projected on X or
//                    Z by which way the wall faces, v down the wall; two
//                    samples at different scales blended by noise so a long
//                    wall does not repeat; wetter and darker at the foot
//   ground up top    the same brown mud (exposed, thrown-up earth) near the
//                    trenches, the procedural firm ground further off
//   rocks            Poly Haven rocks_ground_08 on the eroded rim where the
//                    wall breaks over, in slumped and damaged stretches
//                    (vertex A), in patches of ground, and at the foot of
//                    bare walls; blended by its height map so stones stand
//                    proud of the mud rather than fading in
// Wetness (vertex R) darkens and glosses it; puddles lie in the flat low
// places (noise and wetness), opaque muddy water.
// Vertex colour: R wetness, G 1 on the trench floor, B distance from the
// floor edge / 2 m, A damage (slumped, broken-down, cratered: rubble).

// walls and exposed earth (art/trench/pbr/brown_mud_wall)
uniform sampler2D wall_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_ard : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;    // R AO, G roughness, B height
// rocks (art/trench/pbr/rocks_ground_08)
uniform sampler2D rocks_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rocks_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rocks_ard : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
// firmer ground further off (procedural, art/trench/ground_firm)
uniform sampler2D firm_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D firm_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D firm_r : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
// the trench floor (art/trench/polyhaven)
uniform sampler2D floor_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_ard : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;   // R AO, G roughness, B height
uniform bool floor_scan = true;             // false: the brown wall mud on the floor too (for comparison)
uniform float floor_tile = 2.4;             // metres per tile (the boot prints come out boot-sized)
uniform float floor_depth = 0.045;          // parallax: the deepest hollow below the crests (m)
uniform float floor_parallax_range = 14.0;  // parallax fades out by this distance (m)
uniform float floor_normal_strength = 1.15;
uniform vec3 floor_tint : source_color = vec3(0.82, 0.76, 0.7);   // darker, browner than the scan
uniform float floor_darkness = 0.52;   // (was 0.4: the floor read as black; only the floor mud itself is lifted)
uniform float floor_saturation = 1.2;
uniform float floor_water = 0.36;           // height below which hollows hold water, where wet enough
uniform vec3 floor_water_col : source_color = vec3(0.13, 0.12, 0.11);

uniform float mud_tile = 2.2;        // metres per tile, firm ground
uniform vec3 firm_tint : source_color = vec3(1.0, 1.0, 1.0);   // the firm ground's colour cast (the Front browns it; default: the scan as it is)
uniform float wall_tile = 2.5;       // metres per tile, the brown mud on walls and up top
uniform float rock_tile = 2.0;       // metres per tile, rocks
uniform vec3 wall_tint : source_color = vec3(0.8, 0.77, 0.74);   // toward charcoal
uniform float wall_darkness = 0.58;   // the walls dark, wet earth
uniform float earth_darkness = 0.66;  // the thrown-up earth up top a little lighter
uniform float rock_darkness = 0.7;
uniform float rocks = 1.0;           // how much rock shows (rims, damage, patches)
uniform float wall_normal_strength = 0.6;   // how hard the wall relief bends the light
uniform float brightness = 1.15;     // the textures are authored dark
uniform vec3 water_col : source_color = vec3(0.3, 0.27, 0.235);
uniform float puddles = 0.55;
uniform float puddle_rough = 0.13;        // the field's standing water: how glassy (the Front's dawn/night raise it, or a low sun's glint blows out)
uniform float floor_water_rough = 0.035;  // the trench floor's pools: glassy by default
// (26 Nov, Andrew: puddles "still way too shiny and blinding") muddy water
// with scum on it is not a mirror: no water goes below this roughness, its
// reflectance drops to water_specular, and down where the trench hides the
// sky it reflects less again (skyv) - so SSR and the fires/flares/flashes
// give a dull sheen, not white blobs.
uniform float water_rough_min = 0.38;
uniform float water_specular = 0.13;
uniform bool debug_grey = false;
// (experimental/battle, 25 Nov) churned, shell-torn earth on the open field
// (the Front sets 1): the scanned mud and rocks across the field instead of
// the even procedural ground, clod-scale relief in the light, and wet clod
// tops in patches glossy enough to catch the bright sky (Battlefield 1's
// soaked earth). 0 = as before.
uniform float churned = 0.0;
uniform float churn_relief = 0.9;     // how hard the clods bend the light
uniform float churn_gloss = 0.32;     // roughness of the wettest clod tops
uniform int debug_view = 0;               // 1: show the shading normal (world, 0.5 + n/2) instead of the surface

varying vec3 wpos;
varying vec3 wnrm;
varying vec4 vcol;
varying float skyv;
varying float pud;      // shallow standing water baked per vertex (TrenchMaze.puddle)
uniform float puddle_amount = 1.0;
uniform vec3 puddle_col : source_color = vec3(0.075, 0.068, 0.058);   // dark muddy water
// how dry the open ground away from the trenches is: rougher, a little lighter, in patches
uniform float dry_ground = 0.6;
// (Witzkrieg opening, 5 Dec: monotone) broad patches of colour in the mud: lighter
// ochre clay, darker soaked ground, a cold grey wash. 0: none (every other level).
uniform float mottle = 0.0;
uniform vec3 mottle_clay : source_color = vec3(1.25, 1.06, 0.82);
uniform vec3 mottle_dark : source_color = vec3(0.6, 0.55, 0.5);
uniform vec3 mottle_cold : source_color = vec3(0.9, 0.94, 0.98);
uniform float sky_occlusion = 1.0;   // how much the baked sky visibility (UV2.x) takes from the ambient light
uniform float rain = 0.0;            // (Witzkrieg) rain on the standing water: 0 none (the Front), 1 steady
// (Witzkrieg, the art pass) the reusable wetness (shaders/include/wetness.gdshaderinc):
// `wetness` 0 (the default, the Drowned Front) changes nothing
#include "res://shaders/include/wetness.gdshaderinc"
// (Witzkrieg material milestone) the layered wetness: absorbed, film
// (clearcoat), pooled, runoff. Inert at wl_wetness 0 (the default: the
// Drowned Front and the art pass are unchanged).
#include "res://shaders/include/wet_layers.gdshaderinc"
uniform float wet_ground_y = -2.2;   // the trench floor's height: soaked up to wet_ground_band above it

// (Witzkrieg, 2 Dec) Rain falling on standing water: rings spreading from
// where drops land, a fresh place each time. `rain` 0 (the default, the
// Drowned Front) leaves the water exactly as it was.
vec2 rr_hash(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}
// the slope (world xz) the rings put on still water at p (m)
vec2 rain_rings(vec2 p, float t) {
	vec2 g = vec2(0.0);
	for (int layer = 0; layer < 2; layer++) {
		float cell = layer == 0 ? 0.42 : 0.27;
		float rate = layer == 0 ? 0.85 : 1.15;
		vec2 q = p / cell + float(layer) * 13.7;
		vec2 i0 = floor(q);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 c = i0 + vec2(float(i), float(j));
				vec2 h = rr_hash(c);
				float tt = t * rate + h.x * 9.0;
				float age = fract(tt);
				vec2 ctr = c + 0.15 + 0.7 * rr_hash(c + 17.31 * floor(tt) + 3.7);
				vec2 d = q - ctr;
				float r = length(d);
				float x = (r - age * 1.1) * 7.0;
				float env = (1.0 - age) * (1.0 - age) * step(abs(x), 3.14159);
				g += (d / max(r, 0.001)) * cos(x) * env * (0.5 + 0.5 * cos(x * 0.5));
			}
		}
	}
	return g * 0.5;
}
uniform float sky_floor = 0.12;      // never darker than this: deep, not crushed

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vcol = COLOR;
	skyv = UV2.x;
	pud = UV2.y;
}

// A tangent-space normal from a normal map: x and y from red and green, z
// rebuilt (the maps are imported compressed to two channels, so blue reads
// as 0). The maps are OpenGL-style, like everything Godot uses: red leans
// toward +u, green toward the TOP of the image, i.e. toward -v (v runs down
// the image).
vec3 tangent_n(sampler2D t, vec2 uv) {
	vec2 xy = texture(t, uv).rg * 2.0 - 1.0;
	return vec3(xy, sqrt(max(1.0 - dot(xy, xy), 0.0)));
}

// ...sampled flat on the ground (u along +X, v along +Z) to world: green
// leans toward -Z.
vec3 top_n(sampler2D t, vec2 uv) {
	vec3 n = tangent_n(t, uv);
	return normalize(vec3(n.x, n.z, -n.y));
}

// Parallax occlusion: march the view ray down into the height map (B of
// floor_ard, 1 = crest) and return where it first goes under the surface.
// World-top projection: u runs along +X, v along +Z, the surface faces +Y.
vec2 floor_parallax(vec2 uv, vec3 to_eye, float steps, float amount) {
	vec2 gx = dFdx(uv);
	vec2 gy = dFdy(uv);
	float layer = 1.0 / steps;
	vec2 shift = -to_eye.xz / max(to_eye.y, 0.3) * (floor_depth / floor_tile) * amount;
	vec2 duv = shift * layer;
	vec2 p = uv;
	float ray = 0.0;
	float under = 1.0 - textureGrad(floor_ard, p, gx, gy).b;
	for (int i = 0; i < 24; i++) {
		if (float(i) >= steps || ray >= under) {
			break;
		}
		p += duv;
		ray += layer;
		under = 1.0 - textureGrad(floor_ard, p, gx, gy).b;
	}
	// between the last step above the surface and the first below it
	vec2 prev = p - duv;
	float before = (1.0 - textureGrad(floor_ard, prev, gx, gy).b) - (ray - layer);
	float after = under - ray;
	float t = after / min(after - before, -0.0001);
	return mix(p, prev, clamp(t, 0.0, 1.0));
}

void fragment() {
	vec3 n = normalize(wnrm);
	float wet = vcol.r;
	float on_floor = vcol.g;
	float sd = vcol.b * 2.0;
	vec4 nz = texture(noise_tex, wpos.xz * 0.025);
	vec4 nz2 = texture(noise_tex, wpos.xz * 0.11 + 0.37);
	float damage = vcol.a;
	// --- flat ground: the brown mud (exposed earth) near the trenches, firm further off
	vec2 uv = wpos.xz / mud_tile;
	vec2 euv = wpos.xz / wall_tile;
	vec2 euv2 = euv * 0.71 + vec2(0.43, 0.17);              // a second, larger sample to break the repeat
	float pick = smoothstep(0.35, 0.65, nz.b);
	vec3 ea = mix(texture(wall_a, euv).rgb, texture(wall_a, euv2).rgb, pick);
	vec4 eard = mix(texture(wall_ard, euv), texture(wall_ard, euv2), pick);
	vec3 en = normalize(mix(top_n(wall_n, euv), top_n(wall_n, euv2), pick));
	ea *= wall_tint * earth_darkness;
	vec3 fa = texture(firm_a, uv * 0.8 + 0.71).rgb * firm_tint;
	float fr = texture(firm_r, uv * 0.8 + 0.71).r;
	vec3 fn = top_n(firm_n, uv * 0.8 + 0.71);
	float firm = smoothstep(2.5, 7.0, sd + (nz.r - 0.5) * 6.0) * (1.0 - on_floor);
	// churned: most of the field is thrown-up earth, the firm ground only in patches
	firm *= 1.0 - churned * smoothstep(0.25, 0.7, nz2.a + 0.25);
	vec3 alb = mix(ea, fa, firm);
	float rough = mix(eard.g, fr, firm);
	vec3 tn = normalize(mix(en, fn, firm));
	float ao = mix(eard.r, 1.0, firm);
	// rocks up top: on the rim where the wall breaks over, where damaged, and in patches
	vec2 ruv = wpos.xz / rock_tile + vec2(0.21, 0.63);
	vec4 rard = texture(rocks_ard, ruv);
	float rim = smoothstep(0.05, 0.3, sd) * (1.0 - smoothstep(0.8, 1.5, sd + (nz2.r - 0.5)));
	float want = max(max(rim * smoothstep(0.35, 0.65, nz2.r + 0.15), damage), smoothstep(0.7, 0.8, nz.g) * 0.85) * rocks * (1.0 - on_floor);
	// height blend: the stones show where they stand above the mud
	float rk = smoothstep(0.0, 0.25, want * 1.25 - (1.0 - rard.b) * 0.55);
	alb = mix(alb, texture(rocks_a, ruv).rgb * rock_darkness, rk);
	rough = mix(rough, rard.g, rk);
	tn = normalize(mix(tn, top_n(rocks_n, ruv), rk));
	ao = mix(ao, rard.r, rk);
	// churned: more stones out in the open
	if (churned > 0.0) {
		float scat = smoothstep(0.55, 0.85, nz2.g * 0.6 + texture(noise_tex, wpos.xz * 0.37).r * 0.55) * churned * (1.0 - on_floor) * smoothstep(1.0, 3.0, sd);
		float rk2 = smoothstep(0.0, 0.25, scat * 1.3 - (1.0 - rard.b) * 0.5);
		alb = mix(alb, texture(rocks_a, ruv).rgb * rock_darkness * 0.85, rk2);
		rough = mix(rough, rard.g, rk2);
		tn = normalize(mix(tn, top_n(rocks_n, ruv), rk2));
	}
	// --- walls: the brown mud, mapped on X or Z by which way the wall faces
	float wall = smoothstep(0.35, 0.65, 1.0 - n.y);
	vec3 an = abs(n);
	float wx = an.x / max(an.x + an.z, 0.001);
	vec2 uvx = vec2(wpos.z, -wpos.y) / wall_tile;
	vec2 uvz = vec2(wpos.x, -wpos.y) / wall_tile;
	vec2 uvx2 = uvx * 0.71 + vec2(0.29, 0.57);
	vec2 uvz2 = uvz * 0.71 + vec2(0.29, 0.57);
	float wpick = smoothstep(0.35, 0.65, texture(noise_tex, vec2(wpos.x + wpos.z, wpos.y) * 0.05).b);
	vec3 wa = mix(mix(texture(wall_a, uvz).rgb, texture(wall_a, uvx).rgb, wx), mix(texture(wall_a, uvz2).rgb, texture(wall_a, uvx2).rgb, wx), wpick);
	vec4 ward = mix(mix(texture(wall_ard, uvz), texture(wall_ard, uvx), wx), mix(texture(wall_ard, uvz2), texture(wall_ard, uvx2), wx), wpick);
	vec3 wnx = mix(tangent_n(wall_n, uvx), tangent_n(wall_n, uvx2), wpick);
	vec3 wnz = mix(tangent_n(wall_n, uvz), tangent_n(wall_n, uvz2), wpick);
	// tangent-space to world for the two wall projections. On a wall facing
	// X, u runs along +Z and v down the wall (-Y), so red leans toward +Z and
	// green (toward the top of the image) toward +Y, whichever way the wall
	// faces; on a wall facing Z, u runs along +X. The lean is added to the
	// wall's own normal, so the slope of the cut is kept.
	vec3 lean_x = vec3(0.0, wnx.y, wnx.x);
	vec3 lean_z = vec3(wnz.x, wnz.y, 0.0);
	// rocks in the wall: where it has slumped or been broken down, and some at the foot
	float foot = 1.0 - smoothstep(0.0, 0.8, sd);
	vec2 rux = vec2(wpos.z, -wpos.y) / rock_tile;
	vec2 ruz = vec2(wpos.x, -wpos.y) / rock_tile;
	vec4 wrard = mix(texture(rocks_ard, ruz), texture(rocks_ard, rux), wx);
	float wwant = max(damage, foot * smoothstep(0.5, 0.75, nz2.g) * 0.7) * rocks;
	float wrk = smoothstep(0.0, 0.25, wwant * 1.25 - (1.0 - wrard.b) * 0.55);
	if (wrk > 0.001) {
		vec3 ra = mix(texture(rocks_a, ruz).rgb, texture(rocks_a, rux).rgb, wx) * rock_darkness;
		wa = mix(wa * wall_tint * wall_darkness, ra, wrk);
		vec3 rnx = tangent_n(rocks_n, rux);
		vec3 rnz = tangent_n(rocks_n, ruz);
		lean_x = mix(lean_x, vec3(0.0, rnx.y, rnx.x), wrk);
		lean_z = mix(lean_z, vec3(rnz.x, rnz.y, 0.0), wrk);
		ward = mix(ward, wrard, wrk);
	} else {
		wa *= wall_tint * wall_darkness;
	}
	vec3 wn = normalize(n + mix(lean_z, lean_x, wx) * wall_normal_strength);
	// the foot of the wall is wetter and darker, the top a little drier
	wa *= mix(1.0, 0.62, foot * 0.8);
	alb = mix(alb, wa, wall);
	rough = mix(rough, mix(ward.g, ward.g * 0.75, foot), wall);
	ao = mix(ao, ward.r, wall);
	vec3 wn_world = normalize(mix(normalize(n + (tn - vec3(0.0, 1.0, 0.0)) * 1.0), wn, wall));
	// --- wetness: everything soaked, darker and glossier the wetter
	alb *= brightness * mix(1.0, 0.8, wet);
	rough = max(mix(rough, rough * 0.6, wet), 0.24);
	// --- churned: clods in the light, and the wet tops of them glinting
	if (churned > 0.0) {
		float open_ = (1.0 - on_floor) * (1.0 - wall) * smoothstep(0.6, 2.5, sd);
		float e1 = 0.9, e2 = 3.3;
		vec2 p1 = wpos.xz * e1 * 0.11, p2 = wpos.xz * e2 * 0.11 + 0.5;
		float o = 0.004;
		float h0 = texture(noise_tex, p1).r * 0.7 + texture(noise_tex, p2).g * 0.3;
		float hx = texture(noise_tex, p1 + vec2(o, 0.0)).r * 0.7 + texture(noise_tex, p2 + vec2(o, 0.0)).g * 0.3;
		float hz = texture(noise_tex, p1 + vec2(0.0, o)).r * 0.7 + texture(noise_tex, p2 + vec2(0.0, o)).g * 0.3;
		vec3 cn = normalize(vec3(-(hx - h0), o * 1.4, -(hz - h0)));
		wn_world = normalize(mix(wn_world, normalize(wn_world + (cn - vec3(0.0, 1.0, 0.0)) * churn_relief), open_ * churned));
		// the crests lighter and the hollows darker (light caught on the lumps)
		alb *= mix(1.0, mix(0.72, 1.12, smoothstep(0.35, 0.7, h0)), open_ * churned);
		// wet clod tops glossy, in patches: they catch the sky
		float gloss = smoothstep(0.55, 0.75, h0) * smoothstep(0.4, 0.7, nz2.r * 0.7 + wet * 0.5) * open_ * churned;
		rough = mix(rough, churn_gloss, gloss);
	}
	// --- the trench floor: the scanned mud, given depth by parallax
	float fw = floor_scan ? on_floor * (1.0 - wall) : 0.0;
	float f_wet = 0.0;
	vec3 f_alb = vec3(0.0);
	float f_rough = 1.0;
	vec3 f_n = n;
	float f_ao = 1.0;
	float f_h = 0.6;
	float f_film = 0.0;
	if (fw > 0.001) {
		vec3 to_eye = CAMERA_POSITION_WORLD - wpos;
		float dist = length(to_eye);
		to_eye /= max(dist, 0.001);
		vec2 fuv = wpos.xz / floor_tile + vec2(0.37, 0.11);
		float near = 1.0 - smoothstep(floor_parallax_range * 0.5, floor_parallax_range, dist);
		if (near > 0.0) {
			fuv = floor_parallax(fuv, to_eye, mix(6.0, 20.0, near), near);
		}
		vec4 ard = texture(floor_ard, fuv);
		float h = ard.b;
		f_h = h;
		f_ao = ard.r;
		// albedo: the scan, darker, warmer and more saturated (soaked clay mud),
		// with a slow variation across the floor so the tiling does not show
		vec3 a = texture(floor_a, fuv).rgb * floor_tint;
		float lum = dot(a, vec3(0.299, 0.587, 0.114));
		a = mix(vec3(lum), a, floor_saturation) * floor_darkness;
		a *= mix(0.78, 1.18, nz.r) * mix(0.9, 1.08, nz2.g);
		a *= mix(1.0, f_ao, 0.35);
		// wet: the low parts of the mud darker (water soaking down into them)
		float soak = smoothstep(0.7, 0.3, h) * (0.4 + 0.6 * wet);
		a *= mix(1.0, 0.6, soak);
		// roughness: the scan's own (rough crumbs, slicker smears), and a film of
		// water on everything below the crests: wet sheen, not a mirror
		float r = ard.g * 1.05 + 0.18;
		float film = soak * (0.55 + 0.45 * smoothstep(0.3, 0.7, nz2.r));
		r = mix(r, 0.16 + ard.g * 0.25, film);
		f_film = film;
		// normal: OpenGL convention (green = toward the top of the image, which
		// is -Z in this world-top projection); z rebuilt in case it was
		// compressed to two channels
		vec2 nxy = texture(floor_n, fuv).rg * 2.0 - 1.0;
		vec3 tn_f = vec3(nxy, sqrt(max(1.0 - dot(nxy, nxy), 0.0)));
		vec3 fn_world = normalize(vec3(tn_f.x, tn_f.z, -tn_f.y));
		vec3 bent = normalize(n + (fn_world - vec3(0.0, 1.0, 0.0)) * floor_normal_strength);
		// standing water in the deepest hollows, in patches
		float pool = smoothstep(floor_water + 0.05, floor_water - 0.03, h) * smoothstep(0.35, 0.6, nz2.b * 0.6 + nz.g * 0.4 + wet * 0.25);
		a = mix(a, floor_water_col * mix(0.85, 1.1, nz.b), pool * 0.85);
		r = mix(r, max(0.1, water_rough_min), pool);
		f_wet = pool;
		bent = normalize(mix(bent, n, pool * 0.9));
		f_alb = a;
		f_rough = r;
		f_n = bent;
	}
	// --- puddles: flat, low, wet places
	float flat_ = smoothstep(0.92, 0.985, n.y);
	float pm = smoothstep(0.62, 0.7, nz2.b * 0.55 + nz.g * 0.5 + wet * 0.35 * puddles) * flat_;
	pm *= mix(0.6, 1.0, on_floor) * (1.0 - fw);       // the floor has its own pools
	vec3 wcol = water_col * mix(0.85, 1.15, nz.b);
	alb = mix(alb, wcol, pm * 0.9);
	rough = mix(rough, max(puddle_rough, water_rough_min), pm);
	wn_world = normalize(mix(wn_world, n, pm));
	alb = mix(alb, f_alb, fw);
	rough = mix(rough, f_rough, fw);
	wn_world = normalize(mix(wn_world, f_n, fw));
	if (mottle > 0.0) {
		float m1 = texture(noise_tex, wpos.xz * 0.06 + vec2(0.13, 0.41) + wpos.y * 0.03).r;
		float m2 = texture(noise_tex, wpos.xz * 0.21 + vec2(0.71, 0.29) + wpos.y * 0.08).g;
		float clay = smoothstep(0.56, 0.74, m1 * 0.7 + m2 * 0.3);
		float dark = smoothstep(0.58, 0.78, (1.0 - m1) * 0.6 + m2 * 0.4);
		float cold = smoothstep(0.6, 0.82, texture(noise_tex, wpos.xz * 0.04 + vec2(0.6, 0.2)).b);
		vec3 k = mix(vec3(1.0), mottle_clay, clay);
		k = mix(k, mottle_dark, dark);
		k = mix(k, mottle_cold, cold * 0.7);
		alb *= mix(vec3(1.0), k, mottle);
	}
	// --- drier ground up top, away from the trenches: matte, a little lighter, in patches
	float dry = smoothstep(1.2, 3.5, sd) * smoothstep(0.35, 0.7, nz.r) * dry_ground * (1.0 - on_floor);
	alb *= mix(1.0, 1.12, dry);
	rough = mix(rough, max(rough, 0.93), dry);
	// --- (Witzkrieg) rain-soaked: saturated, sheened in patches, streaked down the walls
	if (wetness > 0.0) {
		float ns = 1.0;
		wet_surface(wpos, n, max(wpos.y - wet_ground_y, 0.0) * (1.0 - on_floor), TIME, alb, rough, ns);
		wn_world = normalize(mix(n, wn_world, ns));
	}
	float wl_cc = 0.0;
	float wl_ccr = 0.2;
	if (wl_wetness > 0.0) {
		// cavities: the hollows of whichever scan is showing (earth, wall, floor)
		float hgt = mix(mix(eard.b, ward.b, wall), f_h, fw);
		float cav = 1.0 - smoothstep(0.3, 0.75, hgt);
		float flat_k;
		wet_layers(wpos, n, max(wpos.y - wet_ground_y, 0.0) * (1.0 - on_floor), max(skyv, 0.35), cav, 0.0, TIME, alb, rough, flat_k, wl_cc, wl_ccr);
		wn_world = normalize(mix(wn_world, n, flat_k));
		// the floor's own film of water below the crests: a film too
		wl_cc = max(wl_cc, f_film * fw * wl_clearcoat * 0.8);
	}
	// --- shallow puddles in the floor's low places: dark muddy water, a soaked
	// rim round it; an irregular edge; flat, with the faintest stir
	float wmask = max(pm * (1.0 - fw), f_wet * fw);
	float pv = pud * puddle_amount;
	if (pv > 0.01) {
		float edge_n = (nz2.b - 0.5) * 0.4 + (nz.a - 0.5) * 0.25;
		float water = smoothstep(0.3, 0.55, pv + edge_n);
		float rim = smoothstep(0.05, 0.3, pv + edge_n) * (1.0 - water);
		alb = mix(alb, alb * 0.62, rim);
		rough = mix(rough, rough * 0.5, rim);
		wl_cc = max(wl_cc, rim * wl_clearcoat * step(0.001, wl_wetness));
		vec3 pc = puddle_col * mix(0.85, 1.15, nz.b);
		alb = mix(alb, pc, water * 0.94);
		rough = mix(rough, max(floor_water_rough, water_rough_min), water);
		wmask = max(wmask, water);
		vec2 st = wpos.xz * 3.0 + vec2(TIME * 0.05, TIME * 0.03);
		vec3 stir = vec3(texture(noise_tex, st * 0.11).r - 0.5, 0.0, texture(noise_tex, st * 0.11 + 0.5).g - 0.5) * 0.06;
		wn_world = normalize(mix(wn_world, normalize(n + stir), water));
	}
	if (rain > 0.0 && wmask > 0.01) {
		vec2 rg = rain_rings(wpos.xz, TIME) * rain * wmask;
		wn_world = normalize(wn_world + vec3(rg.x, 0.0, rg.y) * 0.35);
	}
	AO = mix(ao, f_ao, fw) * mix(1.0, max(skyv, sky_floor), sky_occlusion);
	AO_LIGHT_AFFECT = 0.15;
	ALBEDO = alb;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = mix(0.3, water_specular * mix(0.45, 1.0, skyv), wmask);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn_world, 0.0)).xyz);
	CLEARCOAT = wl_cc;
	CLEARCOAT_ROUGHNESS = wl_ccr;
	if (debug_view == 1) {
		ALBEDO = vec3(0.0);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		AO = 1.0;
		EMISSION = wn_world * 0.5 + 0.5;
	}
	if (debug_view == 3) {                 // the albedo as it is, unlit (parallax tests)
		EMISSION = alb;
		ALBEDO = vec3(0.0);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	}
}
