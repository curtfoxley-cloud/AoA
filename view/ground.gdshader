shader_type spatial;
render_mode unshaded;
// Ground drawn like a hand-colored copperplate engraving: paper, thin washes, and fine lines.
uniform sampler2D lines : filter_linear_mipmap, repeat_disable;
uniform sampler2D banks : filter_linear, repeat_disable;     // blue: distance to the river bank
uniform bool has_river = false;
uniform vec3 water = vec3(0.56, 0.61, 0.56);
uniform vec4 crossings[4];   // x, z, half width, 1 for a ford
uniform sampler2D plots : filter_nearest, repeat_disable;
uniform vec2 origin;
uniform vec2 span;
uniform vec2 field;
uniform vec3 wash_of[8];     // pasture, meadow, wheat, plough, stubble, woods, yard, mud
uniform float mud = 1.0;
uniform vec4 hills[8];       // x, z, radius, height
varying vec3 v_at;
varying vec3 v_up;

void vertex() { v_at = VERTEX; v_up = NORMAL; }

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// An ink line where d is near zero. half: line half width in metres. It never gets thinner than a pixel.
float pen(float d, float half_w) {
	float w = max(fwidth(d), 0.0001);
	return clamp((half_w + w * 0.6 - abs(d)) / w, 0.0, 1.0);
}
// Parallel lines, one per gap metres. They fade when they would crowd together.
float rule(float x, float gap, float half_w) {
	float q = x / gap;
	float w = fwidth(q);
	float d = abs(fract(q) - 0.5);
	return smoothstep(0.5 - half_w / gap - w, 0.5 - half_w / gap + w * 0.4, d) * clamp(1.5 - w * 4.5, 0.0, 1.0);
}

void fragment() {
	vec2 w = v_at.xz;
	vec2 hand = vec2(noise(w * 0.11), noise(w * 0.11 + 40.0)) - 0.5;         // an unsteady hand
	vec2 uv = (w + hand * 0.9 - origin) / span;
	vec4 l = texture(lines, uv);
	float way = l.r * 20.0;
	float wood = (l.b - 0.5) * 40.0;
	float yard = (l.a - 0.5) * 40.0;
	vec2 p = w + hand * 0.9;
	vec2 q = vec2(0.9838 * p.x - 0.1790 * p.y, 0.1790 * p.x + 0.9838 * p.y);
	vec2 cell = floor(q / vec2(130.0, 90.0));
	vec2 in_plot = q - cell * vec2(130.0, 90.0);
	vec2 e2 = min(in_plot, vec2(130.0, 90.0) - in_plot);
	float edge = min(e2.x, e2.y);
	vec4 plot = texture(plots, (cell + 16.5) / 32.0);
	int k = int(plot.r * 255.0 / 20.0 + 0.5);
	float shade = plot.g;

	vec3 paper = vec3(0.925, 0.865, 0.725);
	vec3 pale = wash_of[0];
	vec3 wash = k < 5 ? wash_of[k] : pale;
	wash = mix(wash, paper, 0.05 + 0.28 * shade);
	// Pigment pools at the edge of a wash and thins in the middle.
	float cloud = noise(w * 0.022) * 0.6 + noise(w * 0.07 + 9.0) * 0.4;
	vec3 c = mix(wash, paper, clamp(cloud * 0.75 - 0.18, 0.0, 0.6));
	float open = smoothstep(-0.4, 0.8, edge - 1.6);
	c = mix(pale, c, open);
	c *= 1.0 - 0.085 * smoothstep(7.0, 1.5, edge) * open;

	float ink = 0.0;
	float gaps = step(0.30, noise(q * 0.09 + 5.0));                           // the pen lifts now and then
	ink = max(ink, pen(edge - 1.6, 0.05) * 0.40 * gaps);
	float far_in = smoothstep(2.0, 4.0, edge);
	float breaks = smoothstep(0.30, 0.44, noise(vec2(q.x * 0.05, floor(q.y / 1.7) * 7.3)));
	if (k == 3) { ink = max(ink, rule(q.y, 1.7, 0.07) * 0.62 * far_in * breaks); }
	if (k == 2) { ink = max(ink, rule(q.y, 1.5, 0.05) * 0.40 * far_in * breaks); }
	if (k == 4) { ink = max(ink, rule(q.y, 2.2, 0.045) * 0.42 * far_in * breaks); }

	// Hill shading in wash, then hachures: strokes that run downhill, thicker where it is steeper.
	// Lehmann set out this system in 1799, and the staff maps of the period used it.
	float slope = length(v_up.xz) / max(v_up.y, 0.01);
	float away = dot(normalize(v_up.xz + 0.0001), normalize(vec2(0.8, -0.6)));
	c *= 1.0 - clamp(slope * (1.5 + 1.9 * away), -0.06, 0.46);
	c *= 1.0 + 0.13 * smoothstep(8.0, 20.0, v_at.y);                         // the crest catches the light
	float steepest = 0.0;
	vec4 hill = vec4(0.0);
	for (int i = 0; i < 8; i++) {
		vec2 d = w - hills[i].xy;
		float g = hills[i].z > 0.0 ? hills[i].w * length(d) * exp(-dot(d, d) / (hills[i].z * hills[i].z)) / (hills[i].z * hills[i].z) : 0.0;
		if (g > steepest) { steepest = g; hill = hills[i]; }
	}
	if (steepest > 0.012) {
		vec2 d = w - hill.xy;
		float turn = atan(d.y, d.x) / 6.2831853;
		float reach = length(d) / 15.0 + 0.22 * hash(vec2(floor(atan(d.y, d.x) * 60.0), 1.0));
		float ring = floor(reach);
		float along = fract(reach);
		float count = floor(6.2831853 * (ring + 0.5) * 15.0 / 2.7);
		float s = turn * count + hash(vec2(ring, 3.0));
		float gap = abs(fract(s) - 0.5);
		float px = count / (6.2831853 * max(length(d), 1.0)) * length(vec2(length(dFdx(w)), length(dFdy(w)))) * 0.75;
		float thick = clamp(steepest * 0.9, 0.02, 0.13) * smoothstep(1.0, 0.45, along);
		float mark = smoothstep(thick + px * 0.6, thick - px * 0.4, gap) * step(0.03, along) * step(along, 0.93);
		ink = max(ink, mix(mark, thick * 1.6, clamp(px * 2.2 - 0.5, 0.0, 1.0)) * (k >= 2 ? 0.42 : 0.66) * smoothstep(0.012, 0.035, steepest));
	}

	// Woods and village: one wash with a darker rim.
	float in_wood = smoothstep(-0.6, 0.6, wood);
	c = mix(c, mix(wash_of[5], paper, cloud * 0.35), in_wood);
	c *= 1.0 - 0.13 * in_wood * smoothstep(6.0, 0.0, wood);
	ink *= 1.0 - in_wood;
	ink = max(ink, in_wood * rule(w.x + w.y * 0.4, 0.9, 0.04) * 0.36 * smoothstep(0.50, 0.66, noise(w * 0.22 + 20.0)));
	float in_yard = smoothstep(-0.8, 0.8, yard);
	c = mix(c, mix(wash_of[6], paper, cloud * 0.5), in_yard);
	ink *= 1.0 - in_yard;

	// Roads: bare paper between two ink lines, with faint wheel ruts.
	float in_way = smoothstep(0.5, -0.5, way - 4.2);
	c = mix(c, vec3(0.955, 0.895, 0.755), in_way);
	ink = mix(ink, pen(way - 1.5, 0.08) * 0.30 * breaks, in_way);
	ink = max(ink, pen(way - 4.2, 0.06) * 0.70);

	// Water: a cool wash, with lines that follow the banks and spread toward the middle, as on period maps.
	float in_water = 0.0;
	if (has_river) {
		float bank = texture(banks, uv).b * 40.0 - 20.0;
		in_water = smoothstep(0.7, -0.7, bank);
		float deep = -bank;
		vec3 w_col = mix(water * 1.12, water * 0.86, smoothstep(0.0, 15.0, deep));
		w_col = mix(w_col, paper, cloud * 0.22);
		float lines_w = 0.0;
		for (int i = 0; i < 5; i++) {
			float at = 1.3 + float(i) * (1.6 + float(i) * 0.55);
			lines_w = max(lines_w, pen(deep - at, 0.05) * (0.62 - 0.09 * float(i)));
		}
		lines_w *= step(0.22, noise(w * 0.16 + 31.0));
		float shoal = 0.0;
		for (int i = 0; i < 4; i++) {
			if (crossings[i].w > 0.5) { shoal = max(shoal, smoothstep(crossings[i].z + 7.0, crossings[i].z - 5.0, distance(w, crossings[i].xy) + 6.0 * (cloud - 0.5))); }
		}
		w_col = mix(w_col, mix(wash_of[7] * 1.25, water, 0.35), shoal * 0.75);
		lines_w = max(lines_w * (1.0 - shoal * 0.6), shoal * step(0.80, noise(w * 0.9)) * 0.5);
		// A muddy margin, then the bank line.
		c = mix(c, wash_of[7] * 1.1, smoothstep(6.0, 0.5, bank) * 0.55 * (1.0 - in_water));
		in_way *= 1.0 - in_water;
		c = mix(c, w_col, in_water);
		ink = mix(ink, lines_w, in_water);
		ink = max(ink, pen(bank, 0.10) * 0.85 * (1.0 - shoal * 0.8));
	}

	// The wash stops past the field, and the paper is left bare.
	vec2 out2 = max(-w, w - field);
	float beyond = max(out2.x, out2.y);
	float bare = smoothstep(10.0, 230.0, beyond + (cloud - 0.5) * 130.0);
	c = mix(c, paper, bare);
	ink *= 1.0 - bare * 0.75;
	ink = max(ink, pen(beyond - 3.0, 0.35) * 0.8 * step(max(min(out2.x, out2.y), -9999.0), 3.3));

	// Bare, muddy patches where the grass is worn away.
	float worn = smoothstep(0.40, 0.85, noise(w * 0.018 + 60.0) * 0.45 + noise(w * 0.09) * 0.30 + noise(w * 0.7) * 0.25);
	worn = max(worn * 0.8, smoothstep(13.0, 4.0, way) * (0.35 + 0.6 * noise(w * 0.45)));       // carts and boots spread the road
	c = mix(c, wash_of[7], clamp(worn * 0.62 * mud, 0.0, 0.9) * (1.0 - in_way) * (1.0 - bare) * (1.0 - in_wood) * (1.0 - in_water));
	c = mix(c, wash_of[7] * 1.16, in_way * (0.35 + 0.35 * noise(w * 0.2)));
	// Aquatint grain: fine specks of tone that stay on the ground.
	c *= 0.93 + 0.10 * noise(w * 2.6) + 0.04 * noise(w * 0.8);
	c = mix(c, vec3(0.20, 0.135, 0.105), clamp(ink, 0.0, 1.0));
	ALBEDO = c;
}
