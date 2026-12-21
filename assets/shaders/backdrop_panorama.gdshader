// Panorama-Hintergrund für offene Biome (Wald, Wizardry-7-Stil): ein Quad direkt vor der
// fernen Clip-Ebene der Kamera. Das Panorama ist horizontal nahtlos und springt pro
// 90°-Drehung um ein Viertel (offset), ohne Überblendung. Über dem Bild Himmelsfarbe,
// darunter Bodenfarbe; transparente Pixel zeigen den Himmel.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D panorama : source_color, filter_nearest, repeat_enable;
uniform vec2 tex_size = vec2(800.0, 80.0);
uniform vec2 view_px = vec2(400.0, 250.0);
uniform float scale = 2.0;
// Viertel-Drehungen (0..3) -> horizontaler Versatz in Panorama-Breiten / 4
uniform float offset = 0.0;
// Unterkante des Panoramas relativ zur Bildmitte (Horizont), in Ansichts-Pixeln
uniform float bottom_offset = 10.0;
uniform vec4 sky_color : source_color = vec4(0.1, 0.17, 0.15, 1.0);
uniform vec4 ground_color : source_color = vec4(0.1, 0.17, 0.15, 1.0);
uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	vec2 px = floor(UV * view_px);
	float w = tex_size.x * scale;
	float h = tex_size.y * scale;
	float y_bottom = view_px.y * 0.5 + bottom_offset;
	float y_top = y_bottom - h;
	vec3 col = sky_color.rgb;
	if (px.y > y_bottom) {
		col = ground_color.rgb;
	} else if (px.y >= y_top) {
		float u = fract((offset * w * 0.25 + px.x) / w);
		float v = (px.y - y_top) / h;
		vec4 c = texture(panorama, vec2(u, v));
		if (c.a >= 0.5) {
			col = c.rgb * tint.rgb;
		}
	}
	ALBEDO = col;
}
