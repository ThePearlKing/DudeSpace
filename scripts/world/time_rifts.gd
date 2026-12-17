class_name TimeRifts
extends WorldPart
## The invisible rifts and the minute-by-minute past they send you to.

var main: Main

var _snap_t: float = 0.0   # first snapshot IMMEDIATELY, then one per minute
var _rifts: Array = []                 # rift positions
var _rift_cd: float = 0.0
var _rift_prev: Vector3 = Vector3.ZERO

func _spawn_rifts() -> void:
	# OFF the main travel lanes -- you should find these, not trip on them.
	_rifts = [
		Vector3(1500, 2400, -1800), Vector3(-2800, -2200, 3400),
		Vector3(5200, 3800, -5600), Vector3(-6500, 1500, -7000),
	]
	# INVISIBLE space-warp: a big bubble that bends whatever is behind it.
	# No rim, no glow. You spot it by the stars smearing. Good luck.
	var wsh := Shader.new()
	wsh.code = """
shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
void fragment() {
	vec3 nv = normalize(NORMAL);
	float edge = 1.0 - abs(dot(nv, normalize(-VERTEX)));
	vec2 off = nv.xy * 0.10 * (0.35 + edge) + vec2(sin(TIME * 0.7 + VERTEX.y * 0.2), cos(TIME * 0.5 + VERTEX.x * 0.2)) * 0.012;
	ALBEDO = texture(screen_tex, clamp(SCREEN_UV + off, vec2(0.001), vec2(0.999))).rgb;
}
"""
	for r in _rifts:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 28.0
		sm.height = 56.0
		sm.radial_segments = 48
		sm.rings = 32
		mi.mesh = sm
		var wmat := ShaderMaterial.new()
		wmat.shader = wsh
		mi.material_override = wmat
		main.add_child(mi)
		mi.global_position = r

func _make_snapshot(pos: Vector3) -> Dictionary:
	return {
		"t": Game.playtime,
		"pos": [pos.x, pos.y, pos.z],
		"coins": Inventory.coins,
		"health": Game.health,
		"wrath": Game.wrath,
		"score": Game.score,
		"fuel": Inventory.fuel,
		"jet": Inventory.jet_fuel,
		"hotbar": Inventory.hotbar.duplicate(true),
		"backpack": Inventory.backpack_store.duplicate(true),
	}

func _enter_rift() -> void:
	if Save.snaps.is_empty():
		_rift_cd = 5.0
		if main._hud:
			main._hud.flash("the rift has no past to return you to yet")
		return
	_rift_cd = 20.0
	# 5 minutes back if we have it, else the oldest we know
	var chosen: Dictionary = Save.snaps[0]
	for s in Save.snaps:
		if float(s["t"]) <= Game.playtime - 300.0:
			chosen = s
	var p = chosen["pos"]
	var target := Vector3(float(p[0]), float(p[1]), float(p[2]))
	Inventory.coins = int(chosen["coins"])
	Game.health = float(chosen["health"])
	Game.wrath = float(chosen["wrath"])
	Game.score = int(chosen["score"])
	Inventory.fuel = float(chosen["fuel"])
	Inventory.jet_fuel = float(chosen["jet"])
	var hb = chosen["hotbar"]
	if hb is Array and hb.size() == 5:
		Inventory.hotbar = Save.parse_slots(hb, 5)
	var bp = chosen.get("backpack", [])
	if bp is Array and not bp.is_empty():
		Inventory.backpack_store = Save.parse_slots(bp, 20)
	Save.snaps.clear()   # the past resets; rifting again won't take you far
	var node := main._active_node()
	if node is Rocket:
		node.global_position = target
		node.vel = Vector3.ZERO
	if main._player:
		main._player.global_position = target
		main._player.velocity = Vector3.ZERO
	Sfx.play("warp", -2.0)
	if main._hud:
		main._hud.flash("the rift takes you. this already happened.")
	Inventory.changed.emit()
	Game.changed.emit()

# --------------------------------------------------------------- helpers

## Remember this minute, and notice anybody flying through a bubble.
func tick(delta: float, pos: Vector3) -> void:
	# --- time-rift snapshots: one per minute, keep the last 6 ---
	_snap_t -= delta
	if _snap_t <= 0.0 and not Game.dead:
		_snap_t = 60.0
		Save.snaps.append(_make_snapshot(pos))
		while Save.snaps.size() > 6:
			Save.snaps.pop_front()

	# --- rifts: warped patches of space; fly through -> 5 min into the past.
	# SWEPT check: even a 10x-timewarp rocket crossing the bubble between
	# two frames still counts. No tunneling through time holes. ---
	_rift_cd = maxf(0.0, _rift_cd - delta)
	if _rift_cd <= 0.0 and not Game.dead:
		for r in _rifts:
			var seg := pos - _rift_prev
			var t2 := 0.0
			if seg.length_squared() > 0.0001:
				t2 = clampf((r - _rift_prev).dot(seg) / seg.length_squared(), 0.0, 1.0)
			var closest := _rift_prev + seg * t2
			if closest.distance_to(r) < 28.0:
				_enter_rift()
				break
	_rift_prev = pos
