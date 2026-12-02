// Rain falling on standing water: rings spreading from where drops land, a
// fresh place each time. rain_rings(p, t) is the slope (world xz) the rings
// put on still water at p (m). (The same function the Front's water shaders
// carry inline; Witzkrieg's shaders include it from here.)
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
