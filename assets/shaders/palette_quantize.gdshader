// Optionaler Post-Effekt für SubViewportContainer: bildet jede Farbe auf die
// nächste Palettenfarbe ab (gleicht Fremd-Assets an die Projektpalette an).
shader_type canvas_item;

uniform sampler2D palette : filter_nearest;
uniform int palette_size = 64;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
// Leichtes geordnetes Dithering vor der Quantisierung (0 = aus).
uniform float dither : hint_range(0.0, 0.2) = 0.0;

const mat4 BAYER = mat4(
	vec4(0.0, 8.0, 2.0, 10.0),
	vec4(12.0, 4.0, 14.0, 6.0),
	vec4(3.0, 11.0, 1.0, 9.0),
	vec4(15.0, 7.0, 13.0, 5.0));

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	ivec2 p = ivec2(FRAGCOORD.xy) % 4;
	float b = BAYER[p.x][p.y] / 16.0 - 0.5;
	vec3 col = src.rgb + vec3(b * dither);
	float best = 1e9;
	vec3 best_col = col;
	for (int i = 0; i < palette_size; i++) {
		vec3 pc = texelFetch(palette, ivec2(i, 0), 0).rgb;
		vec3 d = (col - pc) * vec3(0.30, 0.59, 0.11);
		float dist = dot(d, d);
		if (dist < best) {
			best = dist;
			best_col = pc;
		}
	}
	COLOR = vec4(mix(src.rgb, best_col, strength), src.a);
}
