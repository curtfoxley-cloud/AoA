shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
stencil_mode read, write, compare_not_equal, 1;
// The shadow a figure throws on the ground: its own outline, laid flat away from the sun.
// The stencil stops two shadows from adding up, so a packed regiment stays readable.
// Shares instance data with sprite.gdshader.
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform vec2 cell = vec2(120.0, 120.0);
uniform vec2 grid = vec2(16.0, 8.0);
uniform vec2 foot = vec2(60.0, 21.0);
uniform float texel = 0.125;
uniform float fixed_row = -1.0;
uniform vec2 fall = vec2(1.0, -0.5);      // ground direction of the shadow, times length per metre of height
uniform vec4 ink = vec4(0.0, 0.0, 0.0, 0.4);
varying vec2 v_ground;

void vertex() {
	vec2 along = normalize(fall);
	vec2 across = vec2(-along.y, along.x);
	float sun_yaw = atan(along.x, -along.y);          // the figure as the sun sees it
	float row = fixed_row >= 0.0 ? fixed_row : mod(round((INSTANCE_CUSTOM.x - sun_yaw + 1.5707963) / 0.78539816), 8.0);
	vec2 p = VERTEX.xy + 0.5;
	UV = (vec2(INSTANCE_CUSTOM.y + p.x, row + 1.0 - p.y)) / grid;
	vec2 off = (p * cell - foot) * texel;
	vec2 g = across * off.x + fall * off.y;
	vec3 at = MODEL_MATRIX[3].xyz + vec3(g.x, 0.15, g.y);
	v_ground = at.xz;
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	vec4 near = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at + INV_VIEW_MATRIX[2].xyz * 2.4, 1.0);
	POSITION = vec4(clip.xy, near.z / near.w * clip.w, clip.w);
}

void fragment() {
	if (texture(sheet, UV).a < 0.4) { discard; }
	// Shade ruled in fine lines, which turn to a flat tone at a distance.
	float q = (v_ground.x + v_ground.y * 0.6) / 0.46;
	float w = fwidth(q);
	float rule = mix(0.62 + 0.75 * smoothstep(0.5 - w, 0.5 + w, abs(fract(q) - 0.5) * 2.0), 1.0, clamp(w * 1.6 - 0.3, 0.0, 1.0));
	ALBEDO = ink.rgb;
	ALPHA = ink.a * rule;
}
