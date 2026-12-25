class_name CastleHuntAudio
extends Node

# Pure-GDScript synthesized micro-horror suspense audio for Crimson Manor:
# Dynamic heartbeat loop, shattered glass crunch, wardrobe creak, sarcophagus slab scrape,
# velvet curtain rustle, bronze belfry bell, decoy wine-glass clink, soft startled gasp,
# catch cello sting, dawn victory chime, warhammer windup/slam/hit, Blood Rush surge, ladder rung clang.

var _sfx_on := true
var _players: Array[AudioStreamPlayer] = []
var _heart_player: AudioStreamPlayer
var _heart_timer := 0.0
var _heart_intensity := 0.0
var _breath_held := false

var wav_heartbeat: AudioStreamWAV
var wav_glass: AudioStreamWAV
var wav_wardrobe: AudioStreamWAV
var wav_sarcophagus: AudioStreamWAV
var wav_curtain: AudioStreamWAV
var wav_bell: AudioStreamWAV
var wav_decoy: AudioStreamWAV
var wav_gasp: AudioStreamWAV
var wav_catch_sting: AudioStreamWAV
var wav_stone_grind: AudioStreamWAV
var wav_victory: AudioStreamWAV
var wav_defeat: AudioStreamWAV
var wav_hammer_windup: AudioStreamWAV
var wav_hammer_slam: AudioStreamWAV
var wav_hammer_hit: AudioStreamWAV
var wav_rush: AudioStreamWAV
var wav_ladder_rung: AudioStreamWAV
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_heart_player = AudioStreamPlayer.new()
	_heart_player.volume_db = -18.0
	add_child(_heart_player)

	wav_heartbeat = _bake_heartbeat_lub_dub()
	wav_glass = _bake_glass_shatter()
	wav_wardrobe = _bake_wardrobe_creak()
	wav_sarcophagus = _bake_sarcophagus_scrape()
	wav_curtain = _bake_curtain_swish()
	wav_bell = _bake_bronze_bell()
	wav_decoy = _bake_decoy_clink()
	wav_gasp = _bake_soft_gasp()
	wav_catch_sting = _bake_cello_sting()
	wav_stone_grind = _bake_stone_grind()
	wav_victory = _bake_dawn_chime(true)
	wav_defeat = _bake_dawn_chime(false)
	wav_hammer_windup = _bake_hammer_windup()
	wav_hammer_slam = _bake_hammer_slam()
	wav_hammer_hit = _bake_hammer_hit()
	wav_rush = _bake_blood_rush()
	wav_ladder_rung = _bake_ladder_rung()


func set_sfx_enabled(enabled: bool) -> void:
	_sfx_on = enabled
	if not _sfx_on:
		for p in _players:
			p.stop()
		if _heart_player != null:
			_heart_player.stop()


func set_heartbeat(intensity: float, breath_held: bool) -> void:
	_heart_intensity = clampf(intensity, 0.0, 1.0)
	_breath_held = breath_held


func _process(delta: float) -> void:
	if not _sfx_on or _heart_intensity < 0.08 or _heart_player == null:
		_heart_timer = 0.0
		return
	var bpm := lerpf(56.0, 138.0, _heart_intensity)
	var period := 60.0 / bpm
	_heart_timer -= delta
	if _heart_timer <= 0.0:
		_heart_timer = period
		var db := lerpf(-22.0, -3.5, _heart_intensity)
		if _breath_held:
			db -= 9.5
		_heart_player.stream = wav_heartbeat
		_heart_player.volume_db = db
		_heart_player.pitch_scale = lerpf(0.92, 1.24, _heart_intensity)
		_heart_player.play()


func play(wav: AudioStreamWAV, vol_db := -5.0, pitch := 1.0) -> void:
	if not _sfx_on or wav == null:
		return
	for p in _players:
		if not p.playing:
			p.stream = wav
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return
	_players[0].stream = wav
	_players[0].volume_db = vol_db
	_players[0].pitch_scale = pitch
	_players[0].play()


func _bake_wav(buf: PackedFloat32Array, sr := 22050) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in range(buf.size()):
		var iv := int(clampf(buf[i], -0.96, 0.96) * 32767.0)
		data[i * 2] = iv & 0xFF
		data[i * 2 + 1] = (iv >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	return wav


func _bake_heartbeat_lub_dub() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.42)
	var buf := PackedFloat32Array(); buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		var v := 0.0
		if t < 0.16:
			v += sin(t * TAU * lerpf(78.0, 38.0, t / 0.16)) * exp(-t * 22.0) * 0.92
		if t >= 0.17 and t < 0.34:
			var t2 := t - 0.17
			v += sin(t2 * TAU * lerpf(92.0, 44.0, t2 / 0.17)) * exp(-t2 * 26.0) * 0.72
		buf[i] = v
	return _bake_wav(buf, sr)


func _bake_glass_shatter() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.58)
	var buf := PackedFloat32Array(); buf.resize(n)
	var rng := RandomNumberGenerator.new(); rng.seed = 9001
	var prev := 0.0
	for i in range(n):
		var t := float(i) / float(sr)
		var wn := rng.randf_range(-1.0, 1.0)
		var hp := wn - prev
		prev = lerpf(prev, wn, 0.55)
		var burst := hp * exp(-t * 15.0) * 0.65
		var tinkle := 0.0
		if t < 0.48:
			var env2 := exp(-t * 9.0)
			tinkle = (sin(t * TAU * 3420.0) * 0.16 + sin(t * TAU * 4890.0) * 0.14 + sin(t * TAU * 6140.0) * 0.10) * env2
		if t > 0.08 and t < 0.18:
			tinkle += hp * exp(-(t - 0.08) * 35.0) * 0.42
		buf[i] = burst + tinkle
	return _bake_wav(buf, sr)


func _bake_wardrobe_creak() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.55)
	var buf := PackedFloat32Array(); buf.resize(n)
	var ph := 0.0
	for i in range(n):
		var t := float(i) / float(sr)
		var env := sin(minf(t / 0.08, 1.0) * PI * 0.5) * exp(-t * 3.8)
		var f := lerpf(185.0, 290.0, t / 0.55) + sin(t * 42.0) * 14.0
		ph += TAU * f / float(sr)
		var saw := fmod(ph / TAU, 1.0) * 2.0 - 1.0
		buf[i] = (saw * 0.25 + sin(ph * 1.5) * 0.20) * env
	return _bake_wav(buf, sr)


func _bake_sarcophagus_scrape() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 1.05)
	var buf := PackedFloat32Array(); buf.resize(n)
	var rng := RandomNumberGenerator.new(); rng.seed = 4044
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(sr)
		var env := smoothstep(0.0, 0.09, t) * smoothstep(1.05, 0.72, t)
		var wn := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, wn, 0.14)
		var grit := sin(t * TAU * (74.0 + 18.0 * sin(t * 11.0))) * 0.26
		buf[i] = (lp * 0.72 + grit) * env * 0.78
	return _bake_wav(buf, sr)


func _bake_stone_grind() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 1.25)
	var buf := PackedFloat32Array(); buf.resize(n)
	var rng := RandomNumberGenerator.new(); rng.seed = 5055
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(sr)
		var env := smoothstep(0.0, 0.12, t) * smoothstep(1.25, 0.85, t)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.10)
		buf[i] = (lp * 0.80 + sin(t * TAU * 56.0) * 0.28) * env * 0.82
	return _bake_wav(buf, sr)


func _bake_curtain_swish() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.36)
	var buf := PackedFloat32Array(); buf.resize(n)
	var rng := RandomNumberGenerator.new(); rng.seed = 6066
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(sr)
		var env := sin((t / 0.36) * PI)
		var wn := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, wn, 0.22)
		buf[i] = lp * env * 0.56
	return _bake_wav(buf, sr)


func _bake_bronze_bell() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 3.8)
	var buf := PackedFloat32Array(); buf.resize(n)
	var freqs := [130.81, 261.63, 311.13, 392.00, 523.25, 659.25]
	var amps := [0.44, 0.26, 0.22, 0.16, 0.12, 0.08]
	var decs := [0.82, 1.10, 1.45, 1.9, 2.5, 3.2]
	for i in range(n):
		var t := float(i) / float(sr)
		var atk := minf(t / 0.015, 1.0)
		var s := 0.0
		for k in range(freqs.size()):
			var det := 1.0 + 0.004 * sin(t * (2.5 + float(k)))
			s += sin(t * TAU * float(freqs[k]) * det) * float(amps[k]) * exp(-t * float(decs[k]))
		buf[i] = s * atk * 0.88
	return _bake_wav(buf, sr)


func _bake_decoy_clink() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.50)
	var buf := PackedFloat32Array(); buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		var s := (sin(t * TAU * 2460.0) * 0.34 + sin(t * TAU * 3720.0) * 0.22) * exp(-t * 10.0)
		if t > 0.13:
			var t2 := t - 0.13
			s += (sin(t2 * TAU * 2780.0) * 0.22 + sin(t2 * TAU * 4120.0) * 0.14) * exp(-t2 * 14.0)
		buf[i] = s
	return _bake_wav(buf, sr)


func _bake_soft_gasp() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.38)
	var buf := PackedFloat32Array(); buf.resize(n)
	var rng := RandomNumberGenerator.new(); rng.seed = 7077
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(sr)
		var env := sin((t / 0.38) * PI)
		var wn := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, wn, 0.28)
		buf[i] = (lp * 0.42 + sin(t * TAU * lerpf(540.0, 390.0, t / 0.38)) * 0.14) * env * 0.65
	return _bake_wav(buf, sr)


func _bake_cello_sting() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.92)
	var buf := PackedFloat32Array(); buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		var atk := minf(t / 0.04, 1.0)
		var env := atk * exp(-t * 2.5)
		var s := sin(t * TAU * 110.0) * 0.34 + sin(t * TAU * 155.56) * 0.28 + sin(t * TAU * 220.0) * 0.18 + sin(t * TAU * 233.08) * 0.14
		buf[i] = s * env * 0.78
	return _bake_wav(buf, sr)


func _bake_dawn_chime(win: bool) -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 1.65)
	var buf := PackedFloat32Array(); buf.resize(n)
	var notes := [293.66, 369.99, 440.00, 587.33] if win else [293.66, 261.63, 220.00, 146.83]
	for i in range(n):
		var t := float(i) / float(sr)
		var s := 0.0
		for ni in range(notes.size()):
			var t0 := float(ni) * 0.16
			if t >= t0:
				var dt := t - t0
				s += (sin(dt * TAU * float(notes[ni])) * 0.24 + sin(dt * TAU * float(notes[ni]) * 2.0) * 0.08) * exp(-dt * 2.2)
		buf[i] = s
	return _bake_wav(buf, sr)


func _bake_hammer_windup() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.36)
	var buf := PackedFloat32Array(); buf.resize(n)
	var rng := RandomNumberGenerator.new(); rng.seed = 8101
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(sr)
		var u := t / 0.36
		var env := pow(u, 1.35) * smoothstep(0.36, 0.30, t)
		var wn := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, wn, lerpf(0.08, 0.42, u))
		var hum := sin(t * TAU * lerpf(92.0, 210.0, u)) * 0.24
		buf[i] = (lp * 0.52 + hum) * env * 0.85
	return _bake_wav(buf, sr)


func _bake_hammer_slam() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.52)
	var buf := PackedFloat32Array(); buf.resize(n)
	var rng := RandomNumberGenerator.new(); rng.seed = 8202
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(sr)
		var wn := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, wn, 0.16)
		var thud := sin(t * TAU * lerpf(135.0, 36.0, minf(t / 0.22, 1.0))) * exp(-t * 9.5) * 0.88
		var crunch := lp * exp(-t * 14.0) * 0.62
		var iron := sin(t * TAU * 412.0) * exp(-t * 18.0) * 0.18 + sin(t * TAU * 628.0) * exp(-t * 22.0) * 0.10
		buf[i] = (thud + crunch + iron) * 0.88
	return _bake_wav(buf, sr)


func _bake_hammer_hit() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.58)
	var buf := PackedFloat32Array(); buf.resize(n)
	var rng := RandomNumberGenerator.new(); rng.seed = 8303
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(sr)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.22)
		var punch := sin(t * TAU * lerpf(185.0, 42.0, minf(t / 0.18, 1.0))) * exp(-t * 11.0) * 0.92
		var ring := (sin(t * TAU * 330.0) * 0.22 + sin(t * TAU * 493.88) * 0.18) * exp(-t * 8.5)
		var noise := lp * exp(-t * 16.0) * 0.55
		buf[i] = (punch + ring + noise) * 0.92
	return _bake_wav(buf, sr)


func _bake_blood_rush() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.72)
	var buf := PackedFloat32Array(); buf.resize(n)
	var rng := RandomNumberGenerator.new(); rng.seed = 8404
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(sr)
		var env := smoothstep(0.0, 0.07, t) * exp(-t * 3.1)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), lerpf(0.14, 0.52, minf(t / 0.28, 1.0)))
		var brass := sin(t * TAU * lerpf(82.41, 146.83, minf(t / 0.25, 1.0))) * 0.36
		var sub := sin(t * TAU * 55.0) * 0.28
		buf[i] = (lp * 0.58 + brass + sub) * env * 0.92
	return _bake_wav(buf, sr)


func _bake_ladder_rung() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.16)
	var buf := PackedFloat32Array(); buf.resize(n)
	var rng := RandomNumberGenerator.new(); rng.seed = 8505
	for i in range(n):
		var t := float(i) / float(sr)
		var clank := sin(t * TAU * 540.0) * 0.32 * exp(-t * 28.0) + sin(t * TAU * 860.0) * 0.18 * exp(-t * 36.0)
		var scrape := rng.randf_range(-1.0, 1.0) * exp(-t * 40.0) * 0.24
		buf[i] = (clank + scrape) * 0.78
	return _bake_wav(buf, sr)
