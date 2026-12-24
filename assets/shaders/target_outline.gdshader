shader_type canvas_item;
// Umriss um den sichtbaren Körper eines gewählten Gegners (Zielwahl im Kampf).
// `width` in Bildpixeln der Textur; am Bildrand liegt der Umriss innen.

uniform vec4 line : source_color = vec4(0.976, 0.761, 0.169, 1.0);
uniform float width = 2.0;

bool inside(vec2 uv) {
	return uv.x >= 0.0 && uv.y >= 0.0 && uv.x <= 1.0 && uv.y <= 1.0;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * width;
	bool here = textureLod(TEXTURE, UV, 0.0).a > 0.3;
	bool near = false;
	bool rim = false;
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 0.5235988;
		vec2 uv = UV + vec2(cos(a), sin(a)) * px;
		if (inside(uv)) {
			near = near || textureLod(TEXTURE, uv, 0.0).a > 0.3;
		} else {
			rim = true;
		}
	}
	if ((!here && near) || (here && rim)) {
		COLOR = line;
	}
}
