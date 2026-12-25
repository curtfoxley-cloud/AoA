shader_type canvas_item;
render_mode unshaded;
// It runs once each time a town changes hands, not in every frame: CampaignMap keeps the result as a picture.
// Colors the engraved map by owner, as a printer's hand would: a pale wash, and a strong line of color inside each border.
uniform sampler2D land : filter_nearest, repeat_disable;
uniform float owner[32];
uniform vec3 wash[3];
uniform vec2 cell = vec2(0.0011, 0.0025);

float at(vec2 uv) {
	vec4 t = textureLod(land, uv, 0.0);
	return t.g > 0.5 ? -1.0 : owner[int(t.r * 255.0 / 8.0 + 0.5)];
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float mine = at(UV);
	float same = 0.0, edge = 0.0;
	for (int r = 1; r <= 4; r++) {
		for (int k = 0; k < 12; k++) {
			vec2 o = vec2(cos(float(k) * 0.5236 + float(r)), sin(float(k) * 0.5236 + float(r))) * cell * float(r) * 1.6;
			float s = at(UV + o);
			same += s == mine ? 1.0 : 0.0;
		}
	}
	edge = 1.0 - same / 48.0;
	if (mine >= 0.0) {
		vec3 w = wash[int(mine + 0.5)];
		float blot = 0.75 + 0.5 * noise(UV * vec2(90.0, 41.0));
		c *= mix(vec3(1.0), w, (0.34 + 0.95 * smoothstep(0.0, 0.5, edge)) * min(1.0, blot));
	} else {
		c *= 0.93;
	}
	vec2 m = UV - 0.5;
	c = mix(c, c * vec3(0.80, 0.70, 0.55), smoothstep(0.35, 1.0, dot(m, m) * 2.0) * 0.8);
	COLOR = vec4(c, 1.0);
}
