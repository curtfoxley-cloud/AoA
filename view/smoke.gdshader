shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Powder smoke: soft billows of wash, with fine curved lines on the shaded side. No outline.
// INSTANCE_CUSTOM: x birth time, y seed, z life, w kind (0 smoke, 1 flash, 2 earth)
uniform float now;
varying float v_age;
varying flat float v_kind;
varying flat float v_seed;
varying flat float v_grid;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	float age = (now - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.z, 0.001);
	v_age = age;
	v_kind = INSTANCE_CUSTOM.w;
	v_seed = INSTANCE_CUSTOM.y;
	float size = length(MODEL_MATRIX[0].xyz) * (0.45 + 1.4 * sqrt(clamp(age, 0.0, 1.0)));
	if (age < 0.0 || age > 1.0) { size = 0.0; }
	v_grid = max(4.0, floor(size * 2.0 / 0.25));
	vec3 at = MODEL_MATRIX[3].xyz;
	at += vec3(5.0 + 3.0 * v_seed, 3.0 + 4.0 * v_seed, 1.5) * clamp(age, 0.0, 1.0) * (v_kind < 0.5 ? 1.0 : 0.2);
	at += INV_VIEW_MATRIX[0].xyz * VERTEX.x * size + INV_VIEW_MATRIX[1].xyz * VERTEX.y * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = noise(p * 1.9 + v_seed * 40.0) * 0.60 + noise(p * 4.3 + v_seed * 70.0) * 0.28 + noise(p * 9.0 + v_seed * 90.0) * 0.12;
	float body = 1.0 - length(p) - (n - 0.42) * 0.95;
	if (v_kind > 0.5 && v_kind < 1.5) {
		float f = smoothstep(0.05, 0.5, body);
		ALBEDO = mix(vec3(0.85, 0.42, 0.18), vec3(1.0, 0.93, 0.70), f);
		ALPHA = f;
	} else {
		float a = smoothstep(0.02, 0.42, body);                        // no outline: the edge melts into the air
		float shade = clamp(0.42 + p.y * 0.42 + p.x * 0.28 + (n - 0.5) * 1.5, 0.0, 1.0);
		vec3 c = mix(vec3(0.900, 0.875, 0.820), vec3(0.520, 0.495, 0.465), smoothstep(0.25, 0.95, shade));
		if (v_kind > 1.5) { c = mix(vec3(0.70, 0.58, 0.43), vec3(0.40, 0.31, 0.23), shade); }
		// Fine curved lines on the shaded side, as an engraver rounds a cloud.
		float q = (length(p - vec2(-0.5, -0.7)) + n * 0.22) * v_grid * 0.40;
		float w = fwidth(q);
		float line = smoothstep(0.30 - w, 0.30 + w * 0.5, abs(fract(q) - 0.5) - 0.42 + 0.34 * shade) * clamp(1.6 - w * 2.6, 0.0, 1.0);
		c = mix(c, vec3(0.36, 0.30, 0.27), line * 0.50 * smoothstep(0.40, 0.75, shade));
		ALBEDO = c;
		ALPHA = a * 0.90 * (1.0 - v_age * v_age);
	}
}
