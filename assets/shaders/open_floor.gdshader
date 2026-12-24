// Boden für offene Biome (Wald, Wizardry-7-Stil): eine Basistextur, darüber bis zu drei
// Varianten in großen, unregelmäßigen Flecken (Rauschmaske in Weltkoordinaten), damit kein
// Zellraster sichtbar wird. Die Fleckränder sind auf 1/16 Zelle gerastert (Pixel-Look).
// Licht/Nebel wie dungeon_surface.gdshader.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled;

uniform sampler2D base_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D var1_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D var2_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D var3_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D var4_tex : source_color, filter_nearest, repeat_enable;
// Untergrund je Feld (Karten-Meta `ground`): 0 = Basis mit Flecken, 1..4 = diese Variante
uniform sampler2D zones : filter_nearest, repeat_disable;
uniform vec2 zones_size = vec2(0.0);
// Große dunkle Flecken gegen das Kachelraster (0 = aus)
uniform float stain = 0.0;
// Zwei gegeneinander versetzte Lagen je Textur, nur für Böden ohne Fugen
uniform bool shuffle = false;
// Anteil der Fläche je Variante (0 = aus); var1..var3
uniform vec3 coverage = vec3(0.0);
// Fleckgröße: Rausch-Perioden pro Zelle (klein = große Flecken)
uniform float blend_scale = 0.35;
uniform float pixel_steps = 16.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 fog_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float light_radius = 5.0;
uniform float light_full = 0.8;
uniform float ambient = 0.0;
uniform float light_steps = 5.0;
uniform float light_curve = 1.6;
uniform float flicker = 0.0;
// Wetter (#77): nasser Boden (dunkler), Pfützen-Flecken, Schnee-Flecken
uniform float wet = 0.0;
uniform sampler2D puddle_tex : source_color, filter_nearest, repeat_enable;
uniform float puddle_amount = 0.0;
uniform sampler2D snow_tex : source_color, filter_nearest, repeat_enable;
uniform float snow_amount = 0.0;

varying float view_depth;
varying vec2 world_xz;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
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

// Untergrund am Punkt: Grenzen zwischen Zonen verlaufen unregelmäßig statt am Feldrand
int zone_at(vec2 q) {
	if (zones_size.x < 1.0) {
		return 0;
	}
	vec2 off = vec2(vnoise(q * 2.3 + vec2(1.7, 9.2)), vnoise(q * 2.3 + vec2(8.3, 2.8))) - 0.5;
	vec2 fine = vec2(hash(q + 0.5), hash(q + 7.5)) - 0.5;
	vec2 at = clamp(q + off * 0.9 + fine * 0.12, vec2(0.0), zones_size - 0.01);
	return int(texelFetch(zones, ivec2(at), 0).r * 255.0 + 0.5);
}

void fragment() {
	vec2 uv = world_xz;
	vec2 q = floor(world_xz * pixel_steps) / pixel_steps;
	if (shuffle && vnoise(q * 0.8 + vec2(31.0, 17.0)) > 0.5) {
		uv = vec2(1.0 - uv.y, uv.x) + vec2(0.37, 0.61);
	}
	vec4 c = texture(base_tex, uv);
	// Je Variante eigenes Rauschfeld (versetzt); spätere Varianten liegen oben
	if (coverage.x > 0.0 && vnoise(q * blend_scale + vec2(3.1, 7.7)) > 1.0 - coverage.x) {
		c = texture(var1_tex, uv);
	}
	if (coverage.y > 0.0 && vnoise(q * blend_scale + vec2(11.3, 2.9)) > 1.0 - coverage.y) {
		c = texture(var2_tex, uv);
	}
	if (coverage.z > 0.0 && vnoise(q * blend_scale * 1.7 + vec2(5.5, 13.1)) > 1.0 - coverage.z) {
		c = texture(var3_tex, uv);
	}
	int zone = zone_at(q);
	// In Zonen scheint die Basis nur noch in kleinen Flecken durch
	if (zone > 0 && vnoise(q * 1.3 + vec2(4.4, 27.1)) < 0.88) {
		if (zone == 1) {
			c = texture(var1_tex, uv);
		} else if (zone == 2) {
			c = texture(var2_tex, uv);
		} else if (zone == 3) {
			c = texture(var3_tex, uv);
		} else {
			c = texture(var4_tex, uv);
		}
	}
	if (stain > 0.0) {
		float s = vnoise(q * 0.7 + vec2(13.0, 3.0)) * 0.65 + vnoise(q * 1.9 + vec2(2.0, 19.0)) * 0.35;
		c.rgb *= 1.0 - stain * floor(s * 5.0 + 0.5) / 5.0;
	}
	c.rgb *= 1.0 - wet * 0.45;
	if (puddle_amount > 0.0 && vnoise(q * 0.6 + vec2(21.7, 4.3)) > 1.0 - puddle_amount) {
		vec4 p = texture(puddle_tex, uv);
		if (p.a >= 0.5) {
			c.rgb = mix(c.rgb, p.rgb, 0.85);
		}
	}
	if (snow_amount > 0.0 && vnoise(q * 0.45 + vec2(8.9, 17.3)) > 1.0 - snow_amount) {
		c = texture(snow_tex, uv);
	}
	c *= tint;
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
	ALBEDO = mix(ALBEDO, mist.rgb, mist_at(view_depth, FRAGCOORD.xy));
}
