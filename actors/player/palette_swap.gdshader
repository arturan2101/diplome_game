shader_type canvas_item;
// A skin's recolour (stage 56): every pixel whose colour is close to one of from[i]
// becomes to[i] (alpha kept). Up to 16 colours; count says how many are used.

const int MAX_COLORS = 16;
uniform vec4 from_colors[MAX_COLORS];
uniform vec4 to_colors[MAX_COLORS];
uniform int count = 0;
uniform float tolerance = 0.02;

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	for (int i = 0; i < MAX_COLORS; i++) {
		if (i >= count) {
			break;
		}
		if (distance(color.rgb, from_colors[i].rgb) <= tolerance) {
			color.rgb = to_colors[i].rgb;
			break;
		}
	}
	COLOR = color * COLOR;
}
