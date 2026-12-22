// Wasserfläche (#81): kachelnde Wassertextur, langsam in zwei Richtungen verschoben (auf
// 1/16 Zelle gerastert, Pixel-Look), Himmelsspiegelung in Blickrichtung, Ufersaum über
// eine Wassermaske der Karte (1 Texel je Zelle, r = 1 bei Wasser), Regentropfen bei Wetter. Flachwasser mischt den
// Waldboden durch. Licht/Nebel wie dungeon_surface.gdshader.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled;

uniform sampler2D water_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D water_tex_2 : source_color, filter_nearest, repeat_enable;
uniform sampler2D ground_tex : source_color, filter_nearest, repeat_enable;
// 0 = tief (nur Wasser), > 0 = Anteil Boden (Flachwasser)
uniform float ground_mix = 0.0;
uniform vec2 flow = vec2(0.05, 0.02);
uniform float pixel_steps = 16.0;
uniform vec4 sky_color : source_color = vec4(0.5, 0.6, 0.7, 1.0);
uniform float sky_reflect = 0.3;
uniform vec4 foam_color : source_color = vec4(0.56, 0.83, 1.0, 1.0);
uniform float rain = 0.0;
uniform sampler2D water_mask : filter_nearest;
uniform vec2 map_size = vec2(1.0);
uniform float foam_width = 0.09;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 fog_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float light_radius = 5.0;
uniform float light_full = 0.8;
uniform float ambient = 0.0;
uniform float light_steps = 5.0;
uniform float light_curve = 1.6;
uniform float flicker = 0.0;

// Unregelmäßiges Ufer: so weit greift das Land höchstens ins Wasserfeld
uniform float wobble = 0.0;
uniform sampler2D bank_tex : source_color, filter_nearest, repeat_enable;
// Flecken und Schnee wie in open_floor.gdshader, damit die Böschung nahtlos anschließt
uniform sampler2D bank_tex_1 : source_color, filter_nearest, repeat_enable;
uniform sampler2D bank_tex_2 : source_color, filter_nearest, repeat_enable;
uniform sampler2D bank_tex_3 : source_color, filter_nearest, repeat_enable;
uniform vec3 bank_coverage = vec3(0.0);
uniform float bank_blend_scale = 0.35;
uniform sampler2D snow_tex : source_color, filter_nearest, repeat_enable;
uniform float snow_amount = 0.0;

varying float view_depth;
varying vec2 world_xz;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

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
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

// Wasser in Zelle c? Außerhalb der Karte zählt als Land.
float is_water(vec2 c) {
	if (c.x < 0.0 || c.y < 0.0 || c.x >= map_size.x || c.y >= map_size.y) {
		return 0.0;
	}
	return texture(water_mask, (c + 0.5) / map_size).r;
}

// Abstand (in Zellen) zum nächsten Ufer: Kanten zu Land-Nachbarn und Land-Ecken.
float shore_dist(vec2 p) {
	vec2 c = floor(p);
	vec2 f = p - c;
	float d = 1.0;
	if (is_water(c + vec2(-1.0, 0.0)) < 0.5) d = min(d, f.x);
	if (is_water(c + vec2(1.0, 0.0)) < 0.5) d = min(d, 1.0 - f.x);
	if (is_water(c + vec2(0.0, -1.0)) < 0.5) d = min(d, f.y);
	if (is_water(c + vec2(0.0, 1.0)) < 0.5) d = min(d, 1.0 - f.y);
	if (is_water(c + vec2(-1.0, -1.0)) < 0.5) d = min(d, length(f));
	if (is_water(c + vec2(1.0, -1.0)) < 0.5) d = min(d, length(f - vec2(1.0, 0.0)));
	if (is_water(c + vec2(-1.0, 1.0)) < 0.5) d = min(d, length(f - vec2(0.0, 1.0)));
	if (is_water(c + vec2(1.0, 1.0)) < 0.5) d = min(d, length(f - vec2(1.0, 1.0)));
	return d;
}

// weiches Rauschen 0..1 im Kartenraum
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 bank_color(vec2 uv, vec2 q) {
	vec3 c = texture(bank_tex, uv).rgb;
	if (vnoise(q * bank_blend_scale + vec2(3.1, 7.7)) > 1.0 - bank_coverage.x) {
		c = texture(bank_tex_1, uv).rgb;
	}
	if (vnoise(q * bank_blend_scale + vec2(11.3, 2.9)) > 1.0 - bank_coverage.y) {
		c = texture(bank_tex_2, uv).rgb;
	}
	if (vnoise(q * bank_blend_scale * 1.7 + vec2(5.5, 13.1)) > 1.0 - bank_coverage.z) {
		c = texture(bank_tex_3, uv).rgb;
	}
	if (snow_amount > 0.0 && vnoise(q * 0.45 + vec2(8.9, 17.3)) > 1.0 - snow_amount) {
		c = texture(snow_tex, uv).rgb;
	}
	return c;
}

void fragment() {
	vec2 q = floor(world_xz * pixel_steps) / pixel_steps;
	// Zeit in groben Schritten (ruhiges Pixel-Wasser statt Schlieren)
	float t = floor(TIME * 6.0) / 6.0;
	vec4 a = texture(water_tex, q + flow * t);
	vec4 b = texture(water_tex_2, q.yx * vec2(1.0, -1.0) * 0.8 - flow.yx * t * 0.7);
	vec3 c = mix(a.rgb, b.rgb, 0.4);
	// Spiegelung: flacher Blick (fern) zeigt mehr Himmel
	float fres = clamp(view_depth / max(light_radius, 0.001), 0.0, 1.0);
	c = mix(c, sky_color.rgb, sky_reflect * (0.4 + 0.6 * fres));
	if (ground_mix > 0.0) {
		vec3 g = texture(ground_tex, world_xz).rgb;
		c = mix(c, g, ground_mix);
	}
	// Ufersaum: gerastert (1/16 Zelle), leicht unruhig; innen etwas dunkler (Tiefe)
	float sd = shore_dist(q + 0.5 / pixel_steps) + (hash(q + floor(t)) - 0.5) * 0.04;
	if (wobble > 0.0) {
		float edge = wobble * (0.1 + 0.9 * smoothstep(0.2, 0.8, 0.7 * vnoise(q * 1.6 + 3.0) + 0.3 * vnoise(q * 4.7 + 7.0)));
		sd -= edge;
	}
	if (wobble > 0.0 && sd < 0.0) {
		// Böschung: Waldboden, zum Wasser hin nass und schlammig
		vec3 bank = bank_color(world_xz, q);
		float wet = smoothstep(-0.13, -0.01, sd + (hash(q) - 0.5) * 0.05);
		c = mix(bank, bank * vec3(0.50, 0.44, 0.36), wet);
	} else if (wobble > 0.0 && sd < 0.025) {
		c = mix(c, foam_color.rgb, 0.45);
	} else if (wobble > 0.0 && sd < 0.16) {
		c = mix(c, texture(bank_tex, world_xz).rgb * vec3(0.45, 0.6, 0.55), 0.45);
	} else if (sd < foam_width) {
		c = mix(c, foam_color.rgb, 0.6);
	} else if (sd < foam_width * 2.0) {
		c = mix(c, foam_color.rgb, 0.2);
	} else if (ground_mix <= 0.0) {
		c *= 1.0 - 0.18 * clamp((sd - foam_width * 2.0) * 3.0, 0.0, 1.0);
	}
	// Regen: kurze helle Tropfenpunkte je Zelle-1/16
	if (rain > 0.0) {
		float r = hash(q * 1.37 + floor(TIME * 4.0));
		if (r > 1.0 - rain * 0.04) {
			c = mix(c, foam_color.rgb, 0.7);
		}
	}
	vec3 col = c * tint.rgb;
	float lt = clamp((view_depth - light_full) / max(light_radius - light_full, 0.001), 0.0, 1.0);
	float light = pow(1.0 - lt, light_curve);
	if (light_steps > 0.0) {
		light = ceil(light * light_steps) / light_steps;
	}
	if (view_depth > light_radius) {
		light = 0.0;
	}
	light = clamp(max(light, ambient) * (1.0 + flicker), 0.0, 1.0);
	ALBEDO = mix(fog_color.rgb, col, light);
	ALBEDO = mix(ALBEDO, mist.rgb, mist_at(view_depth, FRAGCOORD.xy));
}
