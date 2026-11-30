shader_type spatial;
// Bunker concrete: the walls, floors and ceilings of the bunkers (LevelArt).
// Poly Haven maps (cracked_concrete_02 for walls and ceilings, concrete_floor_damaged_01
// for floors), projected in world space by the face's own axis (every bunker surface is
// axis-aligned) and sampled twice at different scales so the repeat doesn't show.
//
// What LevelArt tells each vertex:
//   UV2.x   height above this cell's floor (m)
//   COLOR.r wear: how far gone this stretch is (damp, grime, mud); deeper bunkers are worse
//   COLOR.g limewash: walls painted once, now flaking (0 bare concrete)
//   (every pattern below is placed by world position, so neighbouring cells join without a seam)
//
// Textures: albedo; normal (OpenGL); orm = R ambient occlusion, G roughness, B height.

render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float metres_per_tile = 2.5;
uniform vec3 tint : source_color = vec3(1.0);
uniform float normal_strength = 0.8;
uniform float desaturate = 0.35;
uniform int surface = 0;                         // 0 wall, 1 floor, 2 ceiling
uniform vec3 damp_tint : source_color = vec3(0.55, 0.52, 0.47);
uniform vec3 salt : source_color = vec3(0.78, 0.76, 0.70);
uniform vec3 lime : source_color = vec3(0.56, 0.54, 0.48);
uniform vec3 mud : source_color = vec3(0.24, 0.18, 0.12);
uniform vec3 soot : source_color = vec3(0.18, 0.16, 0.14);

varying vec3 v_world;
varying vec3 v_wn;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	return vnoise(p) * 0.55 + vnoise(p * 2.13 + 7.1) * 0.3 + vnoise(p * 4.7 - 3.3) * 0.15;
}

void fragment() {
	vec3 n = normalize(v_wn);
	vec3 an = abs(n);
	// the face's own plane: uv, and the world directions of its tangent (u) and bitangent (up the image)
	vec2 uv;
	vec3 t;
	vec3 b;
	float along;                                  // the distance along a wall, for streaks
	float perp;                                   // where the wall stands, so parallel walls stain differently
	if (an.y > an.x && an.y > an.z) {
		if (n.y > 0.0) { uv = v_world.xz; t = vec3(1, 0, 0); b = vec3(0, 0, -1); }
		else { uv = vec2(v_world.x, -v_world.z); t = vec3(1, 0, 0); b = vec3(0, 0, 1); }
		along = v_world.x;
		perp = v_world.z;
	} else if (an.x > an.z) {
		float s = sign(n.x);
		uv = vec2(-s * v_world.z, -v_world.y); t = vec3(0, 0, -s); b = vec3(0, 1, 0);
		along = v_world.z;
		perp = v_world.x;
	} else {
		float s = sign(n.z);
		uv = vec2(s * v_world.x, -v_world.y); t = vec3(s, 0, 0); b = vec3(0, 1, 0);
		along = v_world.x;
		perp = v_world.z;
	}
	vec2 tuv = uv / metres_per_tile;
	// two samples, the second larger and shifted, mixed by a slow noise: no repeat to see
	float mixer = smoothstep(0.3, 0.7, fbm(uv * 0.23 + perp * 0.31));
	vec2 tuv2 = tuv * 0.617 + vec2(0.37, 0.71);
	vec3 alb = mix(texture(albedo_tex, tuv).rgb, texture(albedo_tex, tuv2).rgb, mixer);
	vec3 orm = mix(texture(orm_tex, tuv).rgb, texture(orm_tex, tuv2).rgb, mixer);
	vec3 nts = mix(texture(normal_tex, tuv).rgb, texture(normal_tex, tuv2).rgb, mixer) * 2.0 - 1.0;
	nts.xy *= normal_strength;
	// a broad, uneven tone over the whole surface; concrete is grey, the lamps are warm enough
	alb = mix(alb, vec3(dot(alb, vec3(0.3, 0.55, 0.15))), desaturate);
	alb *= tint * mix(0.82, 1.12, fbm(uv * 0.6 + 3.0));
	float rough = orm.g;
	float wear = COLOR.r;
	// (30 Nov) the masks (paint, damp, mud) read the height at one fixed, coarse mip:
	// read at whatever mip the distance picked, their edges moved as you walked up
	float height = mix(textureLod(orm_tex, tuv, 6.0).b, textureLod(orm_tex, tuv2, 6.0).b, mixer);
	float h = UV2.x;

	if (surface == 0) {
		// limewash, flaking where the concrete underneath stands proud and where the damp has been at it
		float flake = fbm(uv * 3.1) * 0.6 + height * 0.4;
		float keep = COLOR.g * smoothstep(0.26, 0.46, flake + 0.18 - wear * 0.25 - (1.0 - smoothstep(0.4, 1.4, h)) * 0.35);
		// thin lime over concrete: the texture still shows through it
		float luma = dot(alb, vec3(0.3, 0.55, 0.15));
		vec3 paint = lime * mix(0.82, 1.0, vnoise(uv * 1.7)) * (0.72 + luma * 0.9);
		alb = mix(alb, paint, keep);
		rough = mix(rough, 0.93, keep);
		nts.xy *= 1.0 - keep * 0.7;
		// damp up from the floor: darkest at the foot, fading up to a ragged tide line
		// that climbs in fingers, with a faint bloom of salt where it dries
		float rag = (fbm(vec2(along * 1.3, perp * 0.53)) - 0.5) * 0.55 + (fbm(vec2(along * 4.7, h * 1.3 + perp)) - 0.5) * 0.22;
		float tide = 0.32 + wear * 0.5 + rag + (height - 0.5) * 0.12;
		float wet = 1.0 - smoothstep(tide - 0.3, tide + 0.02, h);
		float edge = smoothstep(tide - 0.06, tide + 0.01, h) * (1.0 - smoothstep(tide + 0.01, tide + 0.09, h));
		alb = mix(alb, alb * damp_tint, wet * 0.75);
		alb = mix(alb, alb * 0.85 + salt * 0.18, edge * 0.5 * (0.3 + wear));
		alb = mix(alb, mud * (0.8 + height * 0.4), (1.0 - smoothstep(0.0, 0.14 + rag * 0.1, h)) * 0.6);
		rough = mix(rough, 0.45, wet * 0.6);
		// water run down from the slab above, in streaks
		float streak = smoothstep(0.55, 0.85, fbm(vec2(along * 5.0, h * 0.18 + perp * 0.71)));
		float from_top = smoothstep(0.2, 1.8, h) * (0.35 + wear);
		alb *= 1.0 - streak * from_top * (0.4 + keep * 0.2);
		// lamp smoke and years of breath under the slab
		alb = mix(alb, soot, smoothstep(1.7, 2.6, h + rag * 0.4) * 0.45);
		rough = mix(rough, 0.6, streak * from_top * 0.5);
	} else if (surface == 1) {
		// mud walked in, thicker where the floor is low, and the wear on it
		float m = smoothstep(0.45, 0.75, fbm(uv * 0.9) + (0.5 - height) * 0.5 + wear * 0.35);
		alb = mix(alb, mud * mix(0.9, 1.3, height), m * 0.55);
		rough = mix(rough, 0.55, m * 0.6 * (1.0 - height));
		alb *= mix(1.05, 0.88, wear);
	} else {
		// the underside of the slab: dark, sooted, wet patches seeping through
		float seep = smoothstep(0.55, 0.8, fbm(uv * 0.8) + wear * 0.2);
		alb = mix(alb, soot, 0.35 + wear * 0.2);
		alb *= 1.0 - seep * 0.35;
		rough = mix(rough, 0.5, seep * 0.6);
	}

	ALBEDO = alb;
	ROUGHNESS = clamp(rough, 0.42, 1.0);       // no sharp glints to sparkle on the bumps
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.6;
	vec3 nw = normalize(t * nts.x + b * nts.y + n * max(nts.z, 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
