class_name Soundtrack
extends WorldPart
## Background music that drifts in and out, and yields to radios and synths.

var main: Main

var _bgm: AudioStreamPlayer = null
var _bgm_gap := 0.0
var _bgm_last := -1
var _rhot_t := 0.0
var _rhot := false

func _update_bgm(delta: float) -> void:
	if _bgm == null:
		return
	# a radio playing within earshot owns the airspace. The group scan
	# runs at 2.5Hz, not every frame -- radios don't teleport.
	_rhot_t -= delta
	if _rhot_t <= 0.0:
		_rhot_t = 0.4
		_rhot = false
		if main._player != null:
			for r in get_tree().get_nodes_in_group("radio"):
				if r is RadioTower and is_instance_valid(r) \
						and r.global_position.distance_to(main._player.global_position) < 45.0 \
						and ((r._talk != null and r._talk.playing) \
						or (r._hiss != null and r._hiss.playing)):
					# ANY radio noise counts -- static hiss included
					_rhot = true
					break
			# a running modular synth owns the airspace exactly like a
			# radio does: you cannot hear your patch over the soundtrack
			if not _rhot:
				for sy in get_tree().get_nodes_in_group("modsynth"):
					if sy is ModSynth and is_instance_valid(sy) and sy.powered \
							and sy._ply != null and sy._ply.playing \
							and sy.global_position.distance_to(main._player.global_position) < 45.0:
						_rhot = true
						break
	var radio_hot := _rhot
	if _bgm.stream_paused:
		# the radio walked out of earshot: the song comes back mid-note
		if not radio_hot:
			_bgm.volume_db = -34.0
			_bgm.stream_paused = false
		return
	if _bgm.playing:
		# songs breathe: ~3s fade-in, ~4s fade-out at the natural end
		var want_db := -8.0
		if main.edge._outside_white:
			want_db = -60.0   # your music belongs to the universe
		var pos9 := _bgm.get_playback_position()
		var len9: float = _bgm.stream.get_length() if _bgm.stream != null else 0.0
		if pos9 < 3.0:
			want_db = lerpf(-34.0, -8.0, pos9 / 3.0)
		if len9 > 8.0 and len9 - pos9 < 4.0:
			want_db = lerpf(-8.0, -40.0, clampf((4.0 - (len9 - pos9)) / 4.0, 0.0, 1.0))
		want_db += Settings.music_db()   # the MUSIC VOLUME slider
		if radio_hot:
			want_db = -40.0
		_bgm.volume_db = lerpf(_bgm.volume_db, want_db, minf(1.0, delta * 2.5))
		if radio_hot and _bgm.volume_db < -38.0:
			_bgm.stream_paused = true   # HOLD the song -- it resumes where
			# it was when you leave the radio's range
		return
	if radio_hot:
		return
	_bgm_gap -= delta
	if _bgm_gap > 0.0:
		return
	# PURE chance every time: any track, never the same one twice in a
	# row -- and nothing about it saves, so a fresh launch predicts
	# nothing about what plays first
	var pick9 := randi() % RadioLib.custom_count()
	if RadioLib.custom_count() > 1 and pick9 == _bgm_last:
		pick9 = (pick9 + 1 + randi() % (RadioLib.custom_count() - 1)) \
			% RadioLib.custom_count()
	_bgm_last = pick9
	_bgm.stream = RadioLib.custom_track(pick9)
	_bgm.volume_db = -34.0   # fade-in starts from a whisper
	_bgm.play()
	# minecraft rules after that: songs are an EVENT, minutes apart
	_bgm_gap = randf_range(180.0, 420.0)
