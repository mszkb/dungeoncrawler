shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_opaque, shadows_disabled;
// Lagerfeuer (Paket D): leuchtet selbst, auch im Dunkeln, aber nur bis zur harten
// Sichtgrenze von 5 Feldern. `halo` zeichnet statt des Bildes den Lichtschein.

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_disable;
uniform bool halo = false;
uniform vec4 glow : source_color = vec4(0.97, 0.59, 0.09, 1.0);
uniform float strength = 0.36;
uniform float falloff = 1.6;
uniform float max_depth = 5.0;
varying float view_depth;

void vertex() {
	view_depth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	if (view_depth > max_depth) {
		discard;
	}
	// Flackern in groben Schritten (8 Hz) wie die Fackeln
	float flick = fract(sin(floor(TIME * 8.0) * 12.9898) * 43758.5453);
	float fade = 1.0 - 0.55 * clamp(view_depth / max_depth, 0.0, 1.0);
	if (halo) {
		float d = length((UV - 0.5) * 2.0);
		float a = pow(clamp(1.0 - d, 0.0, 1.0), falloff) * strength * (1.0 + 0.2 * flick) * fade;
		ALBEDO = glow.rgb;
		ALPHA = a;
	} else {
		vec4 c = texture(albedo_tex, UV);
		if (c.a < 0.5) {
			discard;
		}
		ALBEDO = c.rgb * (0.9 + 0.15 * flick) * fade;
	}
}
