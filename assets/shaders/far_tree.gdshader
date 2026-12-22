// Ferne Bäume jenseits der Sichtweite (FarView): nur Umriss in einer Farbe, mit der Ferne
// etwas heller; bei Nebel (mist_amount 0..1) versinkt der Fuß.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform vec4 silhouette : source_color = vec4(0.1, 0.14, 0.16, 1.0);
uniform vec4 mist : source_color = vec4(0.4, 0.45, 0.45, 1.0);
// 0 = gerade außer Sicht, 1 = am fernsten
uniform float mist_amount = 0.0;
instance uniform float far = 0.0;

const float BAYER[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};

void fragment() {
	if (texture(albedo_tex, UV).a < 0.5) {
		discard;
	}
	ivec2 p = ivec2(FRAGCOORD.xy) % 4;
	float d = (BAYER[p.y * 4 + p.x] + 0.5) / 16.0 - 0.5;
	float up = 1.0 - UV.y;  // 0 = Boden
	float m = clamp(1.0 - up / 0.38, 0.0, 1.0) * 0.9 * mist_amount;
	m = max(m, mix(0.04 + 0.14 * far, 0.2 + 0.25 * far, mist_amount));
	m = floor(m * 6.0 + d + 0.5) / 6.0;
	ALBEDO = mix(silhouette.rgb, mist.rgb, clamp(m, 0.0, 1.0));
}
