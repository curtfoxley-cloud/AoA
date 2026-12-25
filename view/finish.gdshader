shader_type canvas_item;
render_mode unshaded;
// The last pass over the 3D picture, under the interface.
uniform vec3 tint = vec3(0.84, 0.80, 0.72);
uniform float color = 0.74;
uniform float dark = 1.34;
uniform sampler2D picture : hint_screen_texture, filter_nearest, repeat_disable;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 at = SCREEN_UV / SCREEN_PIXEL_SIZE;
	vec2 m = SCREEN_UV - 0.5;
	float corner = dot(m, m) * 2.0;
	vec3 c = textureLod(picture, SCREEN_UV, 0.0).rgb;
	// Grime. Color is held back, the darks sink to umber, and soot lies in uneven patches.
	float y = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(y), c, color);
	c = pow(c, vec3(dark)) * tint;
	float soot = noise(at * 0.006 + 11.0) * 0.6 + noise(at * 0.021) * 0.4;
	c *= 0.93 + 0.09 * soot;
	c += vec3(0.026, 0.020, 0.013);
	// Laid paper: faint fibres, and age that darkens the corners.
	float fibre = noise(at * vec2(0.9, 0.35)) * 0.5 + noise(at * 0.13) * 0.5;
	c *= 0.965 + 0.06 * fibre;
	c = mix(c, c * vec3(0.90, 0.80, 0.64), smoothstep(0.35, 1.0, corner + (noise(at * 0.008) - 0.5) * 0.35) * 0.65);
	COLOR = vec4(c, 1.0);
}
