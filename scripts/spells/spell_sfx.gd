class_name SpellSfx
extends RefCounted
## Zauber-Sounds (Issue #44): Asset-Pfad aus docs/assets.md, sonst prozeduraler
## Platzhalter (AudioStreamWAV, 16 bit mono), damit jede Schule hörbar ist.
##
## Schlüssel: spell_fire, spell_ice, spell_lightning, spell_arcane, spell_holy,
## spell_nature, spell_heal, spell_buff, spell_fail, spell_poison (Zauber, die Gift
## verursachen), spell_resurrection (Wiederbeleben).

const SFX_DIR := "res://assets/sfx"
const MIX_RATE := 22050
const KEYS := [
	"spell_fire",
	"spell_ice",
	"spell_lightning",
	"spell_arcane",
	"spell_holy",
	"spell_nature",
	"spell_heal",
	"spell_buff",
	"spell_fail",
	"spell_poison",
	"spell_resurrection",
]

static var _cache: Dictionary = {}


## Sound-Schlüssel eines Zaubers (Kategorie Heilung/Unterstützung vor Schule).
static func key_for(spell: Dictionary) -> String:
	for effect: Variant in SpellData.effects_of(spell):
		if not effect is Dictionary:
			continue
		if str(effect.get("type", "")) == "revive":
			return "spell_resurrection"
		if _status_id(effect.get("status", "")) == "poison":
			return "spell_poison"
	if str(spell.get("school", "")) == "poison":
		return "spell_poison"
	match str(spell.get("category", "")):
		"healing":
			return "spell_heal"
		"support", "protection":
			return "spell_buff"
	return "spell_" + str(spell.get("school", "arcane"))


static func _status_id(status: Variant) -> String:
	if status is Dictionary:
		return str(status.get("id", ""))
	return str(status)


## Stream für einen Zauber: `sfx`-Pfad, Asset nach Schlüssel oder Platzhalter.
static func stream_for(spell: Dictionary) -> AudioStream:
	var explicit := str(spell.get("sfx", ""))
	if not explicit.is_empty() and ResourceLoader.exists(explicit):
		return load(explicit) as AudioStream
	return stream_for_key(key_for(spell))


static func stream_for_key(key: String) -> AudioStream:
	var path := SFX_DIR.path_join(key + ".ogg")
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	if not _cache.has(key):
		_cache[key] = generate(key)
	return _cache[key]


## Erzeugt einen kurzen Platzhalter-Sound (deterministisch).
static func generate(key: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var dur := 0.4
	match key:
		"spell_fail":
			dur = 0.3
		"spell_heal", "spell_holy", "spell_buff":
			dur = 0.6
	var n := int(MIX_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / MIX_RATE
		var k := float(i) / n
		var v := 0.0
		match key:
			"spell_fire":  # gefiltertes Rauschen, Fauchen
				lp = lerpf(lp, rng.randf_range(-1, 1), 0.15)
				v = lp * 2.0 * _env(k, 0.05)
			"spell_ice":  # hoher, fallender Ton mit Klirren
				v = sin(TAU * t * lerpf(2400, 900, k)) * 0.5 * _env(k, 0.01)
				v += rng.randf_range(-1, 1) * 0.15 * (1.0 - k) * float(i % 900 < 120)
			"spell_lightning":  # Knistern in Stößen
				var on := float(rng.randf() < 0.6 * (1.0 - k) + 0.1)
				v = rng.randf_range(-1, 1) * on * _env(k, 0.0)
			"spell_arcane":  # steigender Doppelton mit Vibrato
				var f := lerpf(300, 900, k) * (1.0 + 0.03 * sin(TAU * t * 12))
				v = (sin(TAU * t * f) + 0.5 * sin(TAU * t * f * 1.5)) * 0.4 * _env(k, 0.05)
			"spell_holy", "spell_heal", "spell_resurrection":  # Glocke, Dur-Arpeggio
				var notes := [523.25, 659.25, 783.99, 1046.5]
				var idx := mini(int(k * 4), 3)
				v = sin(TAU * t * notes[idx]) * 0.45 * _env(fmod(k * 4, 1.0), 0.02)
			"spell_buff":  # schneller Aufwärtslauf
				v = _square(t * lerpf(400, 1200, k)) * 0.25 * _env(k, 0.02)
			"spell_nature", "spell_poison":  # weiches Rauschen + tiefer Ton
				lp = lerpf(lp, rng.randf_range(-1, 1), 0.05)
				v = (lp * 1.5 + sin(TAU * t * 180) * 0.3) * _env(k, 0.1)
			_:  # spell_fail: fallender Rechteckton, "Verpuffen"
				v = _square(t * lerpf(300, 80, k)) * 0.3 * _env(k, 0.01)
		samples[i] = clampf(v, -1.0, 1.0)
	return _to_wav(samples)


## Hüllkurve: kurzer Anstieg, linearer Abfall.
static func _env(k: float, attack: float) -> float:
	if k < attack:
		return k / attack
	return clampf(1.0 - (k - attack) / maxf(0.001, 1.0 - attack), 0.0, 1.0)


static func _square(phase: float) -> float:
	return 1.0 if fmod(phase, 1.0) < 0.5 else -1.0


static func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(samples[i] * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav
