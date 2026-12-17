class_name MainframeComplex
extends Node3D
## The MAINFRAME installation: a dude-built control facility INSIDE the
## planet Mainframe. Not a colony -- no residents, no apartments, no
## NPCs. The dudes built it, automated it, and left. Steel ribs,
## conduit strips, consoles, drones, signage.
##
## ============================ FLOOR PLAN ============================
## Frames: every room uses Basis(e2, up, along) -- X is ALWAYS e2 (the
##   arc's side axis, constant along the whole curve), Y radial up,
##   Z the arc tangent. No mirrored bases, no axis guessing.
## SURFACE: rim + collar + apron + square shaft down u0. Three antenna
##   masts with red blinkers circle the mouth.
## ATRIUM (floor top rF = R-16, interior 12.6 x 12.6, 6.5 tall): the
##   drop lands on its SOLID floor (the hatch is in the CEILING only).
##   +Z opens full-width to the CONTROL DECK. -X has a doorway to the
##   BUNK NOOK. SURFACE gate sits at (+4.5, -4.5) -- never under the
##   ceiling hatch.
## CONTROL DECK: 14 chained segments arcing along +Z, floor top rF,
##   interior 10 wide x 6 tall, each segment tilted to its own radial
##   up -- the deck CURVES with gravity (~4cm ridges, plates overlap).
##   Ribs every segment, conduit strips both walls, consoles alternate.
## SIDE ROOMS (Death-Star style, off the deck through 2.4m doorways):
##   seg 3 -X LAB (a tetrahedron specimen floats in containment),
##   seg 5 +X AQUARIUM (fluid tank, live fish), seg 9 -X MAP ROOM
##   (orbiting planet holograms), seg 11 +X CARGO BAY (crate stacks).
##   Rooms are 8 deep so the flat floor never fights the curve hard.
## SERVER HALL (floor top r2 = R-26, interior 20 x 14 x 5.5): under
##   deck segment 7 via a 3.4m floor hatch + chute. GATE back up lands
##   on the atrium floor at +X*3 (solid -- ceiling hatch is centered).
## CORE ROOM (past deck end, floor top rF, interior 13.6, 7.5 tall):
##   the reactor cylinder + spinning rings. Walk back via the deck.
## SIGNS: amber Label3D wayfinding at every junction. Informational.
## Proof: CTD_TEST=26 fires rays through all of the above.
## ====================================================================

## The parts this is made of. Each one is a plain child node that holds
## its own state and reaches the rest through `site`.
var kit: FacilityKit = Part.of(self, FacilityKit.new(), "site")
var power: FacilityPower = Part.of(self, FacilityPower.new(), "site")
var halls: FacilityHalls = Part.of(self, FacilityHalls.new(), "site")
var bridge: FacilityBridge = Part.of(self, FacilityBridge.new(), "site")
var fittings: FacilityRooms = Part.of(self, FacilityRooms.new(), "site")
var water: FacilityAquarium = Part.of(self, FacilityAquarium.new(), "site")
var lab: FacilityLab = Part.of(self, FacilityLab.new(), "site")
var comms: FacilityComms = Part.of(self, FacilityComms.new(), "site")
var lifts: FacilityLifts = Part.of(self, FacilityLifts.new(), "site")
var tunnels: FacilityTunnels = Part.of(self, FacilityTunnels.new(), "site")
var services: FacilityServices = Part.of(self, FacilityServices.new(), "site")


var _b = null
var _drones: Array = []
var _blinks: Array = []
var _fish: Array = []
var _spins: Array = []
var _nogo_on := false      # true while the late networks are being laid
var _gate_skips := 0       # boxes the airlock gates rejected (want ZERO)
var _pulses: Array = []      # {mat, phase} pulsing emissive columns
var _core_discs: Array = []  # rising energy discs inside the core sleeve
var _arcs: Array = []        # flickering lightning bolts around the heart
var _clk_cool := 0.0
var _core_mat: StandardMaterial3D = null
var _core_rings: Array = []
var _t := 0.0
const AMBER := Color("#ffb000")
const STEEL := Color("#3a4254")
const DARK := Color("#1c2026")
const SEGS := 14
const HATCH_SEG := 7

## facility-LOCAL emissive cache: every glowing plate in the building
## shares these materials, so a blackout can kill every light at once
## without touching the rest of the universe
var _fmat_cache: Dictionary = {}

var _powered := true
var _pwr_warned := false

# random FAULTS: a system dies, its repair box (outside, in the hollow)
# goes red, and 2 iridium at the box brings it back. Jetpack required.
var _faults: Dictionary = {"elevator": false, "comms": false,
	"medbay": false, "fueltap": false}

var _e_pts: Dictionary = {}    # hidden data-tunnel entrances
var _vp: Dictionary = {}       # room vent-hole endpoints
var _duct_end: Vector3
var _duct_out: Vector3
var _duct_bas: Basis
var _lift_busy := 0.0
var _net_probes: Array = []    # world positions MFTEST can floor-check
var _C: Vector3
var _u0: Vector3
var _e1: Vector3
var _e2: Vector3
var _rF: float
var _r2: float
var _a0: float
var _step: float

## a REGULAR tetrahedron (4 vertices, 4 faces, flat normals). Not a
## cone, not a pyramid.
static func _tetra_mesh(s: float) -> ArrayMesh:
	var v := [Vector3(1, 1, 1), Vector3(1, -1, -1),
		Vector3(-1, 1, -1), Vector3(-1, -1, 1)]
	for i in v.size():
		v[i] = (v[i] as Vector3) * (s / sqrt(3.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in [[0, 1, 2], [0, 2, 3], [0, 3, 1], [1, 3, 2]]:
		for idx in f:
			st.add_vertex(v[idx])
	st.generate_normals()
	return st.commit()

func build(b, dir: Vector3) -> void:
	add_to_group("mainframe")
	_b = b
	var R: float = b.radius
	_C = b.center
	_u0 = dir.normalized()
	_e1 = _u0.cross(Vector3(0, 0, 1))
	if _e1.length() < 0.01:
		_e1 = _u0.cross(Vector3(1, 0, 0))
	_e1 = _e1.normalized()
	_e2 = _u0.cross(_e1).normalized()
	_rF = R - 16.0
	_r2 = R - 26.0
	_step = 4.6 / _rF
	_a0 = 0.115
	var abas := kit._fr(0.0)

	# ---- the crust, visible from INSIDE: a big inward-facing shell so
	# the hollow planet reads as rock overhead, not floating furniture
	var crust := MeshInstance3D.new()
	var crm := SphereMesh.new()
	crm.radius = R - 1.2
	crm.height = (R - 1.2) * 2.0
	crm.radial_segments = 48
	crm.rings = 24
	# the MOUTH IS CUT THROUGH THE CRUST TOO: the planet shell always
	# had its hole, but this inner shell sat behind it unbroken -- from
	# the atrium the way out READ as blocked even though you could fly
	# through. Cut a cone around the shaft and cover the ragged edge
	# with a steel apron.
	var crfaces := crm.get_faces()
	var crkept := PackedVector3Array()
	var crcos := cos(15.0 / (R - 1.2))
	for ci in range(0, crfaces.size(), 3):
		var ccen := (crfaces[ci] + crfaces[ci + 1] + crfaces[ci + 2]) / 3.0
		if ccen.normalized().dot(_u0) > crcos:
			continue
		crkept.append(crfaces[ci])
		crkept.append(crfaces[ci + 1])
		crkept.append(crfaces[ci + 2])
	crust.mesh = kit._mesh_from_faces(crkept)
	var crsh := Shader.new()
	crsh.code = """
shader_type spatial;
render_mode cull_front;
varying vec3 vn;
void vertex(){ vn = normalize(VERTEX); }
float h31(vec3 p){ return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vno(vec3 p){
	vec3 i = floor(p); vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = h31(i), b = h31(i + vec3(1,0,0)), c = h31(i + vec3(0,1,0));
	float d = h31(i + vec3(1,1,0)), e = h31(i + vec3(0,0,1)), g = h31(i + vec3(1,0,1));
	float hh = h31(i + vec3(0,1,1)), k = h31(i + vec3(1,1,1));
	return mix(mix(mix(a,b,f.x), mix(c,d,f.x), f.y),
		mix(mix(e,g,f.x), mix(hh,k,f.x), f.y), f.z);
}
void fragment(){
	vec3 n = normalize(vn);
	// strata bands wrapping the shell + coarse rock grain
	float strata = 0.5 + 0.5 * sin(n.y * 40.0 + vno(n * 6.0) * 6.0);
	float grain = vno(n * 22.0);
	vec3 rock = mix(vec3(0.045, 0.055, 0.075), vec3(0.10, 0.11, 0.13),
		strata * 0.6 + grain * 0.4);
	// the dudes WIRED their crust: faint amber conduit veins snaking
	// through the rock, pulsing slow
	vec3 cell = floor(n * 14.0);
	float hv = h31(cell);
	vec3 fp = fract(n * 14.0);
	float vein = 0.0;
	if (hv < 0.3) { vein = 1.0 - smoothstep(0.02, 0.07, abs(fp.y - 0.5)); }
	else if (hv < 0.55) { vein = 1.0 - smoothstep(0.02, 0.07, abs(fp.x - 0.5)); }
	float pulse = 0.55 + 0.45 * sin(TIME * 0.7 + hv * 20.0);
	ALBEDO = rock;
	EMISSION = vec3(1.0, 0.69, 0.0) * vein * 0.32 * pulse
		+ vec3(0.2, 1.0, 0.4) * step(0.97, h31(cell + 7.0)) * 0.5 * pulse;
	ROUGHNESS = 1.0;
}
"""
	var crmat := ShaderMaterial.new()
	crmat.shader = crsh
	crust.material_override = crmat
	add_child(crust)
	crust.global_position = _C
	# the crust-side APRON: a steel square around the shaft covering the
	# crust cut edge, so the hole reads machined, not bitten
	var apxf := Transform3D(abas, _C + _u0 * (R - 2.2))
	kit._plate(Vector3(32.0, 0.6, 12.8), apxf, Vector3(0, 0, 9.6), DARK, 0.0)
	kit._plate(Vector3(32.0, 0.6, 12.8), apxf, Vector3(0, 0, -9.6), DARK, 0.0)
	kit._plate(Vector3(12.8, 0.6, 6.4), apxf, Vector3(9.6, 0, 0), DARK, 0.0)
	kit._plate(Vector3(12.8, 0.6, 6.4), apxf, Vector3(-9.6, 0, 0), DARK, 0.0)
	# ---- surface kit: rim, collar, apron, masts ----
	var rim := MeshInstance3D.new()
	var tmm := TorusMesh.new()
	tmm.inner_radius = 3.4
	tmm.outer_radius = 4.6
	rim.mesh = tmm
	rim.material_override = kit._femissive(AMBER, 1.6)
	add_child(rim)
	rim.global_transform = Transform3D(abas, _C + _u0 * (R + 0.1))
	for cspec in [[Vector3(14.0, 9.0, 0.6), Vector3(0, 0, 3.4)],
			[Vector3(14.0, 9.0, 0.6), Vector3(0, 0, -3.4)],
			[Vector3(0.6, 9.0, 14.0), Vector3(3.4, 0, 0)],
			[Vector3(0.6, 9.0, 14.0), Vector3(-3.4, 0, 0)]]:
		kit._ghost(cspec[0], Transform3D(abas, _C + _u0 * (R - 2.5)), cspec[1])
	# modest apron: the mouth is a door, not a monument -- and the pads
	# TILT to the local surface normal so no flat slab ever leaves an
	# invisible step where it pokes out of the curve
	for ai9 in 8:
		var aang := TAU * float(ai9) / 8.0
		var adir9 := (_u0 * cos(5.3 / R)
			+ (_e1 * cos(aang) + _e2 * sin(aang)) * sin(5.3 / R)).normalized()
		var ax9 := (_e1 * cos(aang) + _e2 * sin(aang))
		ax9 = (ax9 - adir9 * adir9.dot(ax9)).normalized()
		var ab9 := Basis(ax9.cross(adir9) * -1.0, adir9, ax9).orthonormalized()
		kit._ghost(Vector3(4.6, 0.5, 4.2),
			Transform3D(ab9.orthonormalized(), _C + adir9 * (R - 0.27)),
			Vector3.ZERO)
	for mi9 in 3:
		var mang := TAU * float(mi9) / 3.0
		var mdir := (_u0 * cos(0.09)
			+ (_e1 * cos(mang) + _e2 * sin(mang)) * sin(0.09)).normalized()
		var mpos := _C + mdir * R
		var mast := MeshInstance3D.new()
		var mm := CylinderMesh.new()
		mm.top_radius = 0.06
		mm.bottom_radius = 0.14
		mm.height = 5.0
		mast.mesh = mm
		mast.material_override = Surfaces.metal(STEEL)
		add_child(mast)
		mast.global_transform = Transform3D(kit._fr(0.0), mpos + mdir * 2.5)
		var blk := MeshInstance3D.new()
		var bmm := SphereMesh.new()
		bmm.radius = 0.16
		bmm.height = 0.32
		blk.mesh = bmm
		var bmat := StandardMaterial3D.new()
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.albedo_color = Color("#ff4444")
		bmat.emission_enabled = true
		bmat.emission = Color("#ff4444")
		blk.material_override = bmat
		add_child(blk)
		blk.global_position = mpos + mdir * 5.15
		_blinks.append({"mat": bmat, "phase": float(mi9) * 2.1})

	# ---- shaft: surface -> atrium ceiling hatch ----
	var shtop := R + 1.0
	var shbot := _rF + 6.75
	var shln := shtop - shbot
	var shxf := Transform3D(abas, _C + _u0 * ((shtop + shbot) * 0.5))
	for sspec in [[Vector3(0.5, shln, 6.0), Vector3(3.0, 0, 0)],
			[Vector3(0.5, shln, 6.0), Vector3(-3.0, 0, 0)],
			[Vector3(6.0, shln, 0.5), Vector3(0, 0, 3.0)],
			[Vector3(6.0, shln, 0.5), Vector3(0, 0, -3.0)]]:
		kit._plate(sspec[0], shxf, sspec[1], DARK, 0.0)
	for gsx in [Vector3(2.9, 0, 2.9), Vector3(-2.9, 0, -2.9),
			Vector3(2.9, 0, -2.9), Vector3(-2.9, 0, 2.9)]:
		var gs := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(0.12, shln, 0.12)
		gs.mesh = gm
		gs.material_override = kit._femissive(AMBER, 1.8)
		add_child(gs)
		gs.global_transform = shxf
		gs.translate_object_local(gsx)
	# glow hoops up the whole throat: look up from the atrium and the
	# way OUT is unmistakably open, ring after lit ring to the sky
	var nh9 := int(shln / 6.0)
	for hi9 in nh9:
		var hy9 := -shln * 0.5 + 3.0 + 6.0 * float(hi9)
		for hs9 in [[Vector3(5.7, 0.1, 0.1), Vector3(0, hy9, 2.86)],
				[Vector3(5.7, 0.1, 0.1), Vector3(0, hy9, -2.86)],
				[Vector3(0.1, 0.1, 5.7), Vector3(2.86, hy9, 0)],
				[Vector3(0.1, 0.1, 5.7), Vector3(-2.86, hy9, 0)]]:
			var hg9 := MeshInstance3D.new()
			var hgm9 := BoxMesh.new()
			hgm9.size = hs9[0] as Vector3
			hg9.mesh = hgm9
			hg9.material_override = kit._femissive(AMBER, 2.2)
			add_child(hg9)
			hg9.global_transform = shxf
			hg9.translate_object_local(hs9[1] as Vector3)
	var shl9 := OmniLight3D.new()
	shl9.light_color = AMBER
	shl9.omni_range = 14.0
	shl9.light_energy = 1.4
	add_child(shl9)
	shl9.global_transform = shxf
	shl9.translate_object_local(Vector3(0, -shln * 0.5 + 4.0, 0))

	# ---- atrium ----
	# floor in three ARC STRIPS like the deck: flat plates meeting the
	# curved deck used to leave a step lip right in the doorway
	kit._arc_floor(0.0, 12.6, 13.4, _rF - 0.25, 0.0)
	var acxf := Transform3D(abas, _C + _u0 * (_rF + 6.75))
	kit._plate(Vector3(12.6, 0.5, 3.7), acxf, Vector3(0, 0, 4.45), DARK, 0.0)
	kit._plate(Vector3(12.6, 0.5, 3.7), acxf, Vector3(0, 0, -4.45), DARK, 0.0)
	kit._plate(Vector3(3.7, 0.5, 5.2), acxf, Vector3(4.45, 0, 0), DARK, 0.0)
	kit._plate(Vector3(3.7, 0.5, 5.2), acxf, Vector3(-4.45, 0, 0), DARK, 0.0)
	# walls 7.0 tall, top overlapping the ceiling plate: no seam band
	var awxf := Transform3D(abas, _C + _u0 * (_rF + 3.25))
	# -Z wall: a PROPER 2.4x3.0 doorway to the service hallway, plus a
	# little grated wall vent with a fan turning in the duct behind it
	kit._plate(Vector3(5.1, 7.0, 0.5), awxf, Vector3(-3.75, 0, -6.05), STEEL, 0.0)
	kit._plate(Vector3(2.4, 4.0, 0.5), awxf, Vector3(0, 1.75, -6.05), STEEL, 0.0)
	kit._plate(Vector3(2.15, 7.0, 0.5), awxf, Vector3(2.275, 0, -6.05), STEEL, 0.0)
	kit._plate(Vector3(1.3, 4.1, 0.5), awxf, Vector3(3.9, 1.45, -6.05), STEEL, 0.0)
	kit._plate(Vector3(1.6, 7.0, 0.5), awxf, Vector3(5.5, 0, -6.05), STEEL, 0.0)
	for vg in [[Vector3(1.5, 0.1, 0.1), Vector3(3.9, -0.75, -6.0)],
			[Vector3(0.1, 2.9, 0.1), Vector3(3.1, -2.1, -6.0)],
			[Vector3(0.1, 2.9, 0.1), Vector3(4.7, -2.1, -6.0)]]:
		kit._deco_box(vg[0], awxf, vg[1], AMBER, 1.3)
	# the duct: a full 2.4-wide WALK-IN, flush with the atrium floor --
	# the atrium's mouth of the secret vent network
	kit._plate(Vector3(3.2, 0.4, 4.3), awxf, Vector3(3.9, -3.65, -8.1), STEEL, 0.0)
	kit._plate(Vector3(3.2, 0.4, 4.3), awxf, Vector3(3.9, -0.75, -8.1), STEEL, 0.0)
	kit._plate(Vector3(0.4, 3.3, 4.3), awxf, Vector3(2.9, -2.05, -8.1), STEEL, 0.0)
	kit._plate(Vector3(0.4, 3.3, 4.3), awxf, Vector3(4.9, -2.05, -8.1), STEEL, 0.0)
	_duct_end = Transform3D(abas, _C + _u0 * (_rF + 3.25)) \
		.translated_local(Vector3(3.9, -3.45, -9.9)).origin
	_duct_out = (abas * Vector3(0, 0, -1)).normalized()
	_duct_bas = Basis(abas * Vector3(1, 0, 0), _u0, _duct_out).orthonormalized()
	kit._deco_box(Vector3(0.04, 0.08, 3.4), awxf, Vector3(3.4, -2.2, -8.1),
		Color("#66ff99"), 1.1)
	var vring := MeshInstance3D.new()
	var vrm := TorusMesh.new()
	vrm.inner_radius = 0.42
	vrm.outer_radius = 0.5
	vring.mesh = vrm
	vring.material_override = Surfaces.metal(STEEL)
	add_child(vring)
	vring.global_transform = Transform3D(abas, _C + _u0 * (_rF + 3.25))
	vring.translate_object_local(Vector3(3.9, -2.75, -9.7))
	vring.rotate_object_local(Vector3(1, 0, 0), PI * 0.5)
	var vhub := Node3D.new()
	add_child(vhub)
	vhub.global_transform = Transform3D(abas, _C + _u0 * (_rF + 3.25))
	vhub.translate_object_local(Vector3(3.9, -2.75, -9.7))
	vhub.rotate_object_local(Vector3(1, 0, 0), PI * 0.5)
	for vbl in 4:
		var vblade := MeshInstance3D.new()
		var vbm := BoxMesh.new()
		vbm.size = Vector3(0.4, 0.04, 0.11)
		vblade.mesh = vbm
		vblade.rotation_degrees = Vector3(0, 90.0 * float(vbl), 0)
		vblade.translate_object_local(Vector3(0.24, 0, 0))
		vblade.material_override = Surfaces.metal(Color("#4a5266"))
		vhub.add_child(vblade)
	_spins.append({"node": vhub, "rate": 5.0})
	kit._plate(Vector3(1.3, 7.0, 0.5), awxf, Vector3(5.65, 0, 6.05), STEEL, 0.0)
	kit._plate(Vector3(1.3, 7.0, 0.5), awxf, Vector3(-5.65, 0, 6.05), STEEL, 0.0)
	# +X wall: 2.4m doorway to ring B east (medbay, gym, archive)
	kit._plate(Vector3(0.5, 7.0, 4.9), awxf, Vector3(6.05, 0, 3.65), STEEL, 0.0)
	kit._plate(Vector3(0.5, 7.0, 4.9), awxf, Vector3(6.05, 0, -3.65), STEEL, 0.0)
	kit._plate(Vector3(0.5, 2.15, 2.4), awxf, Vector3(6.05, 2.42, 0), STEEL, 0.0)
	# -X wall: 2.4m doorway to the bunk nook
	kit._plate(Vector3(0.5, 7.0, 4.9), awxf, Vector3(-6.05, 0, 3.65), STEEL, 0.0)
	kit._plate(Vector3(0.5, 7.0, 4.9), awxf, Vector3(-6.05, 0, -3.65), STEEL, 0.0)
	kit._plate(Vector3(0.5, 2.15, 2.4), awxf, Vector3(-6.05, 2.42, 0), STEEL, 0.0)
	_lobby_land = Transform3D(abas, _C + _u0 * (_rF + 1.2)) \
		.translated_local(Vector3(-2.6, 0, -2.6)).origin
	# surface gate, in the corner AWAY from both openings
	var sg := Gate.new().configure({
		"target": _C + _u0 * (R + 1.5) + _e1 * 7.0, "zone": "",
		"label": "SURFACE", "color": AMBER, "cube": true})
	add_child(sg)
	sg.global_transform = Transform3D(abas, _C + _u0 * (_rF + 1.4))
	sg.translate_object_local(Vector3(4.5, 0, -4.5))
	kit._sign("CONTROL DECK", abas, _C + _u0 * (_rF + 4.9),
		Vector3(0, 0, 5.7), 180.0)
	kit._sign("BUNKS", abas, _C + _u0 * (_rF + 4.4),
		Vector3(-5.6, 0, 0), 90.0)
	kit._sign("MEDBAY / GYM", abas, _C + _u0 * (_rF + 4.4),
		Vector3(5.6, 0, 0), -90.0)
	# the FACILITY MAP, right in the lobby where it can be found --
	# the map room kept its copy, but this one greets you
	var mpost := MapPost.new()
	mpost.host = self
	var mpm := MeshInstance3D.new()
	mpm.mesh = Surfaces.box_mesh(Vector3(1.3, 1.7, 0.25))
	mpm.material_override = kit._femissive(Color("#33ff99").darkened(0.55), 0.9)
	mpost.add_child(mpm)
	var mps := MeshInstance3D.new()
	mps.mesh = Surfaces.box_mesh(Vector3(1.05, 1.1, 0.06))
	mps.material_override = kit._femissive(Color("#33ff99"), 1.6)
	mpost.add_child(mps)
	mps.position = Vector3(0, 0.15, -0.14)
	var mpc := CollisionShape3D.new()
	mpc.shape = Surfaces.box_shape(Vector3(1.5, 1.9, 0.5))
	mpost.add_child(mpc)
	add_child(mpost)
	mpost.global_transform = Transform3D(abas, _C + _u0 * (_rF + 1.6))
	mpost.translate_object_local(Vector3(5.55, 0, 2.2))
	mpost.rotate_object_local(Vector3.UP, PI * 0.5)
	var mpl := Label3D.new()
	mpl.text = "FACILITY MAP [F]"
	mpl.font_size = 24
	mpl.pixel_size = 0.007
	mpl.modulate = Color("#33ff99")
	mpl.outline_size = 8
	mpl.outline_modulate = Color(0, 0, 0, 0.9)
	mpl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(mpl)
	mpl.global_transform = Transform3D(abas, _C + _u0 * (_rF + 2.9))
	mpl.translate_object_local(Vector3(5.5, 0, 2.2))
	kit._sign("ASSEMBLY / GENERATOR", abas, _C + _u0 * (_rF + 3.4),
		Vector3(0, 0, -5.7), 0.0)
	# MAP DISPENSER: a wall button that hands you the facility map
	var mbtn := MapBtn.new()
	mbtn.host = self
	var mmi := MeshInstance3D.new()
	var mbm := BoxMesh.new()
	mbm.size = Vector3(0.34, 0.34, 0.2)
	mmi.mesh = mbm
	mmi.material_override = kit._femissive(Color("#66ff99"), 1.9)
	mbtn.add_child(mmi)
	var mcs := CollisionShape3D.new()
	var mbs := BoxShape3D.new()
	mbs.size = Vector3(0.4, 0.4, 0.3)
	mcs.shape = mbs
	mbtn.add_child(mcs)
	add_child(mbtn)
	mbtn.global_transform = Transform3D(abas, _C + _u0 * (_rF + 1.6))
	mbtn.translate_object_local(Vector3(-5.8, 0, -3.0))
	var mlb := Label3D.new()
	mlb.text = "TAKE MAP [F]"
	mlb.font_size = 20
	mlb.pixel_size = 0.005
	mlb.modulate = Color("#66ff99")
	mlb.outline_size = 8
	mlb.outline_modulate = Color(0, 0, 0, 0.9)
	add_child(mlb)
	mlb.global_transform = Transform3D(
		abas * Basis(Vector3(0, 1, 0), PI * 0.5),
		Transform3D(abas, _C + _u0 * (_rF + 2.1))
		.translated_local(Vector3(-5.8, 0, -3.0)).origin)
	# atrium light
	var al := MeshInstance3D.new()
	var alm := CylinderMesh.new()
	alm.top_radius = 1.1
	alm.bottom_radius = 1.1
	alm.height = 0.1
	al.mesh = alm
	al.material_override = kit._femissive(Color("#f2ead8"), 2.0)
	add_child(al)
	al.global_transform = Transform3D(abas, _C + _u0 * (_rF + 6.4))
	al.translate_object_local(Vector3(3.2, 0, 0))

	# ---- bunk WING (-X of atrium): a long barracks hallway that curves
	# with gravity on the SECOND arc family (frames rotate about e1),
	# bunk alcoves both sides, and a lower gold deck for special dudes
	halls._bunk_wing()

	# ---- control deck: the curved room ----
	for i in SEGS:
		var a := _a0 + _step * float(i)
		var fb := kit._fr(a)
		var up := kit._pdir(a)
		var flxf := Transform3D(fb, _C + up * (_rF - 0.25))
		if i == HATCH_SEG:
			kit._plate(Vector3(3.55, 0.5, 5.0), flxf, Vector3(3.475, 0, 0), DARK, 0.0)
			kit._plate(Vector3(3.55, 0.5, 5.0), flxf, Vector3(-3.475, 0, 0), DARK, 0.0)
			kit._plate(Vector3(3.4, 0.5, 0.8), flxf, Vector3(0, 0, 2.1), DARK, 0.0)
			kit._plate(Vector3(3.4, 0.5, 0.8), flxf, Vector3(0, 0, -2.1), DARK, 0.0)
			# hazard border: amber strips framing the hatch
			for hz in [[Vector3(3.6, 0.1, 0.14), Vector3(0, 0.3, 1.78)],
					[Vector3(3.6, 0.1, 0.14), Vector3(0, 0.3, -1.78)],
					[Vector3(0.14, 0.1, 3.6), Vector3(1.78, 0.3, 0)],
					[Vector3(0.14, 0.1, 3.6), Vector3(-1.78, 0.3, 0)]]:
				var hzm := MeshInstance3D.new()
				var hzb := BoxMesh.new()
				hzb.size = hz[0]
				hzm.mesh = hzb
				hzm.material_override = kit._femissive(AMBER, 1.6)
				add_child(hzm)
				hzm.global_transform = flxf
				hzm.translate_object_local(hz[1])
			kit._sign("v SERVER HALL v", fb, _C + up * (_rF + 3.4),
				Vector3(-4.8, 0, 0), 90.0)
		else:
			kit._plate(Vector3(10.5, 0.5, 5.0), flxf, Vector3.ZERO, DARK, 0.0)
		kit._plate(Vector3(10.5, 0.5, 5.0),
			Transform3D(fb, _C + up * (_rF + 6.25)), Vector3.ZERO, DARK, 0.0)
		# walls 6.5 tall, centre rF+3.0: top edge OVERLAPS the ceiling
		# plate -- no open seam band anywhere
		var wxf := Transform3D(fb, _C + up * (_rF + 3.0))
		var rooms := {3: [-1.0, "LAB"], 5: [1.0, "AQUARIUM"],
			9: [1.0, "MAP ROOM"], 11: [-1.0, "CARGO BAY"]}
		for ws in [1.0, -1.0]:
			if rooms.has(i) and float((rooms[i] as Array)[0]) == ws:
				# doorway to the side room: flanks + full-height header.
				# The sign is the room's NAME above its own door -- no
				# arrow, the door is right there
				kit._plate(Vector3(0.5, 6.5, 1.3), wxf, Vector3(ws * 5.25, 0, 1.85), STEEL, 0.0)
				kit._plate(Vector3(0.5, 6.5, 1.3), wxf, Vector3(ws * 5.25, 0, -1.85), STEEL, 0.0)
				kit._plate(Vector3(0.5, 2.3, 2.4), wxf, Vector3(ws * 5.25, 2.1, 0), STEEL, 0.0)
				kit._sign(str((rooms[i] as Array)[1]), fb, _C + up * (_rF + 4.35),
					Vector3(ws * 4.55, 0, 0), 90.0 if ws < 0.0 else -90.0)
			else:
				kit._plate(Vector3(0.5, 6.5, 5.0), wxf, Vector3(ws * 5.25, 0, 0), STEEL, 0.0)
		if rooms.has(i):
			halls._side_room(i, float((rooms[i] as Array)[0]), str((rooms[i] as Array)[1]))
		# steel RIB: two studs + lintel, every segment
		kit._deco_box(Vector3(0.24, 6.5, 0.24), wxf, Vector3(5.0, 0, 2.3), STEEL, 0.0)
		kit._deco_box(Vector3(0.24, 6.5, 0.24), wxf, Vector3(-5.0, 0, 2.3), STEEL, 0.0)
		kit._deco_box(Vector3(10.24, 0.24, 0.24), wxf, Vector3(0, 3.15, 2.3), STEEL, 0.0)
		# conduit strips, both walls -- split around doorways so no
		# glowing stripe ever floats across an opening
		for cs9 in [1.0, -1.0]:
			if rooms.has(i) and float((rooms[i] as Array)[0]) == cs9:
				kit._deco_box(Vector3(0.06, 0.16, 1.3), wxf, Vector3(cs9 * 4.9, -1.85, 1.85), AMBER, 1.6)
				kit._deco_box(Vector3(0.06, 0.16, 1.3), wxf, Vector3(cs9 * 4.9, -1.85, -1.85), AMBER, 1.6)
			else:
				kit._deco_box(Vector3(0.06, 0.16, 5.0), wxf, Vector3(cs9 * 4.9, -1.85, 0), AMBER, 1.6)
		if i % 2 == 0:
			kit._deco_box(Vector3(0.5, 0.08, 3.4),
				Transform3D(fb, _C + up * (_rF + 5.85)), Vector3.ZERO,
				Color("#f2ead8"), 2.2)
		if i % 2 == 1 and i != HATCH_SEG and not rooms.has(i):
			# consoles NEVER share a segment with a doorway -- four of
			# them used to sit exactly in the door paths ("stepping
			# stones" that blocked every side room)
			fittings._console(fb, up, 1.0 if (i / 2) % 2 == 0 else -1.0)
	var aend := _a0 + _step * float(SEGS - 1)
	kit._sign("CORE >>", kit._fr(aend), _C + kit._pdir(aend) * (_rF + 4.6),
		Vector3(0, 0, 2.4), 180.0)

	# ---- server hall ----
	var ah := _a0 + _step * float(HATCH_SEG)
	var hb := kit._fr(ah)
	var hup := kit._pdir(ah)
	var chln := _rF - (_r2 + 5.5)
	var chxf := Transform3D(hb, _C + hup * ((_rF + _r2 + 5.5) * 0.5))
	for chs in [[Vector3(0.5, chln, 3.6), Vector3(1.95, 0, 0)],
			[Vector3(0.5, chln, 3.6), Vector3(-1.95, 0, 0)],
			[Vector3(3.6, chln, 0.5), Vector3(0, 0, 1.95)],
			[Vector3(3.6, chln, 0.5), Vector3(0, 0, -1.95)]]:
		kit._plate(chs[0], chxf, chs[1], DARK, 0.0)
	kit._plate(Vector3(20.6, 0.5, 14.6),
		Transform3D(hb, _C + hup * (_r2 - 0.25)), Vector3.ZERO, DARK, 0.0)
	var scxf := Transform3D(hb, _C + hup * (_r2 + 5.5))
	kit._plate(Vector3(20.6, 0.5, 5.6), scxf, Vector3(0, 0, 4.5), DARK, 0.0)
	kit._plate(Vector3(20.6, 0.5, 5.6), scxf, Vector3(0, 0, -4.5), DARK, 0.0)
	kit._plate(Vector3(8.6, 0.5, 3.4), scxf, Vector3(6.0, 0, 0), DARK, 0.0)
	kit._plate(Vector3(8.6, 0.5, 3.4), scxf, Vector3(-6.0, 0, 0), DARK, 0.0)
	var swxf := Transform3D(hb, _C + hup * (_r2 + 2.6))
	kit._plate(Vector3(0.5, 5.7, 14.6), swxf, Vector3(10.3, 0, 0), STEEL, 0.0)
	kit._plate(Vector3(0.5, 5.7, 14.6), swxf, Vector3(-10.3, 0, 0), STEEL, 0.0)
	# +Z wall: SOLID -- the maze this door once served is gone; the only
	# way down is the hidden elevator behind the west racks
	kit._plate(Vector3(20.6, 5.7, 0.5), swxf, Vector3(0, 0, 7.3), STEEL, 0.0)
	# -Z wall: solid to the eye, but a 2.6-wide breach hides behind the
	# west rack row -- the way DOWN into the computer tunnels
	kit._plate(Vector3(2.0, 5.7, 0.5), swxf, Vector3(-9.3, 0, -7.3), STEEL, 0.0)
	kit._plate(Vector3(16.0, 5.7, 0.5), swxf, Vector3(2.3, 0, -7.3), STEEL, 0.0)
	kit._plate(Vector3(2.6, 3.1, 0.5), swxf, Vector3(-7.0, 1.3, -7.3), STEEL, 0.0)
	_e_pts["srv"] = Transform3D(hb, _C + hup * (_r2 - 0.25)) \
		.translated_local(Vector3(-7.0, 0, -8.6)).origin
	comms._chatter(Transform3D(hb, _C + hup * (_r2 + 2.0)).origin, 11, -6.0)
	comms._chatter(Transform3D(hb, _C + hup * (_r2 + 2.0)) \
		.translated_local(Vector3(-6.0, 0, 3.0)).origin, 12, -6.0)
	# racks: four DENSE rows, glowing slits, every single server blinking
	for rx in [-7.0, -3.5, 3.5, 7.0]:
		for rz in 6:
			fittings._rack(hb, hup, _r2, Vector3(rx, 0, -5.5 + 2.2 * float(rz)),
				signf(rx), float(rz) * 0.9 + rx * 0.31)
	# cooling pipes along the ceiling
	for ps in [-1.0, 1.0]:
		var pipe := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.18
		pm.bottom_radius = 0.18
		pm.height = 13.5
		pipe.mesh = pm
		pipe.material_override = Surfaces.metal(Color("#4a5266"))
		add_child(pipe)
		pipe.global_transform = Transform3D(hb, _C + hup * (_r2 + 4.9))
		pipe.rotate_object_local(Vector3(1, 0, 0), PI * 0.5)
		pipe.translate_object_local(Vector3(ps * 2.2, 0, 0))
	var ag := Gate.new().configure({
		"target": _C + _u0 * (_rF + 0.4) + _e2 * 3.0, "zone": "",
		"label": "ATRIUM", "color": AMBER, "cube": true})
	add_child(ag)
	ag.global_transform = Transform3D(hb, _C + hup * (_r2 + 1.4))
	ag.translate_object_local(Vector3(8.0, 0, 5.6))
	kit._sign("^ GATE -> ATRIUM ^", hb, _C + hup * (_r2 + 3.7),
		Vector3(8.0, 0, 6.9), 180.0)
	var sl9 := MeshInstance3D.new()
	var slm := CylinderMesh.new()
	slm.top_radius = 1.0
	slm.bottom_radius = 1.0
	slm.height = 0.08
	sl9.mesh = slm
	sl9.material_override = kit._femissive(Color("#cfe6d8"), 1.7)
	add_child(sl9)
	sl9.global_transform = Transform3D(hb, _C + hup * (_r2 + 5.15))
	sl9.translate_object_local(Vector3(0, 0, 3.2))

	# ---- REACTOR CORE: a GIGANTIC cavern. Floor 9m below deck level,
	# ceiling 15m above it, ~30x31 footprint, every surface curving with
	# gravity in both axes. Deck + ring + comms enter at rF onto a
	# BALCONY ring with railings; a ramp descends the west side to the
	# cavern floor where the fusion assembly towers 13m tall.
	var ac := aend + (2.5 + 15.5) / _rF
	var rC := _rF - 9.0
	var cb := kit._fr(ac)
	var cup := kit._pdir(ac)
	var LATW := 15.25 / _rF          # lateral half-angle of the walls
	# floor + ceiling as 7x7 spherical tiles
	for k in 7:
		var aw9 := ac + (4.4 / _rF) * (float(k) - 3.0)
		for m in 7:
			var bw := (4.4 / _rF) * (float(m) - 3.0)
			kit._stile(aw9, bw, Vector3(5.0, 0.5, 4.6), rC - 0.25, DARK)
			kit._stile(aw9, bw, Vector3(5.0, 0.5, 4.6), _rF + 15.25, DARK)
	# curved side walls (radial fences at constant lateral angle), with
	# the comms doorway cut into the +X centre strip
	var wmid := (rC + _rF + 15.0) * 0.5
	for k in 7:
		var aw9 := ac + (4.4 / _rF) * (float(k) - 3.0)
		for sd in [1.0, -1.0]:
			var bw: float = LATW * sd
			var wb := kit._sbas(aw9, bw)
			var wdir := kit._sdir(aw9, bw)
			if sd > 0.0 and k == 3:
				# comms doorway: flanks + sill + header (2.4 x 2.75)
				kit._plate(Vector3(0.5, 25.0, 1.2), Transform3D(wb, _C + wdir * wmid),
					Vector3(0, 0, 1.8), STEEL, 0.0)
				kit._plate(Vector3(0.5, 25.0, 1.2), Transform3D(wb, _C + wdir * wmid),
					Vector3(0, 0, -1.8), STEEL, 0.0)
				kit._plate(Vector3(0.5, 9.5, 2.6),
					Transform3D(wb, _C + wdir * (rC + 4.25)), Vector3.ZERO, STEEL, 0.0)
				kit._plate(Vector3(0.5, 12.75, 2.6),
					Transform3D(wb, _C + wdir * (_rF + 9.125)), Vector3.ZERO, STEEL, 0.0)
			else:
				kit._plate(Vector3(0.5, 25.0, 4.7), Transform3D(wb, _C + wdir * wmid),
					Vector3.ZERO, STEEL, 0.0)
	# end walls in lateral strips (tilted to local up), door cuts in the
	# centre strip: deck opening (-Z, 10.6 wide above rF) and the ring
	# doorway (+Z, 2.4 x 3.0 above rF)
	for es in [1.0, -1.0]:
		var ae: float = ac + es * 15.5 / _rF
		for m in 7:
			var bw := (4.4 / _rF) * (float(m) - 3.0)
			var eb := kit._sbas(ae, bw)
			var edir := kit._sdir(ae, bw)
			if m >= 2 and m <= 4 and es < 0.0:
				# deck side: sill below rF, opening 10.6 wide x 6.5, header
				kit._plate(Vector3(4.7, 9.5, 0.5),
					Transform3D(eb, _C + edir * (rC + 4.25)), Vector3.ZERO, STEEL, 0.0)
				kit._plate(Vector3(4.7, 9.0, 0.5),
					Transform3D(eb, _C + edir * (_rF + 11.0)), Vector3.ZERO, STEEL, 0.0)
				if m != 3:
					# solid flank OUTSIDE the 10.6m opening (lateral 5.3..6.9)
					# -- on the outer side of the tile, not across the door
					kit._plate(Vector3(1.75, 6.6, 0.5),
						Transform3D(eb, _C + edir * (_rF + 3.2)),
						Vector3((-1.62 if m == 2 else 1.62), 0, 0), STEEL, 0.0)
			elif m == 3 and es > 0.0:
				# ring doorway east
				kit._plate(Vector3(1.2, 25.0, 0.5), Transform3D(eb, _C + edir * wmid),
					Vector3(1.8, 0, 0), STEEL, 0.0)
				kit._plate(Vector3(1.2, 25.0, 0.5), Transform3D(eb, _C + edir * wmid),
					Vector3(-1.8, 0, 0), STEEL, 0.0)
				kit._plate(Vector3(2.6, 9.5, 0.5),
					Transform3D(eb, _C + edir * (rC + 4.25)), Vector3.ZERO, STEEL, 0.0)
				kit._plate(Vector3(2.6, 12.5, 0.5),
					Transform3D(eb, _C + edir * (_rF + 9.25)), Vector3.ZERO, STEEL, 0.0)
			else:
				kit._plate(Vector3(4.7, 25.0, 0.5), Transform3D(eb, _C + edir * wmid),
					Vector3.ZERO, STEEL, 0.0)
	# BALCONY ring at rF: side ledges + end ledges, spherical tiles
	for k in 7:
		var aw9 := ac + (4.4 / _rF) * (float(k) - 3.0)
		for sd in [1.0, -1.0]:
			kit._stile(aw9, sd * 13.0 / _rF, Vector3(5.0, 0.5, 4.6), _rF - 0.25, DARK)
	for m in 7:
		var bw := (4.4 / _rF) * (float(m) - 3.0)
		kit._stile(ac + 13.0 / _rF, bw, Vector3(5.0, 0.5, 4.6), _rF - 0.25, DARK)
		kit._stile(ac - 13.0 / _rF, bw, Vector3(5.0, 0.5, 4.6), _rF - 0.25, DARK)
	# railings on the balcony inner edge (gap at the west ramp mouth)
	for k in 7:
		var aw9 := ac + (4.4 / _rF) * (float(k) - 3.0)
		for sd in [1.0, -1.0]:
			if sd < 0.0 and k <= 1:
				continue   # ramp mouth
			if sd > 0.0 and k == 0:
				continue   # the control booth lives here
			kit._plate(Vector3(0.15, 1.15, 4.7),
				Transform3D(kit._sbas(aw9, sd * 10.75 / _rF),
				_C + kit._sdir(aw9, sd * 10.75 / _rF) * (_rF + 0.55)),
				Vector3.ZERO, STEEL, 0.0)
	for m in 7:
		var bw := (4.4 / _rF) * (float(m) - 3.0)
		if absf(bw) * _rF < 11.0:
			for es in [1.0, -1.0]:
				if es < 0.0 and m >= 4:
					continue   # booth glass is the barrier on this stretch
				kit._plate(Vector3(4.7, 1.15, 0.15),
					Transform3D(kit._sbas(ac + es * 10.75 / _rF, bw),
					_C + kit._sdir(ac + es * 10.75 / _rF, bw) * (_rF + 0.55)),
					Vector3.ZERO, STEEL, 0.0)
	# the RAMP: five chained pitched plates down the -X side
	for rp in 5:
		var t9 := (float(rp) + 0.5) / 5.0
		var ar := ac + (-9.0 + 18.0 * t9) / _rF
		var rr := lerpf(_rF, rC, t9)
		var rb := kit._sbas(ar, -13.0 / _rF)
		var rxf := Transform3D(rb, _C + kit._sdir(ar, -13.0 / _rF) * rr)
		rxf.basis = rxf.basis * Basis(Vector3(1, 0, 0), 0.464)
		kit._plate(Vector3(4.2, 0.5, 4.3), rxf, Vector3.ZERO, STEEL, 0.0)
		kit._deco_box(Vector3(0.15, 0.5, 4.3), rxf, Vector3(2.1, 0.4, 0), STEEL, 0.0)
	# ---- the fusion assembly, floor-mounted, 13m tall ----
	var plinth := MeshInstance3D.new()
	var plm := CylinderMesh.new()
	plm.top_radius = 5.0
	plm.bottom_radius = 5.6
	plm.height = 0.8
	plinth.mesh = plm
	plinth.material_override = Surfaces.metal(Color("#12161c"))
	add_child(plinth)
	plinth.global_transform = Transform3D(cb, _C + cup * (rC + 0.4))
	var cgb := StaticBody3D.new()
	var cgc := CollisionShape3D.new()
	var cgs := CylinderShape3D.new()
	cgs.radius = 4.5
	cgs.height = 12.0
	cgc.shape = cgs
	cgb.add_child(cgc)
	add_child(cgb)
	cgb.global_transform = Transform3D(cb, _C + cup * (rC + 6.0))
	var heart := MeshInstance3D.new()
	var hsm := SphereMesh.new()
	hsm.radius = 2.6
	hsm.height = 5.2
	heart.mesh = hsm
	heart.material_override = DatamoshStudio._fluid_material(AMBER)
	add_child(heart)
	heart.global_transform = Transform3D(cb, _C + cup * (rC + 6.2))
	var hglow := MeshInstance3D.new()
	var hgm := SphereMesh.new()
	hgm.radius = 1.5
	hgm.height = 3.0
	hglow.mesh = hgm
	_core_mat = StandardMaterial3D.new()
	_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_mat.albedo_color = Color("#fff2cf")
	_core_mat.emission_enabled = true
	_core_mat.emission = Color("#ffd27a")
	hglow.material_override = _core_mat
	add_child(hglow)
	hglow.global_transform = Transform3D(cb, _C + cup * (rC + 6.2))
	for fc in [1.9, 10.5]:
		var col9 := MeshInstance3D.new()
		var clm9 := CylinderMesh.new()
		clm9.top_radius = 0.6
		clm9.bottom_radius = 0.6
		clm9.height = 2.6
		col9.mesh = clm9
		col9.material_override = kit._femissive(AMBER, 1.6)
		add_child(col9)
		col9.global_transform = Transform3D(cb, _C + cup * (rC + fc))
	var sleeve := MeshInstance3D.new()
	var svm := CylinderMesh.new()
	svm.top_radius = 4.2
	svm.bottom_radius = 4.2
	svm.height = 11.6
	sleeve.mesh = svm
	var svmat := StandardMaterial3D.new()
	svmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	svmat.albedo_color = Color(1.0, 0.75, 0.3, 0.10)
	svmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	sleeve.material_override = svmat
	add_child(sleeve)
	sleeve.global_transform = Transform3D(cb, _C + cup * (rC + 6.2))
	for ri in 3:
		var ring := MeshInstance3D.new()
		var rgm := TorusMesh.new()
		rgm.inner_radius = 5.4 + 0.9 * float(ri)
		rgm.outer_radius = 5.85 + 0.9 * float(ri)
		ring.mesh = rgm
		ring.material_override = kit._femissive(
			AMBER.lightened(0.2), 1.8)
		add_child(ring)
		ring.global_transform = Transform3D(cb, _C + cup * (rC + 6.2))
		ring.rotate_object_local(Vector3(1, 0, 0),
			[0.35, -0.22, 0.12][ri])
		_core_rings.append({"node": ring, "spin": 0.4 + 0.35 * float(ri)})
	for py in 6:
		var pang := TAU * float(py) / 6.0
		var pyl := MeshInstance3D.new()
		var pym := BoxMesh.new()
		pym.size = Vector3(0.5, 8.5, 0.5)
		pyl.mesh = pym
		pyl.material_override = Surfaces.metal(STEEL)
		add_child(pyl)
		pyl.global_transform = Transform3D(cb, _C + cup * (rC + 3.8))
		pyl.translate_object_local(Vector3(cos(pang) * 8.8, 0, sin(pang) * 8.8))
		pyl.rotate_object_local(Vector3(-sin(pang), 0, cos(pang)) * -1.0, 0.55)
		var tip := MeshInstance3D.new()
		var tpm2 := SphereMesh.new()
		tpm2.radius = 0.32
		tpm2.height = 0.64
		tip.mesh = tpm2
		tip.material_override = kit._femissive(AMBER, 2.2)
		add_child(tip)
		tip.global_transform = Transform3D(cb, _C + cup * (rC + 8.0))
		tip.translate_object_local(Vector3(cos(pang) * 6.6, 0, sin(pang) * 6.6))
	for di2 in 4:
		var disc := MeshInstance3D.new()
		var dcm := CylinderMesh.new()
		dcm.top_radius = 3.3
		dcm.bottom_radius = 3.3
		dcm.height = 0.07
		disc.mesh = dcm
		disc.material_override = kit._femissive(
			AMBER.lightened(0.35), 2.0)
		add_child(disc)
		_core_discs.append({"node": disc, "cb": cb, "cup": cup,
			"phase": float(di2) * 2.3, "base": rC + 1.2, "span": 9.5})
	var collector := MeshInstance3D.new()
	var ccm := CylinderMesh.new()
	ccm.top_radius = 0.5
	ccm.bottom_radius = 3.4
	ccm.height = 2.2
	collector.mesh = ccm
	collector.material_override = Surfaces.metal(Color("#12161c"))
	add_child(collector)
	collector.global_transform = Transform3D(cb, _C + cup * (rC + 13.0))
	var fring := MeshInstance3D.new()
	var frm := TorusMesh.new()
	frm.inner_radius = 8.0
	frm.outer_radius = 8.4
	fring.mesh = frm
	fring.material_override = kit._femissive(AMBER, 1.3)
	add_child(fring)
	fring.global_transform = Transform3D(cb, _C + cup * (rC + 0.1))
	# lightning: jagged arc bolts that flicker around the heart
	for ab in 5:
		var arc9 := Node3D.new()
		add_child(arc9)
		arc9.global_transform = Transform3D(cb, _C + cup * (rC + 6.2))
		arc9.rotate_object_local(Vector3(0, 1, 0), TAU * float(ab) / 5.0)
		for seg9 in 3:
			var bolt := MeshInstance3D.new()
			var bom := BoxMesh.new()
			bom.size = Vector3(0.08, 0.08, 1.9)
			bolt.mesh = bom
			bolt.position = Vector3(2.9 + 0.9 * float(seg9),
				0.9 - 0.9 * float(seg9), 0)
			bolt.rotation_degrees = Vector3(0, 24.0 * float(seg9) - 20.0,
				38.0 - 34.0 * float(seg9))
			bolt.material_override = kit._femissive(
				Color("#fff2cf"), 2.6)
			arc9.add_child(bolt)
		_arcs.append({"node": arc9, "phase": float(ab) * 1.3})
	# ---- CONTROL BOOTH on the -Z balcony, east of the deck door: a
	# glass-fronted room whose WINDOW looks out over the whole cavern
	var bthb := kit._sbas(ac - 12.6 / _rF, 8.1 / _rF)
	var bthd := kit._sdir(ac - 12.6 / _rF, 8.1 / _rF)
	var glf := kit._sbas(ac - 10.7 / _rF, 8.1 / _rF)
	var gld := kit._sdir(ac - 10.7 / _rF, 8.1 / _rF)
	for gspec9 in [[Vector3(7.4, 3.4, 0.12), glf, gld, Vector3.ZERO],
			[Vector3(0.12, 3.4, 4.6), kit._sbas(ac - 12.9 / _rF, 11.7 / _rF),
			kit._sdir(ac - 12.9 / _rF, 11.7 / _rF), Vector3.ZERO]]:
		var gl9 := StaticBody3D.new()
		var gmi9 := MeshInstance3D.new()
		var gbm9 := BoxMesh.new()
		gbm9.size = gspec9[0]
		gmi9.mesh = gbm9
		var gmat9 := StandardMaterial3D.new()
		gmat9.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gmat9.albedo_color = Color(1.0, 0.85, 0.5, 0.14)
		gmi9.material_override = gmat9
		gl9.add_child(gmi9)
		var gcs9 := CollisionShape3D.new()
		var gbs9 := BoxShape3D.new()
		gbs9.size = gspec9[0]
		gcs9.shape = gbs9
		gl9.add_child(gcs9)
		add_child(gl9)
		gl9.global_transform = Transform3D(gspec9[1] as Basis,
			_C + (gspec9[2] as Vector3) * (_rF + 1.7))
		gl9.translate_object_local(gspec9[3] as Vector3)
	# booth inner side wall with a 1.2m door gap onto the balcony walk
	kit._plate(Vector3(0.5, 3.4, 2.6), Transform3D(kit._sbas(ac - 13.6 / _rF, 4.6 / _rF),
		_C + kit._sdir(ac - 13.6 / _rF, 4.6 / _rF) * (_rF + 1.7)),
		Vector3.ZERO, STEEL, 0.0)
	# desk + tilted amber panel + status dots inside
	kit._plate(Vector3(3.2, 1.1, 0.9), Transform3D(bthb, _C + bthd * (_rF + 0.55)),
		Vector3(0, 0, 1.4), Color("#12161c"), 0.0)
	var bpan := MeshInstance3D.new()
	bpan.mesh = IcosaColony._cham_mesh(0.9, 0.05, 3.3, 0.22)
	bpan.material_override = kit._femissive(AMBER.darkened(0.1), 1.6)
	add_child(bpan)
	bpan.global_transform = Transform3D(
		bthb * Basis(Vector3(1, 0, 0), 0.5), _C + bthd * (_rF + 1.25))
	bpan.translate_object_local(Vector3(0, 0, 1.4))
	kit._sign("CONTROL BOOTH", bthb, _C + bthd * (_rF + 4.1),
		Vector3(0, 0, -1.0), 0.0)
	kit._sign("REACTOR CORE", cb, _C + cup * (_rF + 6.4),
		Vector3(0, 0, -14.4), 0.0)
	# the CORE READOUT: facility power in digits meters tall, readable
	# from clean across the cavern. Amber while healthy, red when dying.
	_power_lbl = Label3D.new()
	_power_lbl.text = "----"
	_power_lbl.font_size = 320
	_power_lbl.pixel_size = 0.012
	_power_lbl.modulate = AMBER
	_power_lbl.outline_size = 26
	_power_lbl.outline_modulate = Color(0, 0, 0, 0.95)
	add_child(_power_lbl)
	var plx := Transform3D(cb, _C + cup * (_rF + 10.2))
	plx = plx.translated_local(Vector3(0, 0, -14.3))
	_power_lbl.global_transform = plx
	var plb := Label3D.new()
	plb.text = "CORE POWER"
	plb.font_size = 64
	plb.pixel_size = 0.012
	plb.modulate = AMBER.darkened(0.25)
	plb.outline_size = 12
	plb.outline_modulate = Color(0, 0, 0, 0.95)
	add_child(plb)
	plb.global_transform = plx.translated_local(Vector3(0, 2.6, 0))
	kit._sign("COMMUNICATIONS", cb, _C + cup * (_rF + 3.9),
		Vector3(14.6, 0, 0), -90.0)
	kit._sign("CONTROL DECK / ATRIUM", cb, _C + cup * (_rF + 7.6),
		Vector3(0, 0, -14.6), 180.0)
	_core_noise(Transform3D(cb, _C + cup * (rC + 6.0)).origin)
	comms._chatter(Transform3D(cb, _C + cup * (rC + 2.0)).origin, 61, -8.0)
	comms._chatter(Transform3D(cb, _C + cup * (_rF + 1.0)) \
		.translated_local(Vector3(10.0, 0, 10.0)).origin, 62, -10.0)

	# ---- the wings ----
	halls._service_wing()
	comms._comms_room(cb, ac)
	# ---- the planet-wide hallway rings + their rooms ----
	halls._rings()
	# lower floors + the planetary core, all elevator-served
	lifts._lower_floors()
	# ---- LAST, once every room exists: the secret networks, laid
	# through the space that provably nobody else is using ----
	tunnels._networks()
	_nogo_on = false
	if OS.get_environment("CTD_TEST") != "":
		print("MFTEST gate skips: ", _gate_skips,
			"  (0 = no vent crosses an airlock)")
	tunnels._stashes()
	services._snap_services.call_deferred()
	# exterior REPAIR BOXES -- the hull grows four maintenance points,
	# each tied to a system that can fault. Jetpack out, 2 iridium in.
	power._fault_box("elevator", _C + _u0 * (_rF - 1.1),
		"ELEVATOR BREAKER")
	var cgam := 22.05 / _rF
	var ccb := kit._fr(1.3708).rotated((kit._fr(1.3708) * Vector3(0, 0, 1)).normalized(), -cgam)
	power._fault_box("comms", _C + (ccb * Vector3(0, 1, 0)).normalized() * (_rF + 7.9),
		"COMMS BREAKER")
	power._fault_box("medbay", _C + kit._aup9(1, 0.75) * (_rF - 1.1)
		+ (kit._abas9(1, 0.75) * Vector3(-8.3, 0, 0)).normalized() * 0.0,
		"MEDBAY BREAKER")
	power._fault_box("fueltap", _C + kit._pdir(1.3708) * (_rF + 16.2),
		"FUEL TAP BREAKER")
	# the SERVICES: what the facility is FOR
	services._svc_node(Transform3D(kit._abas9(1, 0.75), _C + kit._aup9(1, 0.75) * _rF),
		Vector3(-8.3, 0, 3.4), "heal", "MEDBAY: FULL HEAL. 30 POWER", Color("#66ff99"))
	services._svc_node(Transform3D(kit._fr(1.3708 - 12.6 / _rF),
		_C + kit._pdir(1.3708 - 12.6 / _rF) * _rF),
		Vector3(-9.6, 0, 0), "fuel", "REACTOR TAP: FILL TANKS. 25 POWER", AMBER)
	services._svc_node(Transform3D(kit._fr(1.3708 - 12.6 / _rF),
		_C + kit._pdir(1.3708 - 12.6 / _rF) * _rF),
		Vector3(-9.6, 0, 3.2), "feed",
		"FEED REACTOR: COAL +90 / URANIUM +300 POWER",
		Color("#ff6a4a"))
	services._svc_node(Transform3D(kit._abas9(1, 4.0), _C + kit._aup9(1, 4.0) * _rF),
		Vector3(8.3, 0, -3.6), "noodle", "NOODLE POT: 2 FIBER + 10 POWER -> 1 NOODLE",
		Color("#ffcf40"))
	services._svc_node(Transform3D(kit._sbas(_a0 + _step * 9.0, 12.0 / _rF),
		_C + kit._sdir(_a0 + _step * 9.0, 12.0 / _rF) * _rF),
		Vector3(0, 0, -3.4), "charts", "STAR CHARTS: THE HIDDEN WORLDS. 50 POWER",
		Color("#7df9ff"))
	services._svc_node(Transform3D(kit._fr(2.685), _C + kit._pdir(2.685) * _rF),
		Vector3(-4.4, 0, 3.2), "sync", "A.I. SYNC: 150 POWER. +10% SELL FOREVER",
		Color("#2bff6a"))
	# ---- four GIANT antennas on different sides of the planet ----
	for an9 in 4:
		var aang := TAU * float(an9) / 4.0 + 0.5
		var adir := (_u0 * cos(1.15)
			+ (_e1 * cos(aang) + _e2 * sin(aang)) * sin(1.15)).normalized()
		var abup := kit._bup(adir)
		var apos := _C + adir * R
		kit._plate(Vector3(3.4, 1.2, 3.4), Transform3D(abup, apos + adir * 0.4),
			Vector3.ZERO, DARK, 0.0)
		for sec in 3:
			var mast9 := MeshInstance3D.new()
			var mm9 := CylinderMesh.new()
			mm9.top_radius = 0.55 - 0.15 * float(sec)
			mm9.bottom_radius = 0.7 - 0.15 * float(sec)
			mm9.height = 6.0
			mast9.mesh = mm9
			mast9.material_override = Surfaces.metal(STEEL)
			add_child(mast9)
			mast9.global_transform = Transform3D(abup,
				apos + adir * (3.6 + 6.0 * float(sec)))
		var dish9 := MeshInstance3D.new()
		var dhm := CylinderMesh.new()
		dhm.top_radius = 3.2
		dhm.bottom_radius = 0.4
		dhm.height = 1.6
		dish9.mesh = dhm
		dish9.material_override = Surfaces.metal(Color("#31384a"))
		add_child(dish9)
		dish9.global_transform = Transform3D(abup, apos + adir * 21.5)
		dish9.rotate_object_local(Vector3(0, 0, 1), 0.5)
		kit._deco_box(Vector3(0.14, 18.0, 0.14), Transform3D(abup, apos + adir * 12.0),
			Vector3(0.5, 0, 0.5), AMBER, 1.4)
		var ab9 := MeshInstance3D.new()
		var abm9 := SphereMesh.new()
		abm9.radius = 0.3
		abm9.height = 0.6
		ab9.mesh = abm9
		var abmat := StandardMaterial3D.new()
		abmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		abmat.albedo_color = Color("#ff4444")
		abmat.emission_enabled = true
		abmat.emission = Color("#ff4444")
		ab9.material_override = abmat
		add_child(ab9)
		ab9.global_position = apos + adir * 22.6
		_blinks.append({"mat": abmat, "phase": float(an9) * 1.1})
	# ---- maintenance drones: the only staff left ----
	for di in 3:
		var d := Node3D.new()
		add_child(d)
		var body9 := MeshInstance3D.new()
		var dbm := BoxMesh.new()
		dbm.size = Vector3(0.42, 0.3, 0.42)
		body9.mesh = dbm
		body9.material_override = Surfaces.metal(STEEL)
		d.add_child(body9)
		var ant := MeshInstance3D.new()
		var anm := CylinderMesh.new()
		anm.top_radius = 0.015
		anm.bottom_radius = 0.015
		anm.height = 0.4
		ant.mesh = anm
		ant.position = Vector3(0, 0.35, 0)
		ant.material_override = Surfaces.metal(Color("#4a5266"))
		d.add_child(ant)
		var tip := MeshInstance3D.new()
		var tpm := SphereMesh.new()
		tpm.radius = 0.05
		tpm.height = 0.1
		tip.mesh = tpm
		tip.position = Vector3(0, 0.58, 0)
		tip.material_override = kit._femissive(AMBER, 2.4)
		d.add_child(tip)
		var pod9 := MeshInstance3D.new()
		var pdm := CylinderMesh.new()
		pdm.top_radius = 0.16
		pdm.bottom_radius = 0.05
		pdm.height = 0.12
		pod9.mesh = pdm
		pod9.position = Vector3(0, -0.21, 0)
		pod9.material_override = kit._femissive(Color("#7df9ff"), 1.9)
		d.add_child(pod9)
		_drones.append({"node": d, "lane": -2.5 + 2.5 * float(di),
			"phase": float(di) * 2.3, "speed": 0.10 + 0.03 * float(di)})

var _ai_sp: AudioStreamPlayer3D = null
var _ai_lbl: Label3D = null
var _ai_mat: ShaderMaterial = null

## GRAND AQUARIUM: a hall-sized tank room off ring B -- one whole wall
## is water: bigger fish, jellyfish, an eel, an urchin. Blue fog.
var _creatures: Array = []

var _specimen: Node3D = null
var _sock_tetra: MeshInstance3D = null

func _on_site() -> bool:
	var pl0 = get_tree().get_first_node_in_group("player")
	return pl0 != null and is_instance_valid(pl0) \
		and pl0.global_position.distance_to(_C) < float(_b.radius) + 40.0

func _hud_flash(t: String) -> void:
	# the facility only talks to people IN it -- 'ELEVATOR OFFLINE'
	# meant nothing to a player half a universe away
	if not _on_site():
		return
	if Main.here != null and Main.here._hud != null:
		Main.here._hud.flash(t)

var _radio_on := false
var _spectro_cache: ShaderMaterial = null
var _radio_cool := 0.0
var _radio_sp: AudioStreamPlayer3D = null
var _radio_lbl: Label3D = null
var _power_lbl: Label3D = null

## the fusion core ROARS: deep hum, plasma crackle, sweeping whine
func _core_noise(pos: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var craks: Array = []
	for i in 26:
		craks.append([rng.randf() * 7.0, 0.02 + rng.randf() * 0.09])
	var wav := comms._bake_pcm(7.0, func(ts: float) -> float:
		var v := 0.20 * sin(TAU * 38.0 * ts + 2.5 * sin(TAU * 0.7 * ts))
		v += 0.10 * sin(TAU * 57.0 * ts)
		var wh := fmod(ts, 3.5) / 3.5
		v += 0.06 * sin(TAU * (300.0 + 900.0 * wh * wh) * ts) * (1.0 - wh)
		for ck in craks:
			var dt9: float = ts - float(ck[0])
			if dt9 >= 0.0 and dt9 < float(ck[1]):
				v += 0.22 * (fmod(sin((ts + float(ck[0])) * 77713.7) \
					* 43758.5453, 2.0) - 1.0) * (1.0 - dt9 / float(ck[1]))
		return v)
	var sp := AudioStreamPlayer3D.new()
	sp.stream = wav
	sp.volume_db = -3.0
	sp.max_distance = 70.0
	add_child(sp)
	sp.global_position = pos
	sp.play()

class MapBtn extends StaticBody3D:
	var host = null
	func use() -> void:
		if host != null:
			host.services._map_take()

var _map_sel := -1
var _map_holo: Array = []      # the current path markers
var _map_holo_t := 0.0
var _map_chk := 1.0

## ==================== THE LOWER RING (r=47) ====================
## A second full circle of facility below everything walkable above:
## service hallway wrapping the whole planet + four rooms. Elevator
## stop 2 lands here.
const R_LOW := 47.0

## ==================== ROOM SERVICES ====================
## The facility WORKS for you now -- one unique service per room, the
## kind a run detours for: healing, free fuel, noodle cooking, a deep
## scan, and the A.I.'s permanent blessing.
class MapPost extends StaticBody3D:
	var host = null
	func use() -> void:
		if host != null:
			host.services.map_use()

## an EXIT gate: teleports to the LOBBY (atrium floor), where the
## surface gate and the elevator both live. One hub, no maze re-runs.
var _lobby_land: Vector3

func _process(delta: float) -> void:
	# the facility burns fuel only while SOMEBODY IS HERE -- it idles
	# when you leave, so no phantom drain and no warnings from three
	# systems away
	var pl0 = get_tree().get_first_node_in_group("player")
	var on_site: bool = pl0 != null and is_instance_valid(pl0) \
		and pl0.global_position.distance_to(_C) < float(_b.radius) - 2.0
	if on_site:
		Game.facility_power = maxf(0.0, Game.facility_power - delta)
	if Game.facility_power <= 0.0 and _powered:
		power._set_power(false)
	elif Game.facility_power > 0.0 and not _powered:
		power._set_power(true)
	if _power_lbl != null:
		_power_lbl.text = "%04d" % int(Game.facility_power)
		_power_lbl.modulate = AMBER if Game.facility_power >= 300.0 \
			else Color("#ff4444")
	if Game.facility_power < 180.0 and _powered and not _pwr_warned \
			and on_site:
		_pwr_warned = true
		_hud_flash("BIG COMPUTER: reserves under 10 percent")
		Sfx.play("denied", -14.0)
	elif Game.facility_power > 300.0:
		_pwr_warned = false
	if not _powered:
		return   # a dark facility does not animate, blink, or speak
	power._fault_roll(delta)
	_t += delta
	for bl in _blinks:
		# unshaded materials show ALBEDO regardless of emission -- to
		# blink for real, the color itself must go dark
		var bm9 := bl["mat"] as StandardMaterial3D
		var lit9 := fmod(_t + float(bl["phase"]), 1.4) < 0.75
		bm9.emission_energy_multiplier = 2.4 if lit9 else 0.05
		bm9.albedo_color = bm9.emission * (1.0 if lit9 else 0.07)
	if _core_mat != null:
		_core_mat.emission_energy_multiplier = 1.5 + 0.8 * sin(_t * 2.2)
	for cr in _core_rings:
		var n: Node3D = cr["node"]
		n.rotate_object_local(Vector3(0, 1, 0), delta * float(cr["spin"]))
	for sp in _spins:
		(sp["node"] as Node3D).rotate_object_local(Vector3(0, 1, 0),
			delta * float(sp["rate"]))
	_clk_cool = maxf(0.0, _clk_cool - delta)
	_radio_cool = maxf(0.0, _radio_cool - delta)
	_lift_busy = maxf(0.0, _lift_busy - delta)
	if _ai_mat != null and _ai_sp != null and not _ai_sp.playing:
		_ai_mat.set_shader_parameter("talking", 0.0)
		if _ai_lbl != null and _ai_lbl.text != "":
			_ai_lbl.text = ""
	if _map_holo_t > 0.0:
		_map_holo_t -= delta
		if _map_holo_t <= 0.0:
			for m in _map_holo:
				if is_instance_valid(m):
					(m as Node).queue_free()
			_map_holo.clear()
	# the map dies outside the facility -- even in your backpack
	_map_chk -= delta
	if _map_chk <= 0.0:
		_map_chk = 1.0
		var pl9 = get_tree().get_first_node_in_group("player")
		if pl9 != null and Inventory.res_count("dudemap") > 0 \
				and ((pl9.global_position as Vector3) - _C).length() \
				> float(_b.radius) + 2.0:
			Inventory.remove_res("dudemap", Inventory.res_count("dudemap"))
			_hud_flash("the facility map dissolves into thin air")
			Sfx.play("denied", -18.0)
	if _specimen != null and is_instance_valid(_specimen):
		_specimen.rotate_object_local(Vector3(0, 1, 0), delta * 0.7)
	if _sock_tetra != null and is_instance_valid(_sock_tetra) \
			and _sock_tetra.visible:
		_sock_tetra.rotate_object_local(Vector3(0, 1, 0), delta * 0.9)
	# fish swim nose-first, tails beating
	for f in _fish:
		var fn: Node3D = f["node"]
		var ph := _t * 0.5 + float(f["phase"])
		var fz := sin(ph) * float(f["zr"])
		var fx := float(f["x"]) + 0.5 * sin(ph * 2.3)
		var yaw := atan2(0.5 * 2.3 * cos(ph * 2.3), cos(ph) * float(f["zr"]))
		fn.global_transform = Transform3D(
			(f["fb"] as Basis) * Basis(Vector3(0, 1, 0), yaw),
			Transform3D(f["fb"] as Basis,
			_C + (f["up"] as Vector3) * (_rF + float(f["yb"])
			+ 0.25 * sin(ph * 1.4))).translated_local(Vector3(fx, 0, fz)).origin)
		(f["tail"] as Node3D).rotation = Vector3(0,
			sin(_t * 9.0 + float(f["phase"]) * 3.0) * 0.5, 0)
	# aquarium creatures: jellies bob, the eel snakes, the manta beats
	# its wings, the school wheels
	for cr9 in _creatures:
		var cn: Node3D = cr9["node"]
		var cfb: Basis = cr9["fb"]
		var cup: Vector3 = cr9["up"]
		var cph := _t * 0.4 + float(cr9["phase"])
		match int(cr9["kind"]):
			0:
				cn.global_transform = Transform3D(cfb,
					Transform3D(cfb, _C + cup * (_rF + 2.6
					+ 1.1 * sin(cph * 1.7))).translated_local(Vector3(
					float(cr9["x"]) + 0.8 * sin(cph), 0,
					2.2 * cos(cph * 0.6))).origin)
			1:
				var segs: Array = cr9["segs"]
				var ex := float(cr9["x"]) + 0.6 * sin(cph * 0.9)
				cn.global_transform = Transform3D(
					cfb * Basis(Vector3(0, 1, 0), cph * 0.7),
					Transform3D(cfb, _C + cup * (_rF + 1.3
					+ 0.5 * sin(cph))).translated_local(
					Vector3(ex, 0, 3.5 * sin(cph * 0.5))).origin)
				for si9 in segs.size():
					(segs[si9] as Node3D).position = Vector3(
						0.35 * sin(_t * 3.0 - float(si9) * 0.9), 0,
						-0.28 * float(si9))
			2:
				cn.global_transform = Transform3D(
					cfb * Basis(Vector3(0, 1, 0), -cph * 0.55 + PI * 0.5),
					Transform3D(cfb, _C + cup * (_rF + 3.4
					+ 0.6 * sin(cph * 1.3))).translated_local(Vector3(
					float(cr9["x"]) + 1.6 * cos(cph * 0.55), 0,
					4.4 * sin(cph * 0.55))).origin)
				for wi9 in (cr9["wings"] as Array).size():
					((cr9["wings"] as Array)[wi9] as Node3D).rotation.z = \
						(1.0 if wi9 == 0 else -1.0) * 0.55 * sin(_t * 2.6)
			3:
				cn.global_transform = Transform3D(
					cfb * Basis(Vector3(0, 1, 0), cph * 1.1 + PI * 0.5),
					Transform3D(cfb, _C + cup * (_rF + 2.3
					+ 0.9 * sin(cph * 2.1))).translated_local(Vector3(
					float(cr9["x"]) + 1.2 * sin(cph * 1.1), 0,
					3.6 * cos(cph * 1.1))).origin)
	# fusion: pulses, rising discs, flickering arc bolts
	for pu in _pulses:
		(pu["mat"] as StandardMaterial3D).emission_energy_multiplier = \
			1.3 + 0.8 * sin(_t * 2.0 + float(pu["phase"]))
	for dc in _core_discs:
		var dh := fmod(_t * 1.6 + float(dc["phase"]), float(dc["span"]))
		(dc["node"] as Node3D).global_transform = Transform3D(
			dc["cb"] as Basis,
			_C + (dc["cup"] as Vector3) * (float(dc["base"]) + dh))
	for ar in _arcs:
		var an: Node3D = ar["node"]
		var fl := fmod(_t * 1.7 + float(ar["phase"]), 1.0)
		an.visible = fl < 0.22
		if fl < 0.02:
			an.rotate_object_local(Vector3(0, 1, 0), 1.7 + float(ar["phase"]))
	# drones patrol the deck arc, bobbing, always upright in gravity
	var aspan := _step * float(SEGS - 1)
	for dr in _drones:
		var ph := _t * float(dr["speed"]) + float(dr["phase"])
		var a := _a0 + aspan * (0.5 + 0.5 * sin(ph))
		var up := kit._pdir(a)
		var d: Node3D = dr["node"]
		d.global_transform = Transform3D(kit._fr(a),
			_C + up * (_rF + 1.55 + 0.18 * sin(_t * 1.7 + float(dr["phase"])))
			+ _e2 * float(dr["lane"]))
		d.rotate_object_local(Vector3(0, 1, 0), _t * 0.9 + float(dr["phase"]))
