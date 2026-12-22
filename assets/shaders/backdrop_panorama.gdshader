// Panorama-Hintergrund für offene Biome (Wald, Wizardry-7-Stil): ein Quad direkt vor der
// fernen Clip-Ebene der Kamera. Das Panorama ist horizontal nahtlos und springt pro
// 90°-Drehung um ein Viertel (offset), ohne Überblendung. Transparente Pixel und alles
// über dem Bild zeigen den Himmel: Verlauf sky_top -> sky_bottom (Horizont), prozedurale
// Sterne (stars 0..1) und Mond, alles im Panorama-Raum (dreht mit der Blickrichtung).
// Unter dem Bild Bodenfarbe. Tageszeit kommt aus World.atmosphere() (#76).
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
uniform vec4 sky_top : source_color = vec4(0.1, 0.17, 0.15, 1.0);
uniform vec4 ground_color : source_color = vec4(0.1, 0.17, 0.15, 1.0);
uniform vec4 tint : source_color = vec4(1.0);
// Anteil Bodenfarbe (Dunst) über dem Panorama
uniform float haze = 0.0;
uniform float stars = 0.0;
// Mond: Position im Panorama (0..1 horizontal) und Höhe über dem Horizont in Pixeln
uniform float moon_u = 0.3;
uniform float moon_height = 80.0;
uniform float moon_alpha = 0.0;
// Wolken (optional): nahtloses Band oben im Himmel, im Panorama-Raum, getönt
uniform sampler2D clouds_tex : source_color, filter_nearest, repeat_enable;
uniform bool has_clouds = false;
uniform vec2 clouds_size = vec2(800.0, 60.0);
uniform vec4 clouds_tint : source_color = vec4(1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 sky(vec2 pan_px, float y, float horizon) {
	float t = clamp(y / max(horizon, 1.0), 0.0, 1.0);
	vec3 col = mix(sky_top.rgb, sky_color.rgb, t);
	if (stars > 0.0) {
		float h = hash(floor(pan_px));
		// dichter oben, 1-px-Sterne, zwei Helligkeiten
		if (h > 1.0 - 0.004 * (1.2 - t) * stars) {
			col = mix(col, vec3(0.95, 0.95, 1.0), stars * (h > 0.9995 ? 1.0 : 0.6));
		}
	}
	if (moon_alpha > 0.0) {
		vec2 m = vec2(moon_u * tex_size.x * scale, horizon - moon_height);
		vec2 d = pan_px - m;
		d.x = d.x - round(d.x / (tex_size.x * scale)) * tex_size.x * scale;
		float r = length(d);
		if (r < 7.0) {
			// Sichel: zweite, versetzte Scheibe schneidet aus
			bool cut = length(d - vec2(3.0, -1.0)) < 6.0;
			if (!cut) {
				col = mix(col, vec3(0.93, 0.92, 0.82), moon_alpha);
			}
		}
	}
	return col;
}

void fragment() {
	vec2 px = floor(UV * view_px);
	float w = tex_size.x * scale;
	float h = tex_size.y * scale;
	float y_bottom = view_px.y * 0.5 + bottom_offset;
	float y_top = y_bottom - h;
	float horizon = view_px.y * 0.5;
	vec2 pan_px = vec2(mod(offset * w * 0.25 + px.x, w), px.y);
	vec3 col = sky(pan_px, px.y, horizon);
	if (has_clouds && px.y < clouds_size.y * scale) {
		vec2 cuv = vec2(pan_px.x / (clouds_size.x * scale), px.y / (clouds_size.y * scale));
		vec4 cc = texture(clouds_tex, cuv);
		if (cc.a >= 0.5) {
			col = cc.rgb * clouds_tint.rgb;
		}
	}
	if (px.y >= y_bottom) {
		col = ground_color.rgb;
	} else if (px.y >= y_top) {
		float u = pan_px.x / w;
		float v = (px.y - y_top) / h;
		vec4 c = texture(panorama, vec2(u, v));
		if (c.a >= 0.5) {
			col = mix(c.rgb * tint.rgb, ground_color.rgb, haze);
		}
	}
	ALBEDO = col;
}
