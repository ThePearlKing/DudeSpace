class_name Player
extends CharacterBody3D
## On-foot dude. Gravity comes from the nearest planet, so you can walk
## the whole surface of any world. Smash for coins, board a nearby
## rocket with F, toggle the jetpack with J.

## The parts this is made of. Each one is a plain child node that holds
## its own state and reaches the rest through `player`.
var builder: PlayerBuilder = Part.of(self, PlayerBuilder.new(), "player")
var hands: PlayerHands = Part.of(self, PlayerHands.new(), "player")
var weapons: PlayerWeapons = Part.of(self, PlayerWeapons.new(), "player")
var items: PlayerItems = Part.of(self, PlayerItems.new(), "player")
var wiring: PlayerWiring = Part.of(self, PlayerWiring.new(), "player")
var finder: PlayerFinder = Part.of(self, PlayerFinder.new(), "player")


const WALK_SPEED := 9.0
const JUMP_VEL := 8.0        # fixed launch speed -> low gravity = higher jump
const MOUSE_SENS := 0.0025
const SMASH_COOLDOWN := 0.16
const SMASH_RADIUS := 4.5
const JET_THRUST := 16.0
const JET_BURN := 6.0
const AIR_ACCEL := 8.0        # limited steering while airborne / in flight
var _head: Node3D
var _camera: Camera3D
var _smash_area: Area3D
var _pitch: float = 0.0
var _look: Vector2 = Vector2.ZERO
var _cooldown: float = 0.0
var _shake: float = 0.0
var _cd_until: Dictionary = {}   # weapon id -> playtime it fires again
var _jetting: bool = false
var _g: float = 5.0
var _hand: Node3D
var _held: Node3D
var _punch: float = 0.0
var _body: Human
var _view_mode: int = 0   # 0 fps · 1 third (behind) · 2 second (face cam)
var noclip: bool = false  # cheat: fast free flight, no gravity, no walls
var freecam: bool = false # photo mode: camera flies, your DUDE stays put
var _fc: Camera3D = null
var _zoom_f: float = 1.0    # C = spyglass zoom (when C isn't jet-down)
var _zooming: bool = false
var _zoom_extra: float = 1.0   # wheel while zoomed: a touch tighter

func set_body_pose(v: int) -> void:
	if _body:
		_body.set_pose(v)

func toggle_freecam() -> void:
	freecam = not freecam
	if freecam:
		_fc = Camera3D.new()
		_fc.fov = Settings.fov
		get_tree().current_scene.add_child(_fc)
		_fc.global_transform = _camera.global_transform
		_fc.current = true
		_fc.cull_mask = 0xFFFFF & ~(1 << 9)   # face cam never sees the hand
		_apply_body_vis()
		if _hand:
			_hand.visible = false
	else:
		if _fc and is_instance_valid(_fc):
			_fc.queue_free()
		_fc = null
		_camera.current = true
		if _hand:
			_hand.visible = _view_mode == 0 and not Game.hud_hidden
		_apply_body_vis()

func _apply_body_vis() -> void:
	# the body is ALWAYS visible -- what changes is which cameras may
	# render it. fps: layer 11 only (your camera masks it out; windows,
	# TVs, friends see you whole). third person: plain layer 1.
	if _body == null:
		return
	_body.visible = true
	_set_layers(_body, (1 << 10) if _view_mode == 0 else 1)

func _set_layers(n: Node, mask: int) -> void:
	if n is VisualInstance3D:
		n.layers = mask
	for c in n.get_children():
		_set_layers(c, mask)

func _ready() -> void:
	add_to_group("player")
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.height = 2.0
	cap.radius = 0.4
	col.shape = cap
	add_child(col)
	# stairs are SLOPES: the ramp colliders over staircases run steeper
	# than the 45-degree default, which made the engine treat them as
	# walls -- that was the never-fixed 'i still have to jump' bug
	floor_max_angle = deg_to_rad(66.0)
	floor_snap_length = 0.6

	_head = Node3D.new()
	_head.position = Vector3(0, 0.7, 0)
	add_child(_head)
	_camera = Camera3D.new()
	_camera.current = true
	_camera.far = 1000000.0
	# your OWN body lives on layer 11: every other camera sees it, yours
	# doesn't -- so windows and TVs show a person, not a floating hand
	_camera.cull_mask = 0xFFFFF & ~(1 << 10)
	_head.add_child(_camera)

	_smash_area = Area3D.new()
	_smash_area.monitoring = true
	var sc := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = SMASH_RADIUS
	sc.shape = sph
	sc.position = Vector3(0, 0, -3.5)
	_smash_area.add_child(sc)
	_camera.add_child(_smash_area)

	_build_hand()
	_build_body()
	_jetting = Inventory.jet_on and Inventory.has_jetpack   # as you left it
	Inventory.changed.connect(func() -> void:
		if _body and is_instance_valid(_body):
			_body.dress(Inventory.equip)
			# fresh armor meshes spawn on layer 1 -- re-layer at once or the
			# chestplate photobombs first person for a frame on hotbar scroll
			_apply_body_vis())
	# grab the mouse ONLY once the loading screen is gone -- capturing
	# mid-boot fails on X11 (NO GRAB) because the window isn't ready
	if Main.here == null or Main.here._load_layer == null:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# dying REMEMBERS the spot; it does not paint it on your screen.
	# If you want to go back for your things, ask the locator for LAST
	# DEATH and it will point you.
	Game.killed.connect(func() -> void:
		Game.last_death = global_position
		Game.has_last_death = true)

func _char_color() -> Color:
	var hex: String = Save.character.get("color", "3aa0ff")
	var c := Color.html(hex)
	return c if c != Color(0, 0, 0, 1) or hex.begins_with("00") else Color("#3aa0ff")

func _char_shader() -> String:
	return Save.character.get("shader", "none")

func _build_hand() -> void:
	# First-person arm wears YOUR character skin (colour + weird shader
	# + the EFFECT parameters, fluid and all).
	var skin := ShaderLib.make(_char_shader(), _char_color(), null,
		Save.character.get("fx", {}))
	_hand = Node3D.new()
	_camera.add_child(_hand)
	_hand.position = HAND_REST
	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(0.22, 0.22, 0.6)
	arm.mesh = am
	arm.material_override = skin
	arm.position = Vector3(0, 0, 0.35)
	_hand.add_child(arm)
	var fist := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.3, 0.32, 0.34)
	fist.mesh = fm
	fist.material_override = skin   # same skin as the arm, fx included
	_hand.add_child(fist)

	# held item shown in front of the fist (a tiny MODEL, not a cube)
	_held = Node3D.new()
	_held.position = Vector3(0, 0.05, -0.4)
	_hand.add_child(_held)
	_held.visible = false

func _build_body() -> void:
	# Third-person body: the full character, hidden in first person.
	_body = Human.new()
	add_child(_body)
	_body.position = Vector3(0, -1.0, 0)
	_body.build(_char_color(), _char_shader(), Save.loaded_paint(),
		Save.character.get("fx", {}))
	_body.dress(Inventory.equip)
	_apply_body_vis()

## Called after the save is applied (the save loads AFTER the player
## spawns, so the J-state must be re-read).
func restore_jet() -> void:
	_jetting = Inventory.jet_on and Inventory.has_jetpack

## Re-skin after an Edit Character session (pause menu).
func refresh_look() -> void:
	if _body and is_instance_valid(_body):
		_body.queue_free()
	_build_body()
	_body.visible = _view_mode != 0
	if _hand and is_instance_valid(_hand):
		_hand.queue_free()
	_build_hand()
	_hand.visible = _view_mode == 0 and not Game.hud_hidden
	hands._update_held()

func _toggle_view() -> void:
	_view_mode = (_view_mode + 1) % 3
	match _view_mode:
		0:   # first person
			_camera.position = Vector3.ZERO
			_camera.rotation = Vector3.ZERO
		1:   # third person, behind
			_camera.position = Vector3(0, 1.4, 6.0)
			_camera.rotation = Vector3.ZERO
		2:   # second person: in front, looking back at your face
			_camera.position = Vector3(0, 1.4, -6.0)
			_camera.rotation = Vector3(0, PI, 0)
	if _hand:
		_hand.visible = _view_mode == 0 and not Game.hud_hidden
	if _body:
		_apply_body_vis()

func camera() -> Camera3D:
	return _camera

## Where the camera is pointed, in world space. Used by anything that
## wants to do less work behind your back.
func look_dir() -> Vector3:
	if _camera == null:
		return -global_transform.basis.z
	return -_camera.global_transform.basis.z

func _ui_open() -> bool:
	return Input.mouse_mode != Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if Game.mode != Game.Mode.ON_FOOT or Game.dead:
		return
	if _ghost != null and event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_LEFT]:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			builder._confirm_ghost()   # RMB places. LMB or Esc cancels.
		else:
			_ghost_hushed = _ghost_kind   # stays away till you swap slots
			builder._cancel_ghost()
		# ONLY the two buttons we actually used: this used to swallow the
		# scroll wheel as well, so holding a placeable froze the hotbar
		get_viewport().set_input_as_handled()
		return
	# door/DESTROY modes only bite while the Furniture Placer is in hand;
	# swap items and your clicks are punches again, no funeral
	if (_door_mode or _wreck_mode) \
			and Inventory.slot_id(Inventory.selected) != "furnkit":
		if _door_mode or _wreck_mode:
			_door_mode = false
			_wreck_mode = false
			_door_frame = null
			var hudm = get_tree().get_first_node_in_group("hud")
			if hudm:
				hudm.flash("door/destroy tool sleeps — hold the Furniture Placer to use it")
	if _door_mode and event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		builder._door_click()
		get_viewport().set_input_as_handled()
		return
	if _door_mode and event is InputEventKey and event.pressed \
			and event.keycode == KEY_ESCAPE:
		_door_mode = false
		_door_frame = null
		Sfx.play("click", -18.0)
		get_viewport().set_input_as_handled()
		return
	if _wreck_mode and event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		builder._wreck_click()
		get_viewport().set_input_as_handled()
		return
	if _wreck_mode and event is InputEventKey and event.pressed \
			and event.keycode == KEY_ESCAPE:
		_wreck_mode = false
		Sfx.play("click", -18.0)
		get_viewport().set_input_as_handled()
		return
	# house DELETE tool: lives on the House Kit the same way DESTROY
	# lives on the Furniture Placer
	if _hwreck_mode and Inventory.slot_id(Inventory.selected) != "housekit":
		_hwreck_mode = false
	# right-click ALWAYS backs out of the destroy tools (Esc can get
	# eaten by the pause menu -- nobody stays trapped in delete mode)
	if (_hwreck_mode or _wreck_mode) and event is InputEventMouseButton \
			and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_hwreck_mode = false
		_wreck_mode = false
		var hudc = get_tree().get_first_node_in_group("hud")
		if hudc:
			hudc.flash("delete tool off")
		Sfx.play("click", -18.0)
		get_viewport().set_input_as_handled()
		return
	if _hwreck_mode and event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		builder._hwreck_click()
		get_viewport().set_input_as_handled()
		return
	if _hwreck_mode and event is InputEventKey and event.pressed \
			and event.keycode == KEY_ESCAPE:
		_hwreck_mode = false
		Sfx.play("click", -18.0)
		get_viewport().set_input_as_handled()
		return
	if _ghost != null and event is InputEventKey and event.pressed 			and event.keycode == KEY_ESCAPE:
		# HUSH it, do not just cancel: the preview lives on the held item,
		# so a plain cancel respawns it next frame and the NEXT Esc eats
		# itself on the new ghost -- which is how holding a placeable made
		# the pause menu impossible to open.
		builder.hush_ghost()
		get_viewport().set_input_as_handled()
		return
	if _ghost != null and event is InputEventKey and event.pressed and event.keycode == KEY_R:
		if _ghost_kind != "doorframe":
			_ghost_yaw += PI * 0.25   # R: rotate the hologram
		get_viewport().set_input_as_handled()
		return
	if _ghost != null and _ghost_kind == "station" and event is InputEventKey \
			and event.pressed and event.keycode == KEY_T:
		_ring_snap = not _ring_snap
		var hudr = get_tree().get_first_node_in_group("hud")
		if hudr:
			hudr.flash("RING SNAP %s — docked pieces %s" % [
				"ON" if _ring_snap else "OFF",
				"curve around the planet" if _ring_snap else "extend dead flat"])
		Sfx.play("click", -14.0)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
			and get_window().has_focus():
		_look += event.relative
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc9: int = event.keycode
		if kc9 == Settings.key("interact"):
			_interact()
		elif kc9 == Settings.key("jetpack"):
			if Inventory.has_jetpack:
				_jetting = not _jetting
				Inventory.jet_on = _jetting
		elif kc9 >= KEY_1 and kc9 <= KEY_5:
			Inventory.select_slot(kc9 - KEY_1)
		elif kc9 == KEY_F5:
			_toggle_view()
		elif kc9 == Settings.key("drop"):
			Inventory.drop_slot(Inventory.selected)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_RIGHT:
				items._use_selected()
			MOUSE_BUTTON_WHEEL_DOWN:
				if not _ui_open():
					if _zooming:
						_zoom_extra = minf(1.0, _zoom_extra / 0.82)   # ease back out
					elif wiring._port_picking():
						wiring._cycle_port(-1)
					else:
						Inventory.select_slot((Inventory.selected + 1) % 5)
			MOUSE_BUTTON_WHEEL_UP:
				if not _ui_open():
					if _zooming:
						_zoom_extra = maxf(0.10, _zoom_extra * 0.82)  # telescope territory
					elif wiring._port_picking():
						wiring._cycle_port(1)
					else:
						Inventory.select_slot((Inventory.selected + 4) % 5)

## How deep something thick has you, 0..1. Written by whatever has hold
## of you (Eughe's slime is the only thing so far) and read by the walk.
var mire: float = 0.0

## 1 while a direction is held, 0 otherwise -- read by whatever has hold
## of you to tell struggling from standing still.
var wish_len: float = 0.0

func jetting() -> bool:
	return _jetting

var seated: Node3D = null   # bench seat marker we're parked on
var _ghost: Node3D = null   # placement preview hologram
var _ghost_kind := ""
var _ghost_hushed := ""     # id LMB-dismissed; slot swap clears it
var _ghost_yaw := 0.0
var _door_mode: bool = false      # door tool armed: clicks select frames
var _door_frame: Node3D = null    # first frame clicked
var _wreck_mode: bool = false     # DESTROY tool: clicks break furniture
var _hwreck_mode: bool = false    # DELETE tool: one click demolishes houses/machines
var _ring_snap: bool = true       # station docks curve around the planet (T)
var _deck_hit := Vector3.ZERO

func sit_on(seat: Node3D) -> void:
	seated = seat
	seat.set_meta("taken", true)
	velocity = Vector3.ZERO
	if _body and is_instance_valid(_body):
		_body.pose = 6   # the third-person body actually SITS

func _physics_process(delta: float) -> void:
	if Game.mode != Game.Mode.ON_FOOT:
		return
	# parked on a bench: pinned until a movement key. the humans sit on
	# their side, you sit on yours. equality.
	builder._auto_ghost()
	if _ghost != null:
		builder._update_ghost()
	if seated != null:
		if not is_instance_valid(seated):
			seated = null
		elif Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_A) \
				or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_D) \
				or Input.is_key_pressed(KEY_SPACE):
			seated.set_meta("taken", false)
			var su := (global_position - Universe.nearest(global_position).center).normalized()
			global_position += su * 0.4
			seated = null
			if _body and is_instance_valid(_body):
				_body.pose = 0
			_head.rotation.y = 0.0
		else:
			var su2: Vector3 = seated.global_transform.basis.y
			global_position = seated.global_position + su2 * 0.6
			velocity = Vector3.ZERO
			# seated: the BODY stays put -- only the head turns
			if not _ui_open() and not Game.dead:
				var ssens := MOUSE_SENS * Settings.mouse_sensitivity
				_head.rotation.y = clampf(_head.rotation.y - _look.x * ssens,
					-1.5, 1.5)
				_pitch = clampf(_pitch - _look.y * ssens, -1.5707, 1.5707)
				_head.rotation.x = _pitch
			_look = Vector2.ZERO
			return
	# passenger seat: glued to the pilot's synced rocket, no physics of ours
	if riding_peer != -1:
		var in_rk: bool = Main.here != null \
			and Main.here.avatars.peer_in_rocket(riding_peer)
		if not Net.active or not Net.player_pos.has(riding_peer) or not in_rk:
			# pilot landed (or vanished): the ride is over, gently
			riding_peer = -1
			Net.set_riding(-1)
			var hudr9 = get_tree().get_first_node_in_group("hud")
			if hudr9:
				hudr9.flash("the rocket landed — you hop off")
		else:
			# seat ON the rocket's hull, not the pilot's head. Two seats
			# on a 2.0: side by side.
			var rtf = Main.here.avatars.peer_rocket_tf(riding_peer)
			var seat_up: Vector3 = Net.player_ups.get(riding_peer, Vector3.UP)
			var lat := 0.0
			if Net.rider_count(riding_peer) > 1:
				lat = (float(maxi(0, Net.rider_index(riding_peer))) * 2.0 - 1.0) * 0.9
			var seat: Vector3
			if rtf is Transform3D:
				seat = (rtf as Transform3D) * Vector3(lat, 1.8, -0.5)
			else:
				seat = (Net.player_pos[riding_peer] as Vector3) + seat_up * 1.6
			global_position = global_position.lerp(
				seat, minf(1.0, delta * 12.0))
			velocity = Vector3.ZERO
			return
	# C zooms whenever it isn't busy meaning "down" (jetpack/zero-g/fly modes)
	# V = zoom, always. C keeps meaning "down".
	_zooming = Input.is_key_pressed(Settings.key("zoom")) and not _ui_open() and not Game.dead and not freecam
	if not _zooming:
		_zoom_extra = 1.0
	_zoom_f = lerpf(_zoom_f, 0.42 * _zoom_extra if _zooming else 1.0, delta * 9.0)
	_camera.fov = Settings.fov * _zoom_f

	# --- FREECAM: the camera flies, the body stays planted for its photo ---
	if freecam and _fc and is_instance_valid(_fc):
		if not _ui_open() and not Game.dead:
			var sens2 := MOUSE_SENS * Settings.mouse_sensitivity
			_fc.rotate_y(-_look.x * sens2)
			_fc.rotate_object_local(Vector3.RIGHT, -_look.y * sens2)
		_look = Vector2.ZERO
		if not _ui_open() and not Game.dead:
			var cb2 := _fc.global_transform.basis
			var fly2 := Vector3.ZERO
			if Input.is_key_pressed(KEY_W): fly2 -= cb2.z
			if Input.is_key_pressed(KEY_S): fly2 += cb2.z
			if Input.is_key_pressed(KEY_A): fly2 -= cb2.x
			if Input.is_key_pressed(KEY_D): fly2 += cb2.x
			if Input.is_key_pressed(KEY_SPACE): fly2 += cb2.y
			if Input.is_key_pressed(Settings.key("jet_down")): fly2 -= cb2.y
			if fly2.length() > 0.1:
				var spd2 := 60.0 if Input.is_key_pressed(KEY_SHIFT) else 12.0
				_fc.global_position += fly2.normalized() * spd2 * delta
		velocity = Vector3.ZERO
		if _body:
			_body.animate(0.0, true, delta, false)
		return

	# --- NOCLIP: fully outside gravity. No alignment, no zones, no falls.
	# Camera keeps ITS orientation no matter what planet slides past. ---
	if noclip:
		if not _ui_open() and not Game.dead:
			var sens := MOUSE_SENS * Settings.mouse_sensitivity
			if _look.x != 0.0:
				rotate_object_local(Vector3.UP, -_look.x * sens)
			_pitch = clampf(_pitch - _look.y * sens, -1.5707, 1.5707)
			_head.rotation.x = _pitch
		_look = Vector2.ZERO
		if not _ui_open() and not Game.dead:
			var cb := _camera.global_transform.basis
			var fly := Vector3.ZERO
			if Input.is_key_pressed(KEY_W): fly -= cb.z
			if Input.is_key_pressed(KEY_S): fly += cb.z
			if Input.is_key_pressed(KEY_A): fly -= cb.x
			if Input.is_key_pressed(KEY_D): fly += cb.x
			if Input.is_key_pressed(KEY_SPACE): fly += global_transform.basis.y
			if Input.is_key_pressed(Settings.key("jet_down")): fly -= global_transform.basis.y
			if fly.length() > 0.1:
				# three gears: SHIFT crawls (threading small gaps),
				# plain cruises, CTRL is the old warp-speed
				var spd := 300.0
				if Input.is_key_pressed(KEY_SHIFT):
					spd = 6.0
				elif Input.is_key_pressed(KEY_CTRL):
					spd = 8000.0
				global_position += fly.normalized() * spd * delta
		velocity = Vector3.ZERO
		_update_shake(delta)
		hands._update_hand(delta)
		return

	# --- gravity frame: radial around planets, flat/zero inside pockets ---
	var up: Vector3
	match Game.zone:
		"flat":
			up = Vector3.UP
			_g = Game.zone_g
		"zero":
			up = Vector3.UP
			_g = 0.0
		_:
			var body := Universe.nearest(global_position)
			_g = body.g_surf
			up = Universe.surface_up(body, global_position)

	if not _ui_open() and not Game.dead:
		_align_up(up)
		var sens := MOUSE_SENS * Settings.mouse_sensitivity * _zoom_f
		if _look.x != 0.0:
			global_transform.basis = Basis(up, -_look.x * sens) * global_transform.basis
			global_transform.basis = global_transform.basis.orthonormalized()
		_pitch = clampf(_pitch - _look.y * sens, -1.5707, 1.5707)
		_head.rotation.x = _pitch
	_look = Vector2.ZERO

	# orbit-wand ride: one sideways kick at the top of the arc = orbit
	if _orbit_boost_t > 0.0:
		_orbit_boost_t -= delta
		if is_on_floor():
			_orbit_boost_t = 0.0
		else:
			var ob = Universe.nearest(global_position)
			var oup: Vector3 = (global_position - ob.center).normalized()
			var alt: float = global_position.distance_to(ob.center)
			if alt > ob.radius * 1.15 and velocity.dot(oup) <= 0.0:
				var vt := velocity - oup * velocity.dot(oup)
				if vt.length() < 0.5:
					vt = oup.cross(Vector3.UP)
					if vt.length() < 0.05:
						vt = oup.cross(Vector3.RIGHT)
				velocity = vt.normalized() * sqrt(ob.g_surf * ob.radius * ob.radius / alt)
				_orbit_boost_t = 0.0
				Sfx.play("warp", -14.0)

	var b := global_transform.basis
	var input := Vector3.ZERO
	if not _ui_open() and not Game.dead:
		if Input.is_key_pressed(KEY_W): input.z -= 1.0
		if Input.is_key_pressed(KEY_S): input.z += 1.0
		if Input.is_key_pressed(KEY_A): input.x -= 1.0
		if Input.is_key_pressed(KEY_D): input.x += 1.0
	var wish := b.x * input.x + b.z * input.z
	wish = wish - up * wish.dot(up)
	wish = wish.normalized() if wish.length() > 0.01 else Vector3.ZERO
	# ARE YOU TRYING TO MOVE? Not "are you moving" -- something that has
	# hold of your legs has already taken the speed away, and asking the
	# velocity whether you are fighting it means the harder it grips the
	# less it believes you are struggling. That is a trap with no exit.
	wish_len = wish.length()

	var can_input := not _ui_open() and not Game.dead
	var jet_ok := _jetting and Inventory.has_jetpack and Inventory.jet_fuel > 0.0 and can_input

	if Game.zone == "zero":
		# ZERO-G: drift. Jetpack is your only authority.
		if jet_ok:
			var jp := JET_THRUST * Inventory.jet_power * weapons._buff_mult()
			var thrust := wish * jp
			if Input.is_key_pressed(KEY_SPACE): thrust += up * jp
			if Input.is_key_pressed(Settings.key("jet_down")): thrust -= up * jp
			if thrust.length() > 0.1:
				velocity += thrust.normalized() * jp * delta
				Inventory.jet_fuel = maxf(0.0, Inventory.jet_fuel - JET_BURN * 0.6 * delta)
		velocity = velocity.lerp(Vector3.ZERO, delta * 0.15)
	elif is_on_floor() and not (jet_ok and Input.is_key_pressed(KEY_SPACE)):
		# WALK
		var v_up := maxf(velocity.dot(up), 0.0)
		if can_input and Input.is_key_pressed(KEY_SPACE):
			v_up = JUMP_VEL              # fixed launch -> low gravity jumps higher
		v_up -= _g * delta
		# MIRED: something thick has hold of your legs. Eughe's slime
		# sets this, 0 when you are on top of it and climbing toward 1
		# as you go under, and wading is the difference between a
		# hazard you can feel and a damage number with no cause.
		var spd9 := WALK_SPEED * weapons._buff_mult() * (1.0 - 0.62 * mire)
		if mire > 0.05:
			v_up = minf(v_up, JUMP_VEL * (1.0 - mire))   # no clean hop out
		velocity = wish * spd9 + up * v_up
	elif Game.underwater:
		# SWIMMING: the water carries you. Heavy drag, a slow sink,
		# Space strokes up, C strokes down, WASD swims -- no jetpack
		# needed, no jetpack fuel burned.
		velocity = velocity.lerp(Vector3.ZERO, minf(1.0, delta * 1.6))
		velocity += Universe.gravity_at(global_position) * delta * 0.12
		if Input.is_key_pressed(KEY_SPACE):
			velocity += up * 15.0 * delta
		if Input.is_key_pressed(Settings.key("jet_down")):
			velocity -= up * 11.0 * delta
		velocity += wish * 11.0 * delta
		if velocity.length() > 8.0:
			velocity = velocity.normalized() * 8.0
	else:
		# AIRBORNE free body: momentum + gravity. Barely steerable...
		if Game.zone == "":
			velocity += Universe.gravity_at(global_position) * delta
		else:
			velocity -= up * _g * delta
		if jet_ok:
			# ...unless the jetpack is on: Space up, C down, WASD real force.
			if Input.is_key_pressed(KEY_SPACE):
				velocity += up * JET_THRUST * Inventory.jet_power * delta
				Inventory.jet_fuel = maxf(0.0, Inventory.jet_fuel - JET_BURN * delta)
			if Input.is_key_pressed(Settings.key("jet_down")):
				velocity -= up * JET_THRUST * Inventory.jet_power * 0.8 * delta
				Inventory.jet_fuel = maxf(0.0, Inventory.jet_fuel - JET_BURN * 0.5 * delta)
			velocity += wish * AIR_ACCEL * delta
		else:
			velocity += wish * 1.2 * delta   # nearly no air control without jetpack
	# NOTE: jetpack stays toggled on at 0 fuel -- it just can't thrust
	# until you feed it another canister.

	up_direction = up
	move_and_slide()
	# STAIR STEP: bumping a small ledge (<=0.55) while walking on the
	# ground lifts you onto it -- every stair works, no ramps needed
	if is_on_wall() and is_on_floor() and wish.length() > 0.1:
		var sspace := get_world_3d().direct_space_state
		var fwd := wish.normalized()
		var head := global_position + up * 1.6 + fwd * 0.75
		var qh := PhysicsRayQueryParameters3D.create(head, head - up * 1.55)
		qh.exclude = [get_rid()]
		var hh := sspace.intersect_ray(qh)
		if hh:
			var rise: float = 1.55 - (head - (hh.position as Vector3)).dot(up)
			if rise > 0.06 and rise <= 0.55 \
					and (hh.normal as Vector3).dot(up) > 0.6:
				var clr := PhysicsRayQueryParameters3D.create(
					(hh.position as Vector3) + up * 0.1,
					(hh.position as Vector3) + up * 1.9)
				clr.exclude = [get_rid()]
				if not sspace.intersect_ray(clr):
					global_position += up * (rise + 0.05) + fwd * 0.12

	if Game.cam_aiming:
		velocity = Vector3.ZERO
		return
	# cooldowns are PER WEAPON: swapping guns never inherits another
	# gun's wait (the mass driver was locking the AK)
	var wid0 := Inventory.slot_id(Inventory.selected)
	_cooldown = maxf(0.0, float(_cd_until.get(wid0, 0.0)) - Game.playtime)
	if not _ui_open() and not Game.dead and not _door_mode and not _wreck_mode \
			and not _hwreck_mode \
			and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _cooldown <= 0.0:
		weapons._fire()
		_cd_until[wid0] = Game.playtime \
			+ float(Inventory.current_weapon()["rate"])
	_update_shake(delta)
	hands._update_hand(delta)
	builder._update_hwreck_preview()
	# planet lock: the ping follows the body (Harold ORBITS)
	if Game.locator_planet != "" and Game.playtime < Game.locator_until:
		var lb = Universe.body_named(Game.locator_planet)
		if lb != null:
			Game.locator_targets = [lb.center]
	wiring._update_tool_hover()

	# third-person body animation + jetpack on the back
	if _body:
		var thrusting := jet_ok and (Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(Settings.key("jet_down")))
		_body.set_jetpack(Inventory.has_jetpack, thrusting,
			3 if Inventory.jet_max >= 1000.0 \
			else (2 if Inventory.jet_max >= 500.0 else 1))
		var hspd := (velocity - up * velocity.dot(up)).length()
		_body.animate(hspd, is_on_floor(), delta, thrusting)

const HAND_REST := Vector3(0.5, -0.45, -0.95)

func _align_up(up: Vector3) -> void:
	var cur := global_transform.basis.y
	var axis := cur.cross(up)
	var ang := cur.angle_to(up)
	if axis.length() > 0.0001 and ang > 0.0001:
		global_transform.basis = Basis(axis.normalized(), ang) * global_transform.basis
		global_transform.basis = global_transform.basis.orthonormalized()

func _update_shake(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		_camera.h_offset = randf_range(-_shake, _shake) * 0.3
		_camera.v_offset = randf_range(-_shake, _shake) * 0.3
	else:
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0

var _apple_warn_t: float = -99.0

## Rocket stands upright: its nose (local -Z) points along the surface up.
func _rocket_basis(up: Vector3) -> Basis:
	var z := -up
	var x := up.cross(Vector3(0, 1, 0))
	if x.length() < 0.01:
		x = up.cross(Vector3(1, 0, 0))
	x = x.normalized()
	var y := z.cross(x).normalized()
	return Basis(x, y, z).orthonormalized()

var _orbit_boost_t: float = 0.0   # waiting to circularize at the top of the arc

## FLING a body skyward; at the top of the arc it gets one clean sideways
## kick onto a circular orbit. No teleporting -- you watch the whole ride.
func _launch_orbit(n: Node3D) -> void:
	var b = Universe.nearest(n.global_position)
	var up: Vector3 = (n.global_position - b.center).normalized()
	var tang := up.cross(Vector3.UP)
	if tang.length() < 0.05:
		tang = up.cross(Vector3.RIGHT)
	tang = tang.normalized()
	# vertical speed that coasts up to ~1.6R, plus a sideways nudge
	var v_up: float = sqrt(0.78 * b.g_surf * b.radius)
	var v0: Vector3 = up * v_up + tang * v_up * 0.22
	if n is Enemy or n is Animal:
		n.orbit_t = 600.0
		n.orbit_boost = true
		n.velocity = v0
	elif n == self:
		velocity = v0
		_orbit_boost_t = 40.0
	elif n is CharacterBody3D:
		n.velocity = v0
	elif "vel" in n:
		n.vel = v0
	Game.zone = ""   # you can't orbit inside a pocket dimension
	Sfx.play("warp", -8.0)
	_shake = 0.2

var riding_peer: int = -1   # sitting in a friend's Rocket 2.0 bubble

func _interact() -> void:
	# riding shotgun: F hops off
	if riding_peer != -1:
		riding_peer = -1
		Net.set_riding(-1)
		var hud0 = get_tree().get_first_node_in_group("hud")
		if hud0:
			hud0.flash("hopped off")
		return
	# holding the ORBIT WAND: F sends YOU around the planet
	if Inventory.slot_id(Inventory.selected) == "orbitwand":
		_launch_orbit(self)
		return
	# FIRST: whatever you're LOOKING at (camera ray). Fallback: nearest.
	var space := get_world_3d().direct_space_state
	var from := _camera.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - _camera.global_transform.basis.z * 8.0)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit:
		var n: Node = hit.collider
		while n:
			if n.has_meta("net_pilot") and Net.active \
					and Net.player_names.has(int(n.get_meta("net_pilot"))):
				# only a LIVE pilot's rocket counts -- stale displays never
				# swallow your F press
				var hudp = get_tree().get_first_node_in_group("hud")
				var pilotid := int(n.get_meta("net_pilot"))
				# every rocket carries friends now: the 1.0 straps ONE to
				# the hull, the 2.0's bubble seats TWO
				var cap := 2 if bool(n.get_meta("net_mk2", false)) else 1
				if Net.rider_count(pilotid) >= cap:
					if hudp:
						hudp.flash("seats full — %d rider%s already aboard" \
							% [cap, "s" if cap > 1 else ""])
				else:
					riding_peer = pilotid
					Net.set_riding(pilotid)
					if hudp:
						hudp.flash("riding with %s -- F to hop off" \
							% str(Net.player_names.get(riding_peer, "them")))
					Sfx.play("click")
				return
			if n is Gate or n is MengerShrine:
				n.use(self)
				return
			if n is SpawnBeacon:
				n.activate_spawn()
				Sfx.play("click")
				return
			if n is Rocket and not n.piloted:
				if Game.playtime >= Game.board_lock and n.has_method("board"):
					n.board(self)
				return
			if n.has_method("use") and not n is Player:
				n.use()
				return
			n = n.get_parent()

	# nothing under the crosshair = nothing happens. F is aim-only.
	Sfx.play("denied", -22.0)

func _nearest_in(grp: String, r: float) -> Node3D:
	var best: Node3D = null
	var bd := r
	for n in get_tree().get_nodes_in_group(grp):
		var d: float = global_position.distance_to(n.global_position)
		if d < bd:
			bd = d
			best = n
	return best

func respawn_at(pos: Vector3, up: Vector3) -> void:
	visible = true
	set_physics_process(true)
	if _hand:
		_hand.visible = _view_mode == 0 and not Game.hud_hidden
	if _body:
		_apply_body_vis()
	_camera.current = true
	global_position = pos
	global_transform.basis = _basis_from_up(up)
	velocity = Vector3.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _try_board() -> void:
	if Game.playtime < Game.board_lock:
		return   # just exited -- don't bounce straight back in
	for r in get_tree().get_nodes_in_group("rocket"):
		if global_position.distance_to(r.global_position) < 8.0 and r.has_method("board"):
			r.board(self)
			return

## Called by the rocket when boarding.
func enter_vehicle() -> void:
	visible = false
	set_physics_process(false)
	_camera.current = false

## Called by the rocket when disembarking onto a planet surface.
func exit_vehicle(pos: Vector3, up: Vector3) -> void:
	visible = true
	set_physics_process(true)
	global_position = pos
	global_transform.basis = _basis_from_up(up)
	velocity = Vector3.ZERO
	_camera.current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func god_throwback(to: Vector3) -> void:
	global_position = to
	velocity = Vector3.ZERO

func _basis_from_up(up: Vector3) -> Basis:
	var t := Vector3(0, 1, 0)
	if absf(up.dot(t)) > 0.99:
		t = Vector3(1, 0, 0)
	var x := t.cross(up).normalized()
	var z := x.cross(up).normalized()
	return Basis(x, up, z).orthonormalized()
