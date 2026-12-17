class_name TempleTrial
extends WorldPart
## Euclid's temple door and the trial behind it.

var main: Main

var _pyramid_exit: Vector3 = Vector3.ZERO
var _temple_btn: Gate
var _temple_np: Vector3 = Vector3.ZERO
var _temple_B: Basis = Basis.IDENTITY
var _temple_opened: bool = false
var _trials_started: bool = false
var _trial_check_t: float = 1.0

## Maze beaten: the button crumbles, a REAL doorway opens in the temple
## base. Walk into the dark opening -> you're inside (bigger inside).
func open_temple_door() -> void:
	if _temple_opened:
		return
	_temple_opened = true
	if _temple_btn and is_instance_valid(_temple_btn):
		_temple_btn.queue_free()
	# the dark opening
	var mouth := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(2.2, 3.0, 0.5)
	mouth.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.01, 0.01, 0.02)
	mouth.material_override = mat
	main.add_child(mouth)
	mouth.global_transform = Transform3D(_temple_B, _temple_np + _temple_B * Vector3(0, 1.5, 4.05))
	# walking into it teleports you inside -- seamless, no key needed
	var zone := Area3D.new()
	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(1.8, 2.6, 1.4)
	col.shape = cs
	zone.add_child(col)
	main.add_child(zone)
	zone.global_transform = Transform3D(_temple_B, _temple_np + _temple_B * Vector3(0, 1.3, 4.5))
	zone.body_entered.connect(_temple_door_entered)

## Teleport DEFERRED: moving the body inside the area callback upsets
## the physics server (Jolt "ref_count" flush errors).
func _temple_door_entered(bdy: Node3D) -> void:
	if bdy is Player and Game.mode == Game.Mode.ON_FOOT:
		_temple_teleport.call_deferred(bdy)

func _temple_teleport(bdy: Node3D) -> void:
	if not is_instance_valid(bdy) or Game.mode != Game.Mode.ON_FOOT:
		return
	Game.zone = "flat"
	Game.zone_g = 9.0
	bdy.respawn_at(Zones.temple_spawn(), Vector3.UP)
	Sfx.play("warp")
	if main._hud:
		main._hud.flash("it is bigger on the inside")
	# the hall wakes up 2 seconds after you step in
	if not _trials_started:
		get_tree().create_timer(2.0).timeout.connect(start_trials)

func start_trials() -> void:
	if _trials_started:
		return
	_trials_started = true
	var dummy = Universe.make_flat_body(Zones.TEMPLE_POS)
	var ppos := main._player.global_position if main._player else Zones.TEMPLE_POS
	var spawned := 0
	var tries := 0
	while spawned < 5 and tries < 60:
		tries += 1
		var cand: Vector3 = Zones.TEMPLE_POS + Vector3(randf_range(-45, 45), -12.0, randf_range(-45, 45))
		if cand.distance_to(ppos) < 18.0:
			continue   # NOT inside the player. ever.
		var e := Enemy.new()
		e.setup(4, dummy, true, spawned % 3 == 2)   # every 3rd: green TANK
		main.add_child(e)
		e.global_position = cand
		spawned += 1
	Sfx.play("warp", -6.0)
	if main._hud:
		main._hud.flash("THE TRIAL BEGINS")

## The fold-maze room number, and whether the guardians are down.
func tick(delta: float) -> void:
	# which fold-maze room are you standing in? (number on screen)
	if main._hud and main._player and Game.mode == Game.Mode.ON_FOOT:
		var mb := Zones.TEMPLE_POS + Vector3(0, 200, 0)
		var room := 0
		if Game.zone == "flat":
			for rk in 4:
				if main._player.global_position.distance_to(mb + Vector3(float(rk) * 400.0, 0, 0)) < 80.0:
					room = rk + 1
					break
		main._hud.set_zone_text(str(room) if room > 0 else "")

	if _trials_started and not Game.trials_done:
		_trial_check_t -= delta
		if _trial_check_t <= 0.0:
			_trial_check_t = 1.0
			var alive := 0
			for en in get_tree().get_nodes_in_group("enemy"):
				if en is Enemy and en.pyramid and is_instance_valid(en):
					alive += 1
			if alive == 0:
				Game.trials_done = true
				Sfx.play("learn")
				if main._hud:
					main._hud.flash("MAZE DOOR UNSEALED")
