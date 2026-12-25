shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A drawn figure that always faces the camera.
// INSTANCE_CUSTOM: x facing in radians, y frame, z brightness, w horse color (see coats.gd)
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D coat_mask : filter_linear_mipmap, repeat_disable;
uniform bool has_coat = false;             // horses: the mask says which parts take the coat color
uniform vec3 coat[8] : source_color;
uniform vec3 mane[8] : source_color;
uniform vec3 shank[8] : source_color;
uniform float mud = 0.0;                  // how high the mud reaches, in metres
uniform float lift = 1.0;                 // brightness 
uniform float rich = 1.0;                 // color strength 
uniform float pull = 3.0;                 // metres of depth given to the figure over the ground
uniform vec2 cell = vec2(80.0, 80.0);
uniform vec2 grid = vec2(16.0, 8.0);
uniform vec2 foot = vec2(40.0, 14.0);     // pixels from the left and bottom edges to the ground point
uniform float texel = 0.125;              // metres per pixel
uniform bool broad = false;                // a building: its near side lies on the ground in front of the ground point
uniform float fixed_row = -1.0;           // 0 or more: ignore the facing
uniform float view_yaw = 0.0;

varying flat float v_tint;
varying flat float v_coat;
varying float v_up;                        // metres above the ground

void vertex() {
	float turn = round((INSTANCE_CUSTOM.x - view_yaw + 1.5707963) / 0.78539816);
	float row = fixed_row >= 0.0 ? fixed_row : mod(turn, 8.0);
	v_tint = INSTANCE_CUSTOM.z;
	v_coat = INSTANCE_CUSTOM.w;
	vec2 p = VERTEX.xy + 0.5;
	UV = (vec2(INSTANCE_CUSTOM.y + p.x, row + 1.0 - p.y)) / grid;
	vec2 off = (p * cell - foot) * texel;
	v_up = off.y;
	vec3 at = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz * off.x + INV_VIEW_MATRIX[1].xyz * off.y;
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	// Pull the depth toward the camera, so the ground does not cut off boots and hooves.
	float toward = pull + (broad ? max(0.0, -off.y) * INV_VIEW_MATRIX[1].y / max(0.2, INV_VIEW_MATRIX[2].y) * 1.1 : 0.0);
	vec4 near = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at + INV_VIEW_MATRIX[2].xyz * toward, 1.0);
	POSITION = vec4(clip.xy, near.z / near.w * clip.w, clip.w);
}

void fragment() {
	vec4 c = texture(sheet, UV, -0.6);
	if (c.a < 0.42) { discard; }
	float hide = 0.0;
	if (has_coat && v_coat >= 1.0) {
		vec3 part = texture(coat_mask, UV, -0.6).rgb;
		int i = int(v_coat);
		float shade = 0.86 + 0.30 * fract(v_coat);
		vec3 dye = (coat[i] * part.r + mane[i] * part.g + shank[i] * part.b) * shade;
		float all = min(part.r + part.g + part.b, 1.0);
		hide = all;
		c.rgb = c.rgb * (1.0 - all) + c.rgb * 1.36 * dye;                // 1.36 undoes the grey the horse is drawn in
	}
	// Ink fills the picture when figures are small. Give light and color back.
	float small = clamp(log2(max(length(dFdx(UV * vec2(textureSize(sheet, 0)))), 1.0)), 0.0, 2.0);
	vec3 a = c.rgb * v_tint * mix(lift, 1.0, hide) * (1.0 + 0.22 * small);
	float hue = max(a.r, max(a.g, a.b)) - min(a.r, min(a.g, a.b));
	float deepen = 1.0 + (rich - 1.0 + 0.20 * small) * smoothstep(0.10, 0.30, hue) * (1.0 - hide);    // whites stay white
	a = max(mix(vec3(dot(a, vec3(0.3, 0.59, 0.11))), a, deepen), 0.0);
	// Mud and road dust, thickest at the feet.
	float dirt = mud > 0.0 ? smoothstep(mud, 0.0, v_up) * 0.62 : 0.0;
	ALBEDO = mix(a, vec3(0.36, 0.28, 0.20) * (0.5 + 0.8 * dot(a, vec3(0.33))), dirt);
}
