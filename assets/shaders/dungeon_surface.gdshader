// Fläche im Ego-Dungeon: Nearest-Textur, Abdunkelung nach Tiefe (in Stufen),
// harte Sichtgrenze. Unbeleuchtet (unshaded) -> deterministisch & schnell (Web).
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled;

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 fog_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float light_radius = 5.0;
uniform float light_full = 0.8;
uniform float ambient = 0.0;
uniform float light_steps = 5.0;
// >1 = schneller dunkel werdend (Fackel-Look), 1 = linear.
uniform float light_curve = 1.6;
uniform float flicker = 0.0;
uniform float alpha_cut = 0.5;

varying float view_depth;

// Bodennebel in der Ferne (Wetter, FarView): 0 = aus
uniform float mist_far = 0.0;
uniform vec4 mist : source_color = vec4(0.4, 0.45, 0.45, 1.0);

float mist_at(float depth, vec2 frag) {
	int i = (int(frag.y) % 4) * 4 + int(frag.x) % 4;
	const float B[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};
	float m = smoothstep(2.6, 5.4, depth) * mist_far * 0.7;
	return clamp(floor(m * 6.0 + (B[i] + 0.5) / 16.0) / 6.0, 0.0, 1.0);
}

void vertex() {
	view_depth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV) * tint;
	if (c.a < alpha_cut) {
		discard;
	}
	float t = clamp((view_depth - light_full) / max(light_radius - light_full, 0.001), 0.0, 1.0);
	float light = pow(1.0 - t, light_curve);
	if (light_steps > 0.0) {
		light = ceil(light * light_steps) / light_steps;
	}
	if (view_depth > light_radius) {
		light = 0.0;
	}
	light = clamp(max(light, ambient) * (1.0 + flicker), 0.0, 1.0);
	ALBEDO = mix(fog_color.rgb, c.rgb, light);
	ALBEDO = mix(ALBEDO, mist.rgb, mist_at(view_depth, FRAGCOORD.xy) * 0.4);
}
