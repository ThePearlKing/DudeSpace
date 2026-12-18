class_name Main
extends Node3D
## Builds the whole universe in code: every planet (with its shader or
## material), its content, the player + rocket, and all UI. Runs the two
## global rules each frame: the universe-edge throwback and TIN 618's
## time dilation.

## The parts this is made of. Each one is a plain child node that holds
## its own state and reaches the rest through `main`.
var sky: WorldSky = Part.of(self, WorldSky.new(), "main")
var sky_show: SkyShow = Part.of(self, SkyShow.new(), "main")
var edge: UniverseEdge = Part.of(self, UniverseEdge.new(), "main")
var soundtrack: Soundtrack = Part.of(self, Soundtrack.new(), "main")
var looks: PlanetLooks = Part.of(self, PlanetLooks.new(), "main")
var planets: PlanetBuilder = Part.of(self, PlanetBuilder.new(), "main")
var content: PlanetContent = Part.of(self, PlanetContent.new(), "main")
var props: PlanetProps = Part.of(self, PlanetProps.new(), "main")
var mines: Mines = Part.of(self, Mines.new(), "main")
var monuments: Monuments = Part.of(self, Monuments.new(), "main")
var events: WorldEvents = Part.of(self, WorldEvents.new(), "main")
var temple: TempleTrial = Part.of(self, TempleTrial.new(), "main")
var rifts: TimeRifts = Part.of(self, TimeRifts.new(), "main")
var avatars: PeerAvatars = Part.of(self, PeerAvatars.new(), "main")
var saver: WorldSaver = Part.of(self, WorldSaver.new(), "main")
var hazards: Hazards = Part.of(self, Hazards.new(), "main")

## The world that is up right now; null on the title screen.
static var here: Main = null
## False until the save is fully back in place. Nothing ticks and
## nothing writes to disk before that: a half-loaded world is not a save.
var world_up := false

func _enter_tree() -> void:
	here = self

func _exit_tree() -> void:
	if here == self:
		here = null

var _player: Player
var _rocket: Rocket
var _hud: HUD
var _rocket_hud: RocketHUD

## Deep space, well clear of Home's well: no gravity, no horizon, perfect
## line of sight to everything.
## Out past the shader system, high above the plane and further out
## than anything else: the front edge of the universe, where there is
## nothing left between the array and everywhere else.
const NEXUS_POS := Vector3(600.0, 9200.0, -33000.0)

var _last_soi: String = ""
var _dens: float = 1.0   # spawn-density multiplier (bscale worlds)

## The icosahedron apartment colonies bore into the BIGGEST shader
## planets. One mouth each; the tunnels do the rest.
var COLONY_DIRS := {
	"Wireframe": Vector3(0.5, 0.6, -0.62).normalized(),
	"Datamosh": Vector3(0.7, -0.5, 0.5).normalized(),
	# Pixel's dir is EXACTLY a sphere-mesh quad center: the 4.8m cut takes
	# that quad's two triangles and nothing else -- a clean square-ish
	# hole barely bigger than the shaft, very Pixel
	"Pixel": Vector3(-0.5646, 0.5163, 0.6439).normalized(),
}

# roll of the whole colony around its mouth axis, degrees -- used to
# line the square entrance up with the planet-mesh facets it cuts
var COLONY_ROLLS := {"Pixel": 59.5}

# the Mainframe facility's mouth (same porthole kit as colonies/mines)
var MAINFRAME_DIR := Vector3(0.35, 0.75, 0.56).normalized()

func _n(base: int) -> int:
	return maxi(1, int(round(float(base) * _dens)))

const C4_POS := Vector3(9000, 6000, -9000)
var _c4: Connect4
var _c4_zone: bool = false
var _load_bar: ProgressBar = null
var _load_lbl: Label = null
var _load_layer: CanvasLayer = null

func _load_set(f: float, txt: String) -> void:
	if _load_bar != null:
		_load_bar.value = f * 100.0
		_load_lbl.text = txt
	await get_tree().process_frame
	await get_tree().process_frame

func _ready() -> void:
	# LOADING SCREEN first: the world build is heavy and the bar below
	# is real -- each phase reports as it finishes
	_load_layer = CanvasLayer.new()
	_load_layer.layer = 99
	add_child(_load_layer)
	var ldim := ColorRect.new()
	ldim.color = Color("#05070c")
	ldim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_layer.add_child(ldim)
	var lbox := VBoxContainer.new()
	lbox.set_anchors_preset(Control.PRESET_CENTER)
	lbox.custom_minimum_size = Vector2(480, 120)
	lbox.position = Vector2(-240, -60)
	lbox.add_theme_constant_override("separation", 14)
	_load_layer.add_child(lbox)
	var lt := Label.new()
	lt.text = "LOADING WORLD"
	lt.add_theme_font_size_override("font_size", 30)
	lt.modulate = Color("#ffb000")
	lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbox.add_child(lt)
	_load_bar = ProgressBar.new()
	_load_bar.custom_minimum_size = Vector2(480, 26)
	_load_bar.show_percentage = false
	lbox.add_child(_load_bar)
	_load_lbl = Label.new()
	_load_lbl.text = ""
	_load_lbl.add_theme_font_size_override("font_size", 15)
	_load_lbl.modulate = Color(1, 1, 1, 0.65)
	_load_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbox.add_child(_load_lbl)
	_boot()

## The Milky Way, playing for real. Everything the original galaxy owns
## -- the god, the temples, the rifts, the colonies, the invasion --
## hangs off this. Sloom has none of it and the tutorial has none of it,
## and both used to build it anyway against bodies that do not exist.
func _home_sky() -> bool:
	return Game.galaxy == "milky" and not Game.tutorial_session

func _boot() -> void:
	Save.live = false
	Game.begin_run()   # before anything is built: the last world's spawn must not be here
	randomize()
	Engine.time_scale = 1.0
	get_window().grab_focus()
	# WHICH SKY THIS SLOT IS UNDER. Read straight off the save, because
	# every body is built long before Save.apply_progress() runs -- by
	# the time the rest of the run is restored the universe has to have
	# been the right one since the first frame.
	Game.galaxy = "milky" if Game.tutorial_session else Save.saved_galaxy()
	# CTD_GALAXY=sloom boots straight into the other sky without the
	# trip out to the station. Test rigs only -- nothing sets it in a
	# real run, and the jump remains the only way there in the game.
	if OS.get_environment("CTD_GALAXY") != "" and not Game.tutorial_session:
		Game.galaxy = OS.get_environment("CTD_GALAXY")
	Universe.enter_galaxy(Game.galaxy)
	Game.galaxy = Universe.galaxy   # a name it does not know falls back
	# per-slot run settings: world scale + hardcore
	Universe.apply_scale(float(Save.character.get("wscale", 1.0)))
	Game.hardcore = bool(Save.character.get("hardcore", false))
	if Game.tutorial_session:
		Universe.enter_tutorial_universe()
	# opt-in loot/object density that keeps up with giant worlds
	if bool(Save.character.get("bscale", false)):
		_dens = Universe.world_scale
	await _load_set(0.02, "environment")
	sky._setup_environment()
	sky._setup_light()
	props._crater_spots.clear()
	# Eughe's continents register themselves as they are built, so the
	# thing that moves them has to be standing before the body loop is.
	if Game.galaxy == "sloom":
		planets._eughe = Eughe.new()
		add_child(planets._eughe)
	var bnum := 0
	for b in Universe.bodies:
		planets._build_body(b)
		bnum += 1
		if bnum % 4 == 0:
			await _load_set(0.02 + 0.42 * float(bnum)
				/ float(Universe.bodies.size()),
				"planets: %s" % str(b.name))
	edge._build_boundary()
	# THE NEXUS stands in every sky. It used to be built as a footnote
	# to Euclid's pyramid, which meant the one galaxy that has nothing
	# else in it also had no station to arrive on.
	_build_nexus()
	await _load_set(0.46, "life support")
	if _home_sky():
		events._spawn_invaders()
	_spawn_player_and_rocket()

	if _home_sky():
		Zones.build_shadow_temple(self, Universe.make_flat_body(Zones.SHADOW_POS))
		rifts._spawn_rifts()
		_c4 = Connect4.new()
		_c4.add_to_group("connect4")
		add_child(_c4)
		_c4.global_position = C4_POS

	await _load_set(0.52, "temples and anomalies")
	if _home_sky():
		add_child(NoodleWatcher.new())   # the god is ALWAYS watching
	if Game.galaxy == "milky":
		add_child(DatamoshStudio.new())  # the DATAMOSH station: hole, mast, studio
	if Game.galaxy == "sloom":
		await _load_set(0.6, "Eughe")
		planets._build_eughe()
	if _home_sky():
		# icosahedron apartment colonies inside the big shader planets
		for cname in COLONY_DIRS:
			var cb = Universe.body_named(str(cname))
			if cb != null:
				await _load_set(0.56 + 0.05 * float(["Wireframe", "Datamosh",
					"Pixel"].find(str(cname))), "colony: %s" % str(cname))
				var col9 := IcosaColony.new()
				add_child(col9)
				col9.build(cb, COLONY_DIRS[cname],
					float(COLONY_ROLLS.get(cname, 0.0)))
		# the Mainframe facility: dude-built, automated, nobody home
		var mfb = Universe.body_named("Big Computer")
		if mfb != null:
			await _load_set(0.72, "BIG COMPUTER facility")
			var mfc := MainframeComplex.new()
			add_child(mfc)
			mfc.build(mfb, MAINFRAME_DIR)
	# the EARTH monolith: link 1. Buried until Harold's stone is fed;
	# already risen on saves past that point.
	var eb9 = Universe.body_named("Earth")
	if eb9 != null and not Game.tutorial_session:
		monuments._earth_monolith = Monolith.new()
		add_child(monuments._earth_monolith)
		monuments._earth_monolith.stage = 1
		monuments._earth_monolith.risen = Game.monolith_stage >= 1
		monuments._build_monument(eb9, Vector3(0.3, 0.8, -0.52).normalized(),
			monuments._earth_monolith)
		if not monuments._earth_monolith.risen:
			monuments._earth_monolith._root.global_position = \
				(eb9.center as Vector3) + monuments._earth_monolith.dir \
				* (float(eb9.radius) - Monolith.RISE_DEPTH)
	# THE REST OF THE CHAIN: every remaining stele EXISTS on its planet
	# now -- identical monuments, buried until their turn. There is no
	# way to get their tetrahedra yet; the crowns wear placeholders.
	var chain_dirs := {
		"Euclid": Vector3(0.9, 0.1, 0.42),
		"Undros": Vector3(0.3, 0.8, 0.5),
		"Mars": Vector3(0.2, 0.75, -0.6),
		"Wobble": Vector3(-0.5, 0.6, 0.6),
		"Crystalia": Vector3(0.6, 0.5, -0.6),
		"Requiem": Vector3(0, 1, 0),
	}
	for st9 in range(2, 8):
		var pname9: String = Game.MONO_PLANETS[st9]
		var pb9 = Universe.body_named(pname9)
		if pb9 == null or not chain_dirs.has(pname9):
			continue
		var mono9 := Monolith.new()
		add_child(mono9)
		mono9.stage = st9
		mono9.risen = Game.monolith_stage >= st9
		monuments._build_monument(pb9, (chain_dirs[pname9] as Vector3).normalized(),
			mono9)
		mono9.add_to_group("chain_stele")
		if not mono9.risen:
			mono9._root.global_position = (pb9.center as Vector3) \
				+ mono9.dir * (float(pb9.radius) - Monolith.RISE_DEPTH)
	# TIN 618 hums across space: you hear it long before you see it,
	# and well past Harold's orbit distance
	var bhb2 = Universe.body_named("TIN 618")
	if bhb2 != null:
		var bhum := AudioStreamPlayer3D.new()
		bhum.stream = RadioLib.bh_presence()   # deeper, godlier than the broadcast
		bhum.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		bhum.unit_size = 2600.0
		bhum.max_distance = 30000.0
		bhum.max_db = 0.0
		bhum.volume_db = -4.5
		add_child(bhum)
		bhum.global_position = bhb2.center
		bhum.play()

	# BACKGROUND MUSIC: the user's own tracks (res://assets/music) drift in and
	# out while you're out in the world -- a soundtrack, not a station
	if RadioLib.custom_count() > 0:
		soundtrack._bgm = AudioStreamPlayer.new()
		soundtrack._bgm.volume_db = -8.0
		add_child(soundtrack._bgm)
		soundtrack._bgm_gap = randf_range(20.0, 60.0)   # the FIRST song finds you quickly

	await _load_set(0.9, "interface")
	_tree_ref = get_tree()
	if not _tree_ref.root.tree_exiting.is_connected(_drop_static_caches):
		_tree_ref.root.tree_exiting.connect(_drop_static_caches)
	_hud = HUD.new()
	add_child(_hud)
	add_child(InventoryUI.new())
	add_child(CalendarUI.new())
	add_child(ChatUI.new())
	add_child(HumanFaceEditor.new())   # F9: dev face editor
	Net.pos_update.connect(avatars._on_net_pos)
	Net.peer_left.connect(avatars._on_net_left)
	Net.peer_identity.connect(avatars._on_net_identity)
	Net.peer_punch.connect(avatars._on_net_punch)
	# session over = every avatar (and its hitboxes) leaves with it
	Net.session_changed.connect(func() -> void:
		if not Net.active:
			for id in avatars._remote_avatars.keys():
				if is_instance_valid(avatars._remote_avatars[id]["root"]):
					avatars._remote_avatars[id]["root"].queue_free()
			avatars._remote_avatars.clear())
	add_child(StorageUI.new())
	add_child(MachineUI.new())
	add_child(MapUI.new())
	add_child(TerminalUI.new())
	add_child(TraderUI.new())
	add_child(CodeUI.new())
	add_child(PiQuizUI.new())
	add_child(TeleportUI.new())
	add_child(LocatorUI.new())
	add_child(PauseMenu.new())
	add_child(StatsOverlay.new())
	_rocket_hud = RocketHUD.new()
	add_child(_rocket_hud)
	_rocket_hud.set_rocket(_rocket)

	await _load_set(0.95, "restoring your world")
	Game.reset()
	Save.apply_progress()   # restore this slot's run (no-op on a fresh slot)
	# the monolith chain state arrives AFTER the world built: snap the
	# steles and repaint the tracker triangles to match the save
	monuments._monolith_snap()
	# deterministic world-gen: same save, same Earth, every single time
	seed(Game.world_seed)
	if OS.get_environment("CTD_TEST") != "" or OS.get_environment("CTD_LOAD") != "" \
			or OS.get_environment("CTD_QUIET") != "":
		Part.of(self, load("res://tests/probes.gd").new(), "main").run()
	if OS.get_environment("CTD_QUIET") != "":
		Save.ephemeral = true   # test rigs NEVER touch real saves again
	# the interactive tutorial lives ONLY in the dedicated tutorial world
	if Game.tutorial_session and OS.get_environment("CTD_TEST") == "" \
			and OS.get_environment("CTD_NET") == "":
		if Game.tutorial_mode == "reactor":
			add_child(ReactorTutorial.new())
		elif Game.tutorial_mode == "advanced":
			add_child(AdvancedTutorial.new())
		else:
			add_child(Tutorial.new())
	# headless LAN test rig: CTD_NET=host opens this world to LAN (ephemeral)
	if OS.get_environment("CTD_NET") == "host":
		Save.ephemeral = true   # never touch real slots from a test run
		var cfg := Game.host_cfg.duplicate()
		cfg["port"] = 25999   # off the real port so tests never collide
		print("NETTEST host: ", Net.host(cfg))
	# housing raises the carrying capacity: every human home is +1
	var homes := 0
	for hn0 in get_tree().get_nodes_in_group("house"):
		if hn0 is House and hn0.human_home:
			homes += 1
	Game.earth_pop_target = get_tree().get_nodes_in_group("earth_human").size() + homes
	randomize()   # world built: gameplay dice go back to being dice
	if _player:
		_player.restore_jet()   # jetpack comes back ON if you left it on
	if Game.door_open:
		temple.open_temple_door()   # temple stays open across sessions
	saver.restore_world()          # your machines, chests, wires: still there
	sky._lod_sweep()
	await _load_set(1.0, "done")
	if _load_layer != null:
		_load_layer.queue_free()
		_load_layer = null
		_load_bar = null
		_load_lbl = null
		# NOW the window is real: take the mouse
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if Save.had_pet() and _player:
		# your buddy waited for you -- the SAME buddy (genome restored)
		var pet := Animal.new()
		pet.setup(Universe.nearest(_player.global_position), false, false, Save.pet_genome())
		add_child(pet)
		pet.global_position = _player.global_position + Vector3(2, 1, 0)
		pet.tame()
		pet.staying = Save.pet_stay()
	# Come back exactly where you left -- gravity zone included, so
	# interior respawns behave. (And yes: still trapped in TIN 618.)
	var sp = Save.saved_pos()
	if sp != null and _player:
		_player.global_position = sp
		# RESCUE: saved inside a pocket interior that no longer contains
		# that spot (a secret wing that moved, a demolished room) --
		# instead of waking sealed in the void, wake at the nearest
		# house door, or failing that at spawn
		if Game.zone == "flat":
			var best9 := 1.0e18
			var host9: Node = null
			for hn9 in get_tree().get_nodes_in_group("house"):
				if hn9 is House:
					var d9: float = sp.distance_to((hn9 as House).room_center())
					if d9 < best9:
						best9 = d9
						host9 = hn9
			if host9 == null or best9 > 60.0:
				if host9 != null and best9 < 220.0:
					_player.global_position = (host9 as House).interior_spawn()
				else:
					Game.zone = ""
					_player.global_position = Game.spawn_pos \
						+ Game.spawn_up * 1.5
		if Save.was_in_rocket():
			var rk := Rocket.new()
			rk.mk2 = Save.was_mk2()   # a 2.0 comes back AS a 2.0
			# without this meta the rocket would never save again once parked
			rk.set_meta("placed_id", "rocket2" if rk.mk2 else "rocket")
			add_child(rk)
			rk.global_position = sp
			rk.hyperdrive = Save.was_hyper()
			rk.board(_player)
			# the TRAJECTORY survives the rejoin: same velocity, same
			# orbit, same arc you logged out on
			rk.vel = Save.rocket_vel()
			rk.hyper_charge = Save.hyper_charge()
			rk.nuclear = Save.was_nuclear()
			rk.edge_won = Save.edge_won()
	world_up = true
	Save.live = true

func _unhandled_key_input(event: InputEvent) -> void:
	# R on the death screen, as a single press: the per-frame poll alone
	# missed it if the frame it landed on was busy
	if Game.dead and event is InputEventKey and event.pressed \
			and not event.echo and event.keycode == KEY_R:
		_do_respawn()
		return
	# F1: toggle clean-screenshot mode -- HUD and hand vanish, F1 again
	# brings them back
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_F1:
		Game.hud_hidden = not Game.hud_hidden
		if _hud:
			_hud.visible = not Game.hud_hidden
		var pl9 = get_tree().get_first_node_in_group("player")
		if pl9 != null and pl9._hand:
			pl9._hand.visible = pl9._view_mode == 0 and not Game.hud_hidden
	# F12: screenshot into user://screenshots, timestamped
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_F12:
		DirAccess.make_dir_recursive_absolute("user://screenshots")
		var img := get_viewport().get_texture().get_image()
		var fn := "user://screenshots/shot_%s.png" % \
			Time.get_datetime_string_from_system().replace(":", "-")
		img.save_png(fn)
		Sfx.play("click", -20.0)
		print("screenshot: ", ProjectSettings.globalize_path(fn))

func _process(delta: float) -> void:
	if not world_up:
		return
	var pos := _active_pos()
	soundtrack._update_bgm(delta)
	mines._regen_crates(delta)
	mines._regen_ore(delta)
	avatars._animate_avatars(delta)
	events.tick(delta)
	saver.tick(delta)
	rifts.tick(delta, pos)
	_tick_connect4(pos)
	_tick_influence(pos)
	edge.tick(delta, pos)
	sky_show.tick(pos)
	sky.tick(delta, pos)
	hazards.tick(delta, pos)
	temple.tick(delta)
	if Game.dead and Input.is_key_pressed(KEY_R):
		_do_respawn()

func _tick_connect4(pos: Vector3) -> void:
	# --- the Connect 4 island has no gravity. it's deep space. obviously. ---
	if Game.mode == Game.Mode.ON_FOOT:
		var c4d := pos.distance_to(C4_POS)
		if not _c4_zone and Game.zone == "" and c4d < 120.0:
			Game.zone = "zero"
			_c4_zone = true
		elif _c4_zone and c4d > 140.0:
			Game.zone = ""
			_c4_zone = false

func _tick_influence(pos: Vector3) -> void:
	# sphere-of-influence change notice (KSP-style) -- suppressed in
	# pocket dimensions: walking into your living room is not a
	# gravitational event
	if Game.zone != "" or pos.length() > Universe.BOUNDARY:
		_last_soi = ""
	else:
		var soi := Universe.nearest(pos).name
		if soi != _last_soi:
			if _last_soi != "" and _hud:
				_hud.flash("Leaving %s SOI  →  entering %s SOI" % [_last_soi, soi])
			_last_soi = soi

## R on the death screen, whether it arrives as a held key or a single
## press -- the poll alone missed it if the frame it landed on was busy.
func _do_respawn() -> void:
	if not Game.dead:
		return
	if true:
		Engine.time_scale = 1.0
		if Game.permadead:
			get_tree().change_scene_to_file("res://scenes/title.tscn")
		else:
			# death sends you HOME (or to your chosen beacon) -- never
			# back to the spot that just killed you. IN PLACE now: the
			# world is already built and unchanged, so there is nothing
			# to reload and no loading screen to sit through -- save,
			# reset, restore, teleport, done.
			Game.zone = ""
			if saver._world_load_ok:
				Save.set_world(saver.collect_world())
			Save.set_player_pos(Game.spawn_pos + Game.spawn_up * 1.5, false, false)
			Save.save_progress()
			Game.reset()
			Save.apply_progress()
			monuments._monolith_snap()
			if _player != null and is_instance_valid(_player):
				_player.respawn_at(Game.spawn_pos + Game.spawn_up * 1.5,
					Game.spawn_up)
				_player.restore_jet()
			# dying freed the cursor; being alive takes it back. Without
			# this the camera would not turn after a respawn and the run
			# felt stuck behind a menu that was not there.
			var ui_up := false
			for ui in get_tree().get_nodes_in_group("closable_ui"):
				if ui.visible:
					ui_up = true
					break
			if not ui_up:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

var _refocus_capture := false

## STATIC CACHES HOLD RENDER RESOURCES PAST TEARDOWN, which is the wall
## of "leaked at exit" warnings. Dropping them used to be wired only to
## the window's close button, so every other way out of the game -- a
## headless run ending, quit() from a menu, a test rig hitting its frame
## limit -- still leaked and still warned. It is hung off the root's
## tree_exiting now, which fires on all of them and never on an ordinary
## scene change.
var _tree_ref: SceneTree = null

## A player that has played anything still holds its playback when the
## game closes, finished or not, and Godot reports it as a leak unless it
## is stopped and the mixer gets ~100 ms to let go of it.
func _hush_audio(root: Node) -> void:
	var any := false
	for cls in ["AudioStreamPlayer", "AudioStreamPlayer2D", "AudioStreamPlayer3D"]:
		for n in root.find_children("*", cls, true, false):
			if n.has_stream_playback():
				n.stop()
				any = true
	if any:
		OS.delay_msec(150)

func _drop_static_caches() -> void:
	Background.close()
	Surfaces.shutdown()
	Eughe.shutdown()   # the slime shader is held statically too
	HouseWindows.parking = null
	# by the time the root is exiting this node may already be out of
	# the tree, so get_tree() is null -- the reference is kept from when
	# the signal was hooked up
	if _tree_ref != null:
		IconLib.shutdown(_tree_ref)
		_hush_audio(_tree_ref.root)
	Human._prism_mat = null
	ShaderLib._fx_shader = null
	RadioLib._music_cache.clear()
	RadioLib._static_wav = null
	RadioLib._eerie_wav = null
	RadioLib._rick_wav = null
	RadioLib._varn_wav = null
	RadioLib._bh_presence_wav = null
	RadioLib._ice_wav = null
	RadioLib._custom.clear()
	RadioLib._custom_loaded = false
	EarthHuman._faces.clear()   # face textures held past teardown

func _notification(what: int) -> void:
	# window loses focus (alt-tab, click away): free the mouse so it is
	# never stuck in a windowed game; recapture on the way back in
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_refocus_capture = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		if _refocus_capture:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if _refocus_capture:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			_refocus_capture = false
		# focused game belongs on TOP -- no file explorer floating over it
		DisplayServer.window_move_to_foreground()
	# window closed mid-run: save the exact position on the way out
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Game.quitting = true   # cooked audio mid-flight must NOT land in
		# freed nodes -- that was the heap-corruption abort on exit
		_drop_static_caches()
		saver.save_now()

func _piloted_rocket() -> Rocket:
	for r in get_tree().get_nodes_in_group("rocket"):
		if r is Rocket and r.piloted:
			return r
	return null

func _active_node() -> Node:
	if Game.mode == Game.Mode.IN_ROCKET:
		# the FLOWN ship, not whichever parked hull joined the group first
		for r in get_tree().get_nodes_in_group("rocket"):
			if r is Rocket and r.piloted:
				return r
	var g := "rocket" if Game.mode == Game.Mode.IN_ROCKET else "player"
	return get_tree().get_first_node_in_group(g)

func _active_pos() -> Vector3:
	var n := _active_node()
	return n.global_position if n else Vector3.ZERO

# ------------------------------------------------------------- universe

## F3: dress every live hitbox in translucent green so collision truth
## is visible (blast radii draw themselves at detonation)
func set_hitbox_debug(on: bool) -> void:
	for n9 in get_tree().get_nodes_in_group("hb_dbg"):
		if is_instance_valid(n9):
			n9.queue_free()
	if not on:
		return
	var seen9 := {}
	# NOT the player: your camera lives inside your own capsule, and
	# painting it green paints the whole screen green
	for g9 in ["enemy", "stalker", "big_stalker", "animal", "machine",
			"waypoint"]:
		for b9 in get_tree().get_nodes_in_group(g9):
			if seen9.has(b9):
				continue
			seen9[b9] = true
			_hb_paint(b9)

func _hb_paint(root: Node) -> void:
	var stack9: Array = [root]
	while not stack9.is_empty():
		var n9: Node = stack9.pop_back()
		for c9 in n9.get_children():
			stack9.append(c9)
		if n9 is CollisionShape3D and (n9 as CollisionShape3D).shape != null:
			var sh9: Shape3D = (n9 as CollisionShape3D).shape
			var mi9 := MeshInstance3D.new()
			if sh9 is BoxShape3D:
				mi9.mesh = Surfaces.box_mesh((sh9 as BoxShape3D).size)
			elif sh9 is SphereShape3D:
				var sm9 := SphereMesh.new()
				sm9.radius = (sh9 as SphereShape3D).radius
				sm9.height = sm9.radius * 2.0
				mi9.mesh = sm9
			elif sh9 is CapsuleShape3D:
				var cm9 := CapsuleMesh.new()
				cm9.radius = (sh9 as CapsuleShape3D).radius
				cm9.height = (sh9 as CapsuleShape3D).height
				mi9.mesh = cm9
			elif sh9 is CylinderShape3D:
				var cy9 := CylinderMesh.new()
				cy9.top_radius = (sh9 as CylinderShape3D).radius
				cy9.bottom_radius = cy9.top_radius
				cy9.height = (sh9 as CylinderShape3D).height
				mi9.mesh = cy9
			else:
				continue
			var hm9 := StandardMaterial3D.new()
			hm9.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			hm9.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			hm9.albedo_color = Color(0.2, 1.0, 0.4, 0.22)
			hm9.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi9.material_override = hm9
			mi9.add_to_group("hb_dbg")
			n9.add_child(mi9)

## Chat lines float over heads, human-bubble style.
func show_chat_bubble(pname: String, text: String) -> void:
	var target: Node3D = null
	if pname == Net.my_name():
		target = _player
	else:
		for id in Net.player_names:
			if str(Net.player_names[id]) == pname and avatars._remote_avatars.has(id):
				target = avatars._remote_avatars[id]["root"]
				break
	if target == null or not is_instance_valid(target):
		return
	# older bubbles climb out of the way -- chat again and the new line
	# slides in underneath instead of stacking on top of the old one
	for c9 in target.get_children():
		if c9 is Node3D and c9.has_meta("chat_bub"):
			(c9 as Node3D).position.y += 0.62
	var root9 := Node3D.new()
	root9.set_meta("chat_bub", true)
	target.add_child(root9)
	root9.position = Vector3(0, 3.0, 0)
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = 30
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.render_priority = 10
	lbl.outline_size = 8
	lbl.width = 460
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root9.add_child(lbl)
	# the CARD behind the words, human-bubble style
	var bg9 := MeshInstance3D.new()
	var bgm9 := QuadMesh.new()
	var lines9 := 1 + int(text.length() / 34)
	bgm9.size = Vector2(clampf(0.5 + float(text.length()) * 0.055, 0.9, 3.3),
		0.26 + float(lines9) * 0.24)
	bg9.mesh = bgm9
	var bmat9 := ShaderMaterial.new()
	var bsh9 := Shader.new()
	bsh9.code = EarthHuman.BUBBLE_SHADER
	bmat9.shader = bsh9
	bmat9.set_shader_parameter("alpha", 0.85)
	bmat9.render_priority = 9
	bg9.material_override = bmat9
	bg9.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bg9.extra_cull_margin = 6.0
	root9.add_child(bg9)
	var tw := root9.create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.8)
	tw.parallel().tween_method(func(v: float) -> void:
		bmat9.set_shader_parameter("alpha", v), 0.85, 0.0, 0.8)
	tw.tween_callback(root9.queue_free)

## THE NEXUS: parked far enough from every planet that gravity out there
## is effectively nothing, which is exactly why the array works so well.
func _build_nexus() -> void:
	if get_tree().get_first_node_in_group("nexus") != null:
		return
	var nx := NexusStation.new()
	nx.variant = Game.galaxy   # Sloom's is a different station, and looks it
	add_child(nx)
	nx.global_position = NEXUS_POS
	# a lamp so it is findable from a long way out
	var beacon := OmniLight3D.new()
	beacon.light_color = nx.accent()
	beacon.light_energy = 6.0
	beacon.omni_range = 400.0
	nx.add_child(beacon)
	beacon.position = Vector3(0, 12.0, 0)
	# THE JUMP. A console standing right where a visitor arrives, on the
	# dock, because it is the only door between the two skies there is
	# and it should be the first thing you see.
	var jmp := GalaxyJump.new()
	jmp.accent = nx.accent()
	add_child(jmp)
	# standing ON the deck plate, facing the hatch you arrive on
	var dtop := NEXUS_POS + Vector3(0, nx.deck_top(), 0)
	jmp.global_position = dtop + Vector3(2.4, 0, 0)
	jmp.look_at(dtop, Vector3.UP)

## The rocket appears next to you the moment you own one (bought in shop).
func _spawn_bought_rocket() -> void:
	if not Inventory.has_rocket or (_rocket and is_instance_valid(_rocket)):
		return
	if Game.mode != Game.Mode.ON_FOOT or not _player:
		return
	var up := (_player.global_position - Universe.nearest(_player.global_position).center).normalized()
	_rocket = Rocket.new()
	add_child(_rocket)
	var side := _player.global_transform.basis.x
	_rocket.global_transform = Transform3D(_basis_from_up(up), _player.global_position + side * 5.0 + up * 1.5)
	if _rocket_hud:
		_rocket_hud.set_rocket(_rocket)

## A bought Spawn Beacon drops at the player and becomes the active spawn.
func _place_spawn_beacon() -> void:
	if not Inventory.want_spawn_beacon or Game.mode != Game.Mode.ON_FOOT or not _player:
		return
	Inventory.want_spawn_beacon = false
	var up := (_player.global_position - Universe.nearest(_player.global_position).center).normalized()
	var bcn := SpawnBeacon.new()
	add_child(bcn)
	bcn.global_transform = Transform3D(_basis_from_up(up), _player.global_position - up * 1.0)
	bcn.activate_spawn()

func _spawn_player_and_rocket() -> void:
	var home := Universe.body_named("Tutoria") if Game.tutorial_session \
		else Universe.body_named("Home")
	_player = Player.new()
	add_child(_player)
	if home == null:
		# ANOTHER GALAXY. There is no Home out here and there is no
		# starter anything -- you arrived on the station under your own
		# power, and the save puts you back exactly where you stood.
		_player.global_position = NEXUS_POS + Vector3(0, -31.0, 0)
		if not Game.has_saved_spawn:
			Game.set_spawn(_player.global_position, Vector3.UP)
		return
	_player.global_position = home.center + Vector3.UP * (home.radius + 2.0)
	if not Game.has_saved_spawn:   # a save may carry a beacon spawn already
		Game.set_spawn(_player.global_position, Vector3.UP)

	# No pre-placed rocket. It appears only once you BUY it (see _process).

	# a starter ATM near spawn -- except in REACTOR SCHOOL, where a
	# mystery money box next to the lesson reads as reactor equipment
	if not (Game.tutorial_session and Game.tutorial_mode == "reactor"):
		var atm := ATM.new()
		add_child(atm)
		var adir := Vector3(-0.15, 1.0, 0.12).normalized()
		atm.global_transform = Transform3D(_basis_from_up(adir), home.center + adir * home.radius)

func _surface_dir() -> Vector3:
	return Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()

## Give a decorative mesh a real body: StaticBody3D + shape riding the
## mesh's transform, so Harold's geology is climbable, not a hologram.
func _rockify(mi: MeshInstance3D, shape: Shape3D) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	sb.add_child(cs)
	mi.add_child(sb)

## A seeded random surface direction (deterministic geology).
func _h_dir(r: RandomNumberGenerator) -> Vector3:
	var v := Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.05 else Vector3.UP

func _basis_from_up(up: Vector3) -> Basis:
	var t := Vector3(0, 1, 0)
	if absf(up.dot(t)) > 0.99:
		t = Vector3(1, 0, 0)
	var x := t.cross(up).normalized()
	var z := x.cross(up).normalized()
	return Basis(x, up, z).orthonormalized()
