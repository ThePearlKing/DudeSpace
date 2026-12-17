class_name FacilityComms
extends Part
## The interuniverse radio and the announcements.

var site: MainframeComplex

var _radio_pwr_mat: Material = null
var _radio_idx := 0
var _radio_smat: ShaderMaterial = null
var _radio_streams: Array = []
const RADIO_NAMES := ["CHANNEL 1", "CHANNEL 2", "CHANNEL 3", "CHANNEL 4"]

const RADIO_HUES := [Color("#b388ff"), Color("#66ff99"),
	Color("#7df9ff"), Color("#ff6a6a")]

## a positional COMPUTER CHATTER emitter: baked PCM loop of hums,
## beeps and data ticks. The facility never shuts up.
static var _chatter_cache: Array = []

## ---- COMMUNICATIONS: the interuniverse radio. Physical buttons, a
## 3D signal screen, four stations from OUTSIDE the universe. ----
class RadioBtn extends StaticBody3D:
	var host = null
	var mode := 0   # 0 power, 1 tune left, 2 tune right
	func use() -> void:
		if host != null:
			host.comms._radio_btn(mode)

func _comms_room(cb: Basis, _ac: float) -> void:
	# the room hangs off the core's +X wall, on its own lateral arc
	# frame so the floor still agrees with gravity
	var gam := 22.05 / site._rF
	var cb2 := cb.rotated((cb * Vector3(0, 0, 1)).normalized(), -gam)
	var up2 := (cb2 * Vector3(0, 1, 0)).normalized()
	site.kit._plate(Vector3(12.6, 0.5, 12.6), Transform3D(cb2, site._C + up2 * (site._rF - 0.25)),
		Vector3.ZERO, MainframeComplex.DARK, 0.0)
	site.kit._plate(Vector3(12.6, 0.5, 12.6), Transform3D(cb2, site._C + up2 * (site._rF + 6.75)),
		Vector3.ZERO, MainframeComplex.DARK, 0.0)
	var cwx2 := Transform3D(cb2, site._C + up2 * (site._rF + 3.25))
	site.kit._plate(Vector3(0.5, 7.0, 5.1), cwx2, Vector3(-6.05, 0, 3.75), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 7.0, 5.1), cwx2, Vector3(-6.05, 0, -3.75), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 4.0, 2.4), cwx2, Vector3(-6.05, 1.5, 0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 7.0, 12.6), cwx2, Vector3(6.05, 0, 0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(12.6, 7.0, 0.5), cwx2, Vector3(0, 0, 6.05), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(12.6, 7.0, 0.5), cwx2, Vector3(0, 0, -6.05), MainframeComplex.STEEL, 0.0)
	# the 3D SIGNAL SCREEN on the +X wall
	var sfr := MeshInstance3D.new()
	sfr.mesh = IcosaColony._cham_mesh(3.0, 0.08, 6.0, 0.45)
	sfr.material_override = site.kit._femissive(MainframeComplex.AMBER, 1.3)
	site.add_child(sfr)
	sfr.global_transform = Transform3D(cb2, site._C + up2 * (site._rF + 3.4))
	sfr.rotate_object_local(Vector3(0, 0, 1), -PI * 0.5)
	sfr.translate_object_local(Vector3(0, 5.72, 0))
	var scr9 := MeshInstance3D.new()
	var sqm := QuadMesh.new()
	sqm.size = Vector2(5.4, 2.5)
	scr9.mesh = sqm
	_radio_smat = _radio_screen_mat()
	scr9.material_override = _radio_smat
	site.add_child(scr9)
	scr9.global_transform = Transform3D(cb2, site._C + up2 * (site._rF + 3.4))
	scr9.rotate_object_local(Vector3(0, 1, 0), -PI * 0.5)
	scr9.translate_object_local(Vector3(0, 0, -5.62))
	# no titles: the screen's colour and the sound ARE the channel
	# console desk + two physical buttons: POWER and STATION
	site.kit._plate(Vector3(1.4, 1.0, 5.0), Transform3D(cb2, site._C + up2 * (site._rF + 0.5)),
		Vector3(2.6, 0, 0), Color("#12161c"), 0.0)
	var dial := MeshInstance3D.new()
	var dlm := CylinderMesh.new()
	dlm.top_radius = 0.5
	dlm.bottom_radius = 0.5
	dlm.height = 0.14
	dial.mesh = dlm
	dial.material_override = site.kit._femissive(MainframeComplex.AMBER, 1.5)
	site.add_child(dial)
	dial.global_transform = Transform3D(cb2, site._C + up2 * (site._rF + 1.1))
	dial.translate_object_local(Vector3(2.6, 0, -2.05))
	site._spins.append({"node": dial, "rate": 0.8})
	# THE TUNER: three real F-buttons -- POWER, tune LEFT, tune RIGHT.
	# POWER stays dark until the radio is actually on.
	for btn in [[Vector3(2.6, 0, 1.7), Color("#ff4444"), 0, "POWER"],
			[Vector3(2.6, 0, -0.9), Color("#ffb000"), 1, "<"],
			[Vector3(2.6, 0, 0.2), Color("#ffb000"), 2, ">"]]:
		var mode: int = int(btn[2])
		var rb := RadioBtn.new()
		rb.host = site
		rb.mode = mode
		var bmi := MeshInstance3D.new()
		var bpm2 := BoxMesh.new()
		bpm2.size = Vector3(0.5, 0.24, 0.5) if mode == 0 else Vector3(0.44, 0.22, 0.44)
		bmi.mesh = bpm2
		bmi.material_override = site.kit._femissive(btn[1], 1.8)
		if mode == 0:
			_radio_pwr_mat = bmi.material_override
		rb.add_child(bmi)
		var bcs := CollisionShape3D.new()
		var bbs := BoxShape3D.new()
		bbs.size = Vector3(0.55, 0.3, 0.55)
		bcs.shape = bbs
		rb.add_child(bcs)
		site.add_child(rb)
		rb.global_transform = Transform3D(cb2, site._C + up2 * (site._rF + 1.12))
		rb.translate_object_local(btn[0] as Vector3)
		var lb2 := Label3D.new()
		lb2.text = str(btn[3])
		lb2.font_size = 22
		lb2.pixel_size = 0.005
		lb2.modulate = btn[1]
		lb2.outline_size = 8
		lb2.outline_modulate = Color(0, 0, 0, 0.9)
		site.add_child(lb2)
		lb2.global_transform = Transform3D(
			cb2 * Basis(Vector3(0, 1, 0), -PI * 0.5),
			Transform3D(cb2, site._C + up2 * (site._rF + 1.55))
			.translated_local(btn[0] as Vector3).origin)
	# the SPECTROGRAM: yellow, fast -- much faster than the radio's --
	# on the -Z wall
	var spfr := MeshInstance3D.new()
	spfr.mesh = IcosaColony._cham_mesh(2.2, 0.08, 5.0, 0.4)
	spfr.material_override = site.kit._femissive(MainframeComplex.AMBER, 1.3)
	site.add_child(spfr)
	spfr.global_transform = Transform3D(cb2, site._C + up2 * (site._rF + 3.2))
	spfr.rotate_object_local(Vector3(1, 0, 0), PI * 0.5)
	spfr.translate_object_local(Vector3(0, -5.72, 0))
	var spq := MeshInstance3D.new()
	var spm := QuadMesh.new()
	spm.size = Vector2(4.5, 1.8)
	spq.mesh = spm
	site._spectro_cache = _spectro_mat()
	spq.material_override = site._spectro_cache
	site.add_child(spq)
	spq.global_transform = Transform3D(cb2, site._C + up2 * (site._rF + 3.2))
	spq.translate_object_local(Vector3(0, 0, -5.62))
	site.kit._sign("INTERUNIVERSE COMMUNICATIONS", cb2, site._C + up2 * (site._rF + 5.9),
		Vector3(0, 0, -5.7), 0.0)
	site._radio_sp = AudioStreamPlayer3D.new()
	site._radio_sp.max_distance = 30.0
	site._radio_sp.volume_db = -4.0
	site.add_child(site._radio_sp)
	site._radio_sp.global_transform = Transform3D(cb2, site._C + up2 * (site._rF + 3.0))
	_radio_streams = [_st_music(), _st_numbers(), _st_static(), _st_drone()]
	_chatter(Transform3D(cb2, site._C + up2 * (site._rF + 1.0)).origin, 77, -14.0)

func _radio_btn(mode: int) -> void:
	if not site._powered:
		Sfx.play("denied", -16.0)
		return
	if site._faults.get("comms", false):
		site._hud_flash("COMMS FAULT -- repair box above the comms roof")
		Sfx.play("denied", -14.0)
		return
	if site._radio_cool > 0.0:
		return
	site._radio_cool = 0.35
	if mode == 0:
		site._radio_on = not site._radio_on
	elif site._radio_on:
		_radio_idx = posmod(_radio_idx + (1 if mode == 2 else -1),
			RADIO_NAMES.size())
	Sfx.play("click", -8.0)
	_radio_apply()

func _radio_apply() -> void:
	# the POWER button IS the pilot light
	if _radio_pwr_mat is StandardMaterial3D:
		(_radio_pwr_mat as StandardMaterial3D).emission_energy_multiplier = \
			2.2 if site._radio_on else 0.12
	# the spectrogram sleeps with the radio
	if site._spectro_cache != null:
		site._spectro_cache.set_shader_parameter("live", 1.0 if site._radio_on else 0.0)
	if _radio_smat != null:
		var hc: Color = RADIO_HUES[_radio_idx] if site._radio_on else Color("#332a10")
		_radio_smat.set_shader_parameter("hue", Vector3(hc.r, hc.g, hc.b))
		_radio_smat.set_shader_parameter("live", 1.0 if site._radio_on else 0.0)
	if site._radio_sp != null:
		site._radio_sp.stop()
		if site._radio_on and _radio_streams[_radio_idx] != null:
			site._radio_sp.stream = _radio_streams[_radio_idx]
			site._radio_sp.play()

## the comms spectrogram: yellow, scrolling FAST -- waterfall columns
## with per-band jitter, quicker than anything on the radio
func _spectro_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;
uniform float live = 0.0;
void fragment(){
	vec2 uv = UV;
	float t = TIME * live;
	float xs = fract(uv.x + t * 0.85);
	float col9 = floor(xs * 44.0);
	float tq = floor(t * 18.0);
	float h = fract(sin(col9 * 12.9898 + tq * 0.37) * 43758.5453);
	float h2 = fract(sin(col9 * 78.233 + tq * 0.11) * 24634.6345);
	float amp = 0.12 + 0.88 * h * (0.55 + 0.45 * h2);
	float bar = step(1.0 - uv.y, amp);
	vec3 gold = vec3(1.0, 0.72, 0.05);
	vec3 col = (gold * bar * (0.35 + 0.65 * (1.0 - uv.y))
		+ gold * 0.07) * (0.12 + 0.88 * live);
	ALBEDO = col;
	EMISSION = col * 1.9;
}
"""
	var m9 := ShaderMaterial.new()
	m9.shader = sh
	return m9

func _radio_screen_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;
uniform vec3 hue = vec3(1.0, 0.7, 0.1);
uniform float live = 0.0;
void fragment(){
	vec2 uv = UV;
	float t = TIME;
	float col9 = floor(uv.x * 24.0);
	float h = fract(sin(col9 * 12.9898) * 43758.5453);
	float bar = step(abs(uv.y - 0.5) * 2.0,
		(0.15 + 0.85 * abs(sin(t * (1.5 + h * 4.0) + col9))) * live + 0.04);
	float scan = 0.5 + 0.5 * sin(uv.y * 60.0 - t * 8.0);
	vec3 col = hue * bar + hue * 0.12 * scan;
	ALBEDO = col;
	EMISSION = col * 1.6;
}
"""
	var m9 := ShaderMaterial.new()
	m9.shader = sh
	return m9

func _bake_pcm(secs: float, f: Callable) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * secs)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var s9 := int(clampf(float(f.call(float(i) / float(rate))), -1.0, 1.0) * 32000.0)
		data[i * 2] = s9 & 0xFF
		data[i * 2 + 1] = (s9 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = n
	return wav

func _st_music() -> AudioStreamWAV:
	# a waltz from the void: detuned pentatonic thirds in 3/4
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	var notes: Array = []
	for i in 12:
		notes.append([0, 3, 5, 7, 10][rng.randi() % 5] + (12 if rng.randf() < 0.3 else 0))
	return _bake_pcm(9.6, func(ts: float) -> float:
		var beat := int(ts / 0.8) % 12
		var frac := fmod(ts, 0.8) / 0.8
		var fq := 196.0 * pow(2.0, float(notes[beat]) / 12.0)
		var env := (1.0 - frac) * (0.5 if beat % 3 != 0 else 0.9)
		return (0.16 * sin(TAU * fq * ts) + 0.1 * sin(TAU * fq * 1.005 * ts)
			+ 0.05 * sin(TAU * fq * 0.5 * ts)) * env)

func _st_numbers():
	# a numbers station: an alien voice reading digits, forever
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var digits := ""
	for i in 10:
		digits += str(rng.randi() % 10) + ". "
	var w = HumanVoice.render(digits, RadioLib.ALIEN_HOSTS[2])
	if w is AudioStreamWAV:
		(w as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(w as AudioStreamWAV).loop_end = (w as AudioStreamWAV).data.size() / 2
	return w

func _st_static() -> AudioStreamWAV:
	# the static sea -- and underneath, REAL morse. It spells HAROLD.
	# dit=1u dah=3u, gaps 1/3/7, standard timing at 0.09s a unit.
	const MORSE := {"H": "....", "A": ".-", "R": ".-.", "O": "---",
		"L": ".-..", "D": "-.."}
	var unit := 0.09
	var tones: Array = []   # [start, length]
	var tcur := 0.8
	for chr9 in "HAROLD":
		for sym in MORSE[chr9]:
			var ln := unit if sym == "." else unit * 3.0
			tones.append([tcur, ln])
			tcur += ln + unit
		tcur += unit * 2.0   # char gap totals 3u with the trailing 1u
	var total := tcur + unit * 7.0 + 0.8
	return _bake_pcm(total, func(ts: float) -> float:
		var v := 0.07 * (fmod(sin(ts * 91731.7) * 43758.5453, 2.0) - 1.0)
		v += 0.03 * sin(TAU * 0.4 * ts) * (fmod(sin(ts * 55117.1) * 12345.6, 2.0) - 1.0)
		for tp in tones:
			var dt9: float = ts - float(tp[0])
			if dt9 >= 0.0 and dt9 < float(tp[1]):
				v += 0.16 * sin(TAU * 620.0 * ts)
		return v)

func _st_drone() -> AudioStreamWAV:
	# five voices holding a chord since before the universe
	return _bake_pcm(8.0, func(ts: float) -> float:
		var v := 0.0
		var fqs := [55.0, 110.0, 164.8, 220.0, 329.6]
		for i in fqs.size():
			v += 0.07 * sin(TAU * float(fqs[i]) * ts) \
				* (0.6 + 0.4 * sin(TAU * ts / 8.0 + float(i) * 1.3))
		return v)

func _chatter(pos: Vector3, seed9: int, db: float) -> void:
	# baking 4s of PCM per emitter was a real chunk of the load bar --
	# three cached variants + per-emitter pitch/offset sound just as
	# alive at a fraction of the cost
	if _chatter_cache.size() >= 3:
		var wav0: AudioStreamWAV = _chatter_cache[seed9 % 3]
		var sp0 := AudioStreamPlayer3D.new()
		sp0.stream = wav0
		sp0.volume_db = db
		sp0.max_distance = 38.0
		sp0.pitch_scale = 0.92 + 0.06 * float(seed9 % 4)
		site.add_child(sp0)
		sp0.global_position = pos
		sp0.play(fmod(float(seed9) * 0.77, 4.0))
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed9
	var rate := 22050
	var secs := 4.0
	var n := int(rate * secs)
	var data := PackedByteArray()
	data.resize(n * 2)
	var beeps: Array = []
	for bi in 14:
		beeps.append([rng.randf() * secs, 0.05 + rng.randf() * 0.2,
			300.0 + rng.randf() * 1900.0])
	for i in n:
		var ts := float(i) / float(rate)
		var v := 0.05 * sin(TAU * 46.0 * ts) + 0.02 * sin(TAU * 91.0 * ts)
		for b9 in beeps:
			var dt9: float = ts - float(b9[0])
			if dt9 >= 0.0 and dt9 < float(b9[1]):
				v += 0.14 * sin(TAU * float(b9[2]) * ts) \
					* (1.0 - dt9 / float(b9[1]))
		if i % int(rate * 0.25) < 40:
			v += 0.06 * (rng.randf() * 2.0 - 1.0)
		var s9 := int(clampf(v, -1.0, 1.0) * 32000.0)
		data[i * 2] = s9 & 0xFF
		data[i * 2 + 1] = (s9 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = n
	_chatter_cache.append(wav)
	var sp := AudioStreamPlayer3D.new()
	sp.stream = wav
	sp.volume_db = db
	sp.max_distance = 38.0
	site.add_child(sp)
	sp.global_position = pos
	sp.play(rng.randf() * secs)
