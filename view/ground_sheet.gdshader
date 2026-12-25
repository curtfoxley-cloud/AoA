shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Draws the two sheets that the ground shader and the plants read, from the shapes in BattleTerrain.
// lines: red road, green plot edge (both 0 to 20 m), blue woods, alpha village (both -20 to 20 m, more is inside).
// map:   red kind times 20, green gentle brightness, blue distance to the river bank (-20 to 20 m, below zero in the water).
const float PAD = 600.0;
uniform bool map = false;
uniform vec2 field;
uniform sampler2D plots : filter_nearest, repeat_disable;
uniform vec4 woods[10];      // x, y, rx, ry
uniform float turn[10];
uniform int wood_n = 0;
uniform vec3 towns[6];       // x, y, radius
uniform int town_n = 0;
uniform vec4 roads[24];      // from, to
uniform int road_n = 0;
uniform vec4 river[16];      // from, to
uniform float river_w[16];
uniform int river_n = 0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y) * 2.0 - 1.0;
}
float soft(vec2 p) { return noise(p * 0.012) * 0.65 + noise(p * 0.027 + 7.0) * 0.35; }
float near(vec2 p, vec4 s) {
	vec2 d = s.zw - s.xy;
	return distance(p, s.xy + d * clamp(dot(p - s.xy, d) / max(dot(d, d), 0.001), 0.0, 1.0));
}

void fragment() {
	vec2 p = UV * (field + PAD * 2.0) - PAD;
	vec2 q = vec2(0.9838 * p.x - 0.1790 * p.y, 0.1790 * p.x + 0.9838 * p.y);
	vec2 cell = floor(q / vec2(130.0, 90.0));
	vec2 e = q - cell * vec2(130.0, 90.0);
	e = min(e, vec2(130.0, 90.0) - e);
	float edge = min(e.x, e.y);
	float kind = edge < 3.0 ? 0.0 : floor(texture(plots, (cell + 16.5) / 32.0).r * 255.0 / 20.0 + 0.5);
	float wood = -20.0;
	for (int i = 0; i < wood_n; i++) {
		vec2 d = p - woods[i].xy;
		float c = cos(-turn[i]); float s = sin(-turn[i]);
		vec2 u = vec2(d.x * c - d.y * s, d.x * s + d.y * c) / woods[i].zw;
		wood = max(wood, (1.0 - length(u)) * min(woods[i].z, woods[i].w));
	}
	wood += 5.0 + 3.0 * soft(p * 6.0);
	if (wood > 0.0) { kind = 5.0; }
	float yard = -20.0;
	for (int i = 0; i < town_n; i++) { yard = max(yard, towns[i].z + 8.0 * soft(p * 5.0) - distance(p, towns[i].xy)); }
	if (yard > 0.0) { kind = 7.0; }
	float way = 99.0;
	for (int i = 0; i < road_n; i++) { way = min(way, near(p, roads[i])); }
	if (way < 4.6) { kind = 6.0; }
	float bank = 20.0;
	for (int i = 0; i < river_n; i++) { bank = min(bank, near(p, river[i]) - river_w[i]); }
	if (river_n > 0) { bank = clamp(bank + 2.5 * soft(p * 4.0), -20.0, 20.0); }
	if (bank < 0.0) { kind = 8.0; }
	if (map) {
		COLOR = vec4(kind * 20.0 / 255.0, clamp(0.5 + soft(p) * 0.3, 0.0, 1.0), (bank + 20.0) / 40.0, 1.0);
	} else {
		COLOR = vec4(min(way / 20.0, 1.0), min(edge / 20.0, 1.0), clamp(wood / 40.0 + 0.5, 0.0, 1.0), clamp(yard / 40.0 + 0.5, 0.0, 1.0));
	}
}
