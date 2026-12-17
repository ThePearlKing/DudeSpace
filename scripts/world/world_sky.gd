class_name WorldSky
extends WorldPart
## Environment, sunlight, the underwater filter and planet LOD.

var main: Main

## Windowed: hover a camera over the Pixel colony mouth and screenshot
## straight down -- checks the mesh-cut opening actually clears the
var _uw_layer: CanvasLayer = null

var _ocean_mats: Array = []
var _env_ref: Environment = null

## -------------------------------------------------- PLANET LOD
## Far planets do not deserve per-pixel noise shaders: past ~30 radii
## the detailed material swaps for a FLAT color. Only what is close is
## expensive (and the noodle god is never a planet).
var _plod: Array = []

var _plod_t := 0.0

## fullscreen ocean effect: screen-space wave distortion + blue fog,
## the aquarium treatment applied to your whole eyeball
func _set_underwater(on: bool) -> void:
	Game.underwater = on
	for om in _ocean_mats:
		(om as ShaderMaterial).set_shader_parameter("submerged",
			1.0 if on else 0.0)
	if on and _uw_layer == null:
		_uw_layer = CanvasLayer.new()
		_uw_layer.layer = 20
		main.add_child(_uw_layer)
		var rect := ColorRect.new()
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh9 := Shader.new()
		sh9.code = """
shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
void fragment(){
	float t = TIME;
	vec2 w = vec2(sin(t * 1.3 + SCREEN_UV.y * 26.0 + SCREEN_UV.x * 9.0),
		cos(t * 1.0 + SCREEN_UV.x * 22.0)) * 0.008;
	vec3 bg = texture(scr, clamp(SCREEN_UV + w, vec2(0.001), vec2(0.999))).rgb;
	vec3 fogc = vec3(0.07, 0.28, 0.52);
	float shimmer = 0.04 * sin(t * 2.0 + SCREEN_UV.y * 50.0);
	COLOR = vec4(mix(bg, fogc, 0.38) + shimmer * fogc, 1.0);
}
"""
		var mt9 := ShaderMaterial.new()
		mt9.shader = sh9
		rect.material = mt9
		_uw_layer.add_child(rect)
	elif not on and _uw_layer != null:
		_uw_layer.queue_free()
		_uw_layer = null

func _setup_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	_env_ref = env
	# subtle starfield sky (not distracting)
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_sh := Shader.new()
	sky_sh.code = "shader_type sky;\nvoid sky(){\n vec3 d = EYEDIR;\n vec3 cell = floor(d*160.0);\n float n = fract(sin(dot(cell, vec3(12.9898,78.233,37.719)))*43758.5453);\n float star = step(0.9975, n) * 0.7;\n COLOR = vec3(0.015,0.015,0.03) + vec3(star);\n}"
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = sky_sh
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# and the fill stays near neutral for the same reason: a warm ambient
	# on top of a warm key leaves nothing in the galaxy reading as the
	# colour it actually is
	env.ambient_light_color = Color("#454049") if Game.galaxy == "sloom" \
		else Color("#404058")
	env.ambient_light_energy = 0.5
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.25
	we.environment = env
	main.add_child(we)

func _setup_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -40, 0)
	sun.light_energy = 1.0
	# Ogrek is a red star and you can SEE that it is -- the disc is red,
	# the horizon light is warm. But the lamp itself stays close to
	# white, because a saturated orange light multiplies into every
	# albedo in the galaxy and Eughe's grey core came out orange.
	sun.light_color = Color("#fff1e8") if Game.galaxy == "sloom" \
		else Color("#ffe6f2")
	main.add_child(sun)

func _register_planet_lod(b, mi: MeshInstance3D) -> void:
	var flat := StandardMaterial3D.new()
	flat.albedo_color = b.color
	flat.roughness = 1.0
	if b.kind == "sun":
		flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flat.emission_enabled = true
		flat.emission = b.color
		flat.emission_energy_multiplier = 1.4
	elif b.kind == "blind":
		flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_plod.append({"b": b, "mi": mi, "det": mi.material_override,
		"flat": flat, "is_flat": false})

func _planet_lod_tick() -> void:
	var pos := main._active_pos()
	for e9 in _plod:
		var mi9: MeshInstance3D = e9["mi"]
		if not is_instance_valid(mi9):
			continue
		var b9 = e9["b"]
		var far9: bool = pos.distance_to(b9.center) \
			> maxf(float(b9.radius) * 30.0, 9000.0 * Universe.world_scale)
		if far9 != bool(e9["is_flat"]):
			e9["is_flat"] = far9
			mi9.material_override = e9["flat"] if far9 else e9["det"]

## one sweep after the world is built: every SMALL mesh gets a Godot
## visibility range so distant clutter (spikes, props, facility guts,
## signs) stops issuing draw calls from across the universe
func _lod_sweep(n: Node = null) -> void:
	if n == null:
		n = main
	# the player's own kit draws at any range it likes
	if n is Rocket or n is Player:
		return
	if n is GeometryInstance3D and not (n is CSGShape3D):
		var gi := n as GeometryInstance3D
		if gi.visibility_range_end <= 0.0:
			var sz := 100000.0
			if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
				sz = (gi as MeshInstance3D).get_aabb().size.length() \
					* maxf(gi.scale.length() / 1.732, 1.0)
			elif gi is Label3D:
				sz = 8.0
			if sz < 60.0:
				gi.visibility_range_end = 5500.0 + sz * 40.0
			elif sz < 700.0:
				gi.visibility_range_end = 42000.0
	for c9 in n.get_children():
		_lod_sweep(c9)

## Planet detail by distance, and whether your eyes are underwater.
func tick(delta: float, pos: Vector3) -> void:
	_plod_t -= delta
	if _plod_t <= 0.0:
		_plod_t = 0.7
		_planet_lod_tick()
	# UNDERWATER: inside an ocean world's water shell the whole screen
	# wobbles and drowns in blue fog, aquarium-style
	var wet := false
	if Game.zone == "":
		for ob9 in Universe.bodies:
			if ob9.kind == "ocean":
				var od9 := pos.distance_to(ob9.center)
				if od9 < ob9.radius - 0.5 and od9 > ob9.radius * 0.625:
					wet = true
	_set_underwater(wet)
