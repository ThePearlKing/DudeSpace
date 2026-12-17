class_name PlanetLooks
extends WorldPart
## Every planet material and shader.

var main: Main

## Shared GLSL noise header for planet-surface shaders.
const _NOISE_GLSL := """
float h31(vec3 p){ return fract(sin(dot(p, vec3(12.9898, 78.233, 45.164))) * 43758.5453); }
float vnoise(vec3 p){
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = h31(i), b = h31(i + vec3(1,0,0)), c = h31(i + vec3(0,1,0)), d = h31(i + vec3(1,1,0));
	float e = h31(i + vec3(0,0,1)), f2 = h31(i + vec3(1,0,1)), g = h31(i + vec3(0,1,1)), k = h31(i + vec3(1,1,1));
	return mix(mix(mix(a, b, f.x), mix(c, d, f.x), f.y),
		mix(mix(e, f2, f.x), mix(g, k, f.x), f.y), f.z);
}
float fbm(vec3 p){
	float v = 0.0; float amp = 0.5;
	for (int i = 0; i < 4; i++){ v += amp * vnoise(p); p *= 2.13; amp *= 0.5; }
	return v;
}
"""

## Earth from orbit: oceans, continents, shallows, polar ice.
func _earth_material() -> Material:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nvarying vec3 vn;\n" + _NOISE_GLSL + """
void vertex(){ vn = NORMAL; }
void fragment(){
	vec3 n = normalize(vn);
	float land = fbm(n * 3.1);
	// snowline wobbles with the terrain, not a clean latitude ring
	float caps = smoothstep(0.7, 0.82, abs(n.y) + fbm(n * 6.0 + 3.0) * 0.09);
	vec3 ocean = vec3(0.06, 0.22, 0.5);
	vec3 shallow = vec3(0.1, 0.42, 0.6);
	vec3 grass = vec3(0.18, 0.46, 0.18);
	vec3 rock = vec3(0.42, 0.38, 0.28);
	vec3 col;
	if (land > 0.52) { col = mix(grass, rock, smoothstep(0.52, 0.72, land)); }
	else { col = mix(ocean, shallow, smoothstep(0.38, 0.52, land)); }
	// SNOW with texture: bright powder over blue-shadowed drifts,
	// wind-carved bands, dark rock poking through near the snowline
	vec3 snow = mix(vec3(0.78, 0.83, 0.92), vec3(0.97, 0.98, 1.0), fbm(n * 14.0));
	snow *= 0.93 + 0.07 * sin(fbm(n * 9.0 + 5.0) * 22.0);
	float poke = smoothstep(0.55, 0.72, fbm(n * 11.0 + 7.0))
		* (1.0 - smoothstep(0.85, 0.96, abs(n.y)));
	vec3 capped;
	if (land > 0.52) {
		capped = mix(snow, rock * 0.65, poke * 0.55);
	} else {
		// polar SEA stays a sea: open water with drifting floes,
		// not a solid white lid
		float floe = smoothstep(0.55, 0.72, fbm(n * 13.0 + 2.0));
		capped = mix(col, mix(vec3(0.8, 0.88, 0.96), snow, 0.5), floe);
	}
	col = mix(col, capped, caps);
	ALBEDO = col;
	float baseR = land > 0.52 ? 0.9 : 0.25;
	ROUGHNESS = mix(baseR, land > 0.52 ? 0.55 : 0.15, caps);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

## Rocky worlds: base colour with mottled noise + optional polar caps.
func _rocky_material(color: Color, cap: float = 0.0, texscale: float = 1.0) -> Material:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nvarying vec3 vn;\nuniform vec3 base : source_color;\nuniform float capamt;\nuniform float tscale;\n" \
		+ _NOISE_GLSL + """
void vertex(){ vn = NORMAL; }
void fragment(){
	vec3 n = normalize(vn);
	float m1 = fbm(n * 7.0 * tscale);
	float m2 = fbm(n * 21.0 * tscale);
	vec3 col = base * (0.72 + 0.42 * m1 + 0.16 * m2);
	if (capamt > 0.0) {
		col = mix(col, vec3(0.95), smoothstep(0.86 - capamt * 0.1, 0.92, abs(n.y)));
	}
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("base", color)
	m.set_shader_parameter("capamt", cap)
	m.set_shader_parameter("tscale", texscale)
	return m

## `pname` lets the named worlds wear their own weather (the Great Red
## Spot, the polar hexagon); anything else falls back to generic bands.
func _planet_material(kind: String, color: Color, pname: String = "") -> Material:
	match kind:
		"eughe":
			# the cold core: grey rock under old frost. The rainbow is
			# in the ice standing on it, never in the planet.
			return Eughe.core_material()
		"florgus":
			# Ex23 Florgus is the same stuff as the continents, drier
			return Eughe.slime_material(true)
		"pixel", "datamosh", "wob", "contrast":
			return ShaderLib.make(kind, color)
		"dude":
			# the title screen's motherboard face, on a real planet:
			# copper traces cell by cell, glowing pads, pulsing
			var dsh := Shader.new()
			dsh.code = "shader_type spatial;\nuniform vec3 base : source_color;\n" \
				+ "uniform float clk = 1.0;\n" \
				+ preload("res://scripts/ui/title.gd")._TP_NOISE + """
void fragment(){
	vec3 n = normalize(vn);
	vec3 cell = floor(n * 9.0);
	vec3 f = fract(n * 9.0);
	float h = fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	float tr = 0.0;
	if (h < 0.34) { tr = step(abs(f.y - 0.5), 0.06); }
	else if (h < 0.67) { tr = step(abs(f.x - 0.5), 0.06); }
	else { tr = max(step(abs(f.x - 0.5), 0.06) * step(f.y, 0.5),
		step(abs(f.y - 0.5), 0.06) * step(f.x, 0.5)); }
	float pad = step(length(f.xy - vec2(0.5)), 0.11);
	vec3 board = base * (0.5 + 0.25 * fbm(n * 7.0));
	vec3 copper = vec3(0.85, 0.55, 0.2);
	vec3 col = mix(board, copper, clamp(tr, 0.0, 1.0) * 0.9);
	float pulse = 0.5 + 0.5 * sin(TIME * 2.0 * clk + h * 12.0);
	// CURRENT: bright packets racing along the traces -- the visible
	// heartbeat the OVERCLOCK lever actually changes (x0.3 / x1 / x3)
	float lane = (h < 0.34) ? f.x : ((h < 0.67) ? f.y : f.x + f.y);
	float cur = tr * smoothstep(0.12, 0.0,
		abs(fract(lane * 2.0 - TIME * 0.8 * clk + h * 7.0) - 0.5));
	ALBEDO = col;
	EMISSION = vec3(0.3, 1.0, 0.5) * pad * (0.5 + pulse)
		+ copper * tr * 0.15
		+ vec3(1.0, 0.85, 0.3) * cur * (0.9 + 0.6 * pulse);
	METALLIC = tr * 0.7;
	ROUGHNESS = 0.5;
}
"""
			var dm9 := ShaderMaterial.new()
			dm9.shader = dsh
			dm9.set_shader_parameter("base", Vector3(color.r, color.g, color.b))
			return dm9
		"earth":
			return _earth_material()
		"luna", "mercury":
			# honest rock. the blinding-lamp moon experiment looked like a
			# glowing egg with craters -- reverted
			return _rocky_material(color)
		"harold":
			# big planet, small grain: 6x tighter noise so the rock still
			# reads as rock with your face against it
			return _rocky_material(color, 0.0, 6.0)
		"ocean":
			# open water all the way around: rolling swell, TRANSPARENT --
			# you can see the deep from orbit. There is no land up here.
			var osh := Shader.new()
			osh.code = preload("res://scripts/ui/title.gd")._TP_NOISE + """
uniform vec3 base : source_color;
void fragment(){
	vec3 n = normalize(vn);
	float sw = fbm(n * 6.0 + vec3(TIME * 0.05, 0.0, TIME * 0.03));
	float sw2 = fbm(n * 17.0 - vec3(0.0, TIME * 0.08, 0.0));
	vec3 deep = base * 0.45;
	vec3 watercol = mix(deep, base * 1.25, sw * 0.7 + sw2 * 0.3);
	float foam = smoothstep(0.72, 0.82, sw2);
	watercol = mix(watercol, vec3(0.85, 0.95, 1.0), foam * 0.35);
	if (FRONT_FACING) {
		// from OUTSIDE: honest blue-fog water -- translucent, deep-
		// tinted, foam riding the swell. (the wobble lives on the
		// fullscreen underwater effect, where it belongs)
		ALBEDO = watercol;
		ALPHA = 0.66;
	} else {
		// from UNDERNEATH: invisible until YOU are submerged, then a
		// ceiling of long smooth light-waves
		float wave = (0.5 + 0.5 * sin(n.x * 42.0 + n.y * 17.0 + TIME * 1.4))
			* (0.5 + 0.5 * sin(n.z * 36.0 - TIME * 1.1));
		ALBEDO = watercol * 0.25 * submerged
			+ vec3(0.10, 0.14, 0.18) * wave * submerged;
		ALPHA = clamp((0.12 + 0.3 * wave) * submerged, 0.0, 0.6);
	}
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	EMISSION = base * 0.05;
}
"""
			osh.code = "shader_type spatial;\nrender_mode cull_disabled;\n" \
				+ "uniform float submerged = 0.0;\n" \
				+ osh.code
			var om9 := ShaderMaterial.new()
			om9.shader = osh
			om9.set_shader_parameter("base", Vector3(color.r, color.g, color.b))
			main.sky._ocean_mats.append(om9)
			return om9
		"rogue":
			# Harold's rock gone WRONG: bone-grey crags like the old man,
			# but shadow bands crawl the surface, pale veins flicker like
			# something under the crust is thinking, and every so often
			# the whole face goes a shade too white
			var rsh := Shader.new()
			rsh.code = "shader_type spatial;\n" \
				+ "uniform vec3 base : source_color;\n" \
				+ preload("res://scripts/ui/title.gd")._TP_NOISE + """
void fragment(){
	vec3 n = normalize(vn);
	float rock = fbm(n * 9.0);
	float crag = fbm(n * 26.0);
	vec3 col = base * (0.3 + 0.45 * rock + 0.18 * crag);
	// frozen shadow bands: painted on the bone, going nowhere
	float band = 0.5 + 0.5 * sin(n.y * 6.0 + n.x * 3.0 + fbm(n * 3.0) * 2.0);
	col *= 0.68 + 0.32 * band;
	// dead pale veins, faint and still
	float vein = smoothstep(0.48, 0.5, abs(fract(fbm(n * 5.0) * 7.0) - 0.5));
	col = mix(col, vec3(0.82, 0.8, 0.76), (1.0 - vein) * 0.18);
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
"""
			var rgm9 := ShaderMaterial.new()
			rgm9.shader = rsh
			rgm9.set_shader_parameter("base", Vector3(color.r, color.g, color.b))
			return rgm9
		"ice":
			# glacial: saturated blue with a frosty sheen
			var im2 := _rocky_material(Color("#5ab4f2"))
			if im2 is StandardMaterial3D:
				im2.roughness = 0.35
				im2.metallic = 0.15
			return im2
		"mars":
			return _rocky_material(color, 1.0)
		"venus":
			# Venus from orbit is nothing but cloud: slow cream-and-sulfur
			# swirls, fully opaque, faintly glowing with trapped heat
			var vsh := Shader.new()
			vsh.code = "shader_type spatial;\nvarying vec3 vn;\n" + _NOISE_GLSL + """
void fragment(){
	vec3 n = normalize(vn);
	float sw = fbm(n * 4.0 + vec3(fbm(n * 2.0 + TIME * 0.008)) * 1.4);
	float band = sin(n.y * 9.0 + sw * 4.0) * 0.5 + 0.5;
	vec3 cream = vec3(0.93, 0.85, 0.62);
	vec3 sulfur = vec3(0.78, 0.62, 0.3);
	ALBEDO = mix(sulfur, cream, band * 0.7 + sw * 0.3);
	EMISSION = vec3(0.25, 0.15, 0.02) * (0.3 + sw * 0.4);
	ROUGHNESS = 0.6;
}
void vertex(){ vn = NORMAL; }
"""
			var vm := ShaderMaterial.new()
			vm.shader = vsh
			return vm
		"gas":
			# THE REAL ONES, stylised: belts and zones alternate in their
			# own colours and stream in OPPOSITE directions, cloud
			# filaments stretch along each band, the shear lines curl, and
			# each world wears the feature it is actually known for --
			# Jupiter's Great Red Spot, Saturn's polar hexagon, Neptune's
			# dark spot and methane cirrus, Uranus' near-blank haze.
			var sh := Shader.new()
			sh.code = "shader_type spatial;\nrender_mode shadows_disabled;\n" \
				+ "uniform vec3 base : source_color;\n" \
				+ "uniform vec3 zone_c : source_color;\n" \
				+ "uniform vec3 belt_c : source_color;\n" \
				+ "uniform vec3 spot_c : source_color;\n" \
				+ "uniform float bands_n;\nuniform float turb;\n" \
				+ "uniform float spot_on;\nuniform float spot_lat;\n" \
				+ "uniform float spot_lon;\nuniform float spot_r;\n" \
				+ "uniform float hex_on;\nuniform float cirrus;\n" \
				+ "uniform float style;\nuniform float glow_amt;\n" \
				+ _NOISE_GLSL + """
float hashf(float x){ return fract(sin(x * 127.1) * 43758.5453); }
float gband(float lat, float c, float w){
	float d = (lat - c) / w;
	return exp(-d * d);
}

// where the DARK belts actually sit, per world, in radians of latitude.
// returns 0 = pale zone, 1 = dark belt. this is what makes each giant
// look like itself instead of like evenly spaced wallpaper.
float belts(float lat, float st){
	if (st < 0.5) {
		// Jupiter: wide pale equatorial zone, the two big equatorial
		// belts either side of it, then the temperate belts
		return clamp(gband(lat, 0.21, 0.085) * 1.0
			+ gband(lat, -0.26, 0.10) * 1.0
			+ gband(lat, 0.47, 0.055) * 0.75
			+ gband(lat, -0.55, 0.06) * 0.75
			+ gband(lat, 0.72, 0.05) * 0.5
			+ gband(lat, -0.75, 0.05) * 0.5, 0.0, 1.0);
	} else if (st < 1.5) {
		// Saturn: the same architecture, far softer and lower contrast
		return clamp(gband(lat, 0.24, 0.12) * 0.75
			+ gband(lat, -0.28, 0.13) * 0.75
			+ gband(lat, 0.55, 0.08) * 0.5
			+ gband(lat, -0.60, 0.08) * 0.5, 0.0, 1.0);
	} else if (st < 2.5) {
		// Uranus: essentially featureless, one faint polar collar
		return clamp(gband(lat, 0.62, 0.22) * 0.35
			+ gband(lat, -0.55, 0.25) * 0.25, 0.0, 1.0);
	} else if (st < 3.5) {
		// Neptune: a dark equatorial belt and two bright polar collars
		return clamp(gband(lat, 0.0, 0.20) * 0.85
			+ gband(lat, -0.62, 0.12) * 0.45
			+ gband(lat, 0.66, 0.12) * 0.45, 0.0, 1.0);
	}
	if (st < 4.5) {
		// Joule: tight fast jets, many of them, and a wide dark
		// equatorial belt where the glow comes from
		return clamp(gband(lat, 0.0, 0.16) * 0.9
			+ gband(lat, 0.34, 0.07) * 0.8
			+ gband(lat, -0.38, 0.07) * 0.8
			+ gband(lat, 0.66, 0.05) * 0.6
			+ gband(lat, -0.70, 0.05) * 0.6, 0.0, 1.0);
	}
	// anonymous giant: rhythmic, but still uneven
	return clamp(gband(lat, 0.18, 0.11) + gband(lat, -0.30, 0.12) * 0.9
		+ gband(lat, 0.60, 0.07) * 0.7 + gband(lat, -0.66, 0.07) * 0.7,
		0.0, 1.0);
}

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float t = TIME;
	vec3 white = vec3(1.0, 0.98, 0.95);
	float lat = asin(clamp(n.y, -1.0, 1.0));
	float lon = atan(n.z, n.x);
	// --- the named storm, and the way it drags the flow around itself
	float eye = 0.0; float spin = 0.0; float wall = 0.0;
	if (spot_on > 0.5) {
		vec2 d = vec2((lon - spot_lon) * cos(lat), (lat - spot_lat) * 2.0);
		float r = length(d) / spot_r;
		eye = smoothstep(1.15, 0.2, r);
		float ang = atan(d.y, d.x) + (1.0 - r) * 4.0 + t * 0.05;
		spin = 0.5 + 0.5 * sin(ang * 2.0 + r * 5.0);
		wall = smoothstep(0.6, 0.98, r) * smoothstep(1.18, 0.98, r);
		// the belts bend AROUND the oval instead of running through it
		lon += -d.y * eye * 0.5;
		lat += d.x * eye * 0.18;
	}
	// --- belts and zones: FEW and WIDE, with soft gradients between
	// them. bands are not evenly spaced either -- the latitude axis is
	// warped so some belts are fat and some are thin, like the real one
	float latw = lat + 0.16 * sin(lat * 2.7) + 0.07 * sin(lat * 5.3 + 1.2);
	float bandf = latw * bands_n;
	float id = floor(bandf);
	float fb = fract(bandf);
	float h = hashf(id * 3.7);
	float hn = hashf((id + 1.0) * 3.7);
	float dirb = mod(id, 2.0) < 0.5 ? 1.0 : -1.0;
	float u = lon + dirb * t * 0.004 * (0.5 + h);
	// filaments: noise stretched long in longitude, thin in latitude
	float fil = fbm(vec3(u * 1.5, latw * 13.0, h * 9.0));
	float fine = fbm(vec3(u * 3.8, latw * 30.0, h * 3.0));
	// the band profile is a smooth wave, not a step: belt fades into
	// zone over a third of the band, and the noise ruffles the boundary
	// the belts sit where that world's belts really sit; the filament
	// noise only ruffles their edges
	float prof = belts(lat + (fil - 0.5) * 0.045, style);
	float belt_amt = 1.0 - smoothstep(0.10, 0.75, prof);
	vec3 col = mix(belt_c, zone_c, belt_amt);
	// each band leans its own way in tone, blended into its neighbour so
	// no seam is ever a drawn line
	float lean = mix(h, hn, smoothstep(0.0, 1.0, fb)) - 0.5;
	col = mix(col, mix(col, white, 0.30), clamp(lean, 0.0, 0.5) * turb);
	col *= 1.0 - clamp(-lean, 0.0, 0.5) * 0.22 * turb;
	// layers INSIDE the band: bright filaments, darker lanes, fine grain
	col = mix(col, mix(col, white, 0.5), smoothstep(0.45, 0.9, fil) * 0.45 * turb);
	col = mix(col, col * 0.86, smoothstep(0.5, 0.15, fil) * 0.4 * turb);
	col = mix(col, mix(col, white, 0.28), smoothstep(0.6, 0.92, fine) * 0.28 * turb);
	// where two jets shear past each other the boundary curls
	float shear = 1.0 - abs(prof - 0.42) * 2.4;
	float curl = fbm(vec3(u * 4.0 + fil * 2.4, latw * 22.0, 7.0));
	float ripple = smoothstep(0.6, 1.0, shear)
		* (0.5 + 0.5 * sin(u * 16.0 + curl * 8.0));
	col = mix(col, mix(col * 0.88, white, ripple * 0.45),
		smoothstep(0.55, 1.0, shear) * 0.4 * turb);
	// --- Saturn's hexagon: the polar jet is a six-sided standing wave
	if (hex_on > 0.5) {
		float pl = (1.5708 - lat) / 0.42;           // 0 at the north pole
		float th = lon + t * 0.01;
		float hexr = cos(0.5236) / cos(mod(th, 1.0472) - 0.5236);
		float edge = abs(pl - hexr * 0.62);
		float hexline = smoothstep(0.16, 0.0, edge);
		float inside = smoothstep(0.03, -0.08, pl - hexr * 0.62);
		// smoothstep(1.30, 1.02, lat) reads ZERO at the pole -- the mask
		// has to RISE toward it, not fall away from it
		float polar = smoothstep(1.00, 1.28, lat);
		col = mix(col, mix(belt_c * 0.7, base, 0.35), inside * polar * 0.85);
		col = mix(col, mix(white, zone_c, 0.15), hexline * polar);
		// the eye sitting at the centre of the hexagon
		col = mix(col, mix(belt_c, vec3(0.0), 0.4),
			smoothstep(0.18, 0.0, pl) * polar);
	}
	// --- Neptune's methane cirrus: bright streaks ABOVE the bands
	if (cirrus > 0.01) {
		float cf = fbm(vec3(lon * 2.2 + t * 0.02, lat * 9.0, 4.0));
		float streak = smoothstep(0.62, 0.9, cf)
			* smoothstep(0.15, 0.45, abs(lat));
		col = mix(col, white, streak * cirrus);
	}
	// --- the spot, painted on top of the band it rides
	if (spot_on > 0.5) {
		vec3 eyecol = mix(spot_c, mix(spot_c, white, 0.55), spin * 0.7);
		col = mix(col, eyecol, eye * 0.95);
		col = mix(col, mix(spot_c, vec3(0.0), 0.35), wall * eye * 0.5);
	}
	// polar hoods (Saturn keeps its own, above)
	float pole = smoothstep(0.78, 1.15, abs(lat));
	col = mix(col, mix(base, white, 0.45), pole * 0.55 * (1.0 - hex_on * 0.7));
	// --- Joule's glow: the shear lines themselves are luminous, and the
	// poles carry aurorae that ripple on their own clock
	vec3 glow = vec3(0.0);
	if (glow_amt > 0.01) {
		float veins = smoothstep(0.55, 1.0, shear) * (0.35 + 0.65 * ripple);
		glow += mix(zone_c, white, 0.35) * veins * glow_amt;
		float aur = smoothstep(0.85, 1.25, abs(lat))
			* (0.45 + 0.55 * fbm(vec3(lon * 3.0 + t * 0.06, abs(lat) * 8.0, 2.0)));
		glow += mix(zone_c, vec3(0.6, 1.0, 0.8), 0.5) * aur * glow_amt * 1.4;
	}
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = col + glow * 0.35;
	EMISSION = base * fres * 0.5 + glow;
	ROUGHNESS = 0.9;
}
"""
			var m := ShaderMaterial.new()
			m.shader = sh
			m.set_shader_parameter("base", color)
			# defaults: an anonymous giant, banded off its own colour
			var zone: Color = color.lightened(0.42)
			var belt: Color = color.darkened(0.34)
			var spot: Color = color.lightened(0.1)
			var bands_n := 5.0
			var turb := 0.85
			var spot_on := 0.0
			var spot_lat := -0.35
			var spot_lon := 1.4
			var spot_r := 0.45
			var hex_on := 0.0
			var cirrus := 0.0
			var style := 5.0
			var glow_amt := 0.0
			match pname:
				"Jupiter":
					# cream zones, ochre belts, and the Great Red Spot
					# riding the southern equatorial belt
					zone = Color("#efdcb4")
					belt = Color("#a4703f")
					spot = Color("#c9543a")
					bands_n = 6.5
					style = 0.0
					turb = 1.0
					spot_on = 1.0
					spot_lat = -0.36
					spot_lon = 1.4
					spot_r = 0.5
				"Saturn":
					# soft butter bands, very little contrast, and the
					# hexagon standing over the north pole
					zone = Color("#f3e3bb")
					belt = Color("#c9a768")
					bands_n = 5.5
					style = 1.0
					turb = 0.5
					hex_on = 1.0
				"Uranus":
					# famously featureless: haze over the faintest banding
					zone = Color("#bdeeeb")
					belt = Color("#8fd6d4")
					bands_n = 3.0
					style = 2.0
					turb = 0.16
				"Joule":
					# green, luminous, and busier than anything in Sol
					zone = Color("#7dffb8")
					belt = Color("#166b4a")
					spot = Color("#b6ff6a")
					bands_n = 7.0
					turb = 0.95
					style = 4.0
					glow_amt = 1.0
					spot_on = 1.0
					spot_lat = -0.22
					spot_lon = 1.4
					spot_r = 0.4
				"Neptune":
					# deep blue, white methane cirrus, and the dark spot
					zone = Color("#6f92f0")
					belt = Color("#2b4bb4")
					spot = Color("#16224f")
					bands_n = 4.5
					style = 3.0
					turb = 0.55
					cirrus = 0.55
					spot_on = 1.0
					spot_lat = 0.34
					spot_lon = 1.45
					spot_r = 0.34
			m.set_shader_parameter("zone_c", zone)
			m.set_shader_parameter("belt_c", belt)
			m.set_shader_parameter("spot_c", spot)
			m.set_shader_parameter("bands_n", bands_n)
			m.set_shader_parameter("turb", turb)
			m.set_shader_parameter("spot_on", spot_on)
			m.set_shader_parameter("spot_lat", spot_lat)
			m.set_shader_parameter("spot_lon", spot_lon)
			m.set_shader_parameter("spot_r", spot_r)
			m.set_shader_parameter("hex_on", hex_on)
			m.set_shader_parameter("cirrus", cirrus)
			m.set_shader_parameter("style", style)
			m.set_shader_parameter("glow_amt", glow_amt)
			return m
		"wireframe":
			# dark base; real polygon edges added as an overlay in _build_body
			return _unshaded(Color("#020308"), 1.0)
		"blind":
			return _unshaded(Color.WHITE, 4.0)
		"sun":
			# a star SURFACE: churning fire cells, hot rising plumes
			var ssh := Shader.new()
			ssh.code = "shader_type spatial;\nrender_mode unshaded;\nvarying vec3 vn;\nuniform vec3 base : source_color;\n" \
				+ _NOISE_GLSL + """
void vertex(){ vn = NORMAL; }
void fragment(){
	vec3 n = normalize(vn);
	float f1 = fbm(n * 4.0 + vec3(TIME * 0.10, TIME * 0.07, 0.0));
	float f2 = fbm(n * 9.0 - vec3(0.0, TIME * 0.16, TIME * 0.09));
	float cells = f1 * 0.6 + f2 * 0.4;
	// limb darkening, like a real photosphere: the centre of the disc
	// BLOWS OUT white-hot, the edge cools toward the star's colour
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec3 hot = mix(base, vec3(1.0), 0.85);
	vec3 cool = base * 0.7;
	vec3 surf = mix(cool, hot, smoothstep(0.3, 0.75, cells));
	surf = mix(surf, vec3(1.0), pow(facing, 2.0) * 0.7);
	ALBEDO = surf;
	EMISSION = surf * (4.8 + pow(facing, 2.0) * 8.0 + cells * 2.4);
}
"""
			var smm := ShaderMaterial.new()
			smm.shader = ssh
			smm.set_shader_parameter("base", color)
			return smm
		"lava":
			# Sanus: charred crust laced with glowing lava veins
			var lsh := Shader.new()
			lsh.code = "shader_type spatial;\nvarying vec3 vn;\n" + _NOISE_GLSL + """
void vertex(){ vn = NORMAL; }
void fragment(){
	vec3 n = normalize(vn);
	float rock = fbm(n * 6.0);
	float vein = abs(fbm(n * 9.0 + 3.7) - 0.5);
	float glow = 1.0 - smoothstep(0.02, 0.09, vein);
	vec3 crust = mix(vec3(0.12, 0.04, 0.03), vec3(0.3, 0.1, 0.06), rock);
	ALBEDO = mix(crust, vec3(1.0, 0.35, 0.05), glow * 0.8);
	EMISSION = vec3(1.0, 0.3, 0.02) * glow * (1.6 + sin(TIME * 2.0 + rock * 12.0) * 0.5);
	ROUGHNESS = 0.9;
}
"""
			var lmm := ShaderMaterial.new()
			lmm.shader = lsh
			return lmm
		"volcanic":
			# Extroma: Io's ugly cousin -- sulfur blotches, scorch rings,
			# orange cracks bleeding heat between them
			var xsh := Shader.new()
			xsh.code = "shader_type spatial;\nvarying vec3 vn;\n" + _NOISE_GLSL + """
void vertex(){ vn = NORMAL; }
void fragment(){
	vec3 n = normalize(vn);
	float blotch = fbm(n * 5.0);
	float spots = fbm(n * 12.0 + 7.0);
	float crack = abs(fbm(n * 8.0 + 19.0) - 0.5);
	float glow = 1.0 - smoothstep(0.015, 0.06, crack);
	vec3 sulfur = vec3(0.85, 0.72, 0.25);
	vec3 olive = vec3(0.55, 0.5, 0.2);
	vec3 scorch = vec3(0.25, 0.16, 0.1);
	vec3 col = mix(olive, sulfur, blotch);
	col = mix(col, scorch, smoothstep(0.6, 0.75, spots));
	ALBEDO = mix(col, vec3(1.0, 0.4, 0.05), glow * 0.6);
	EMISSION = vec3(1.0, 0.3, 0.02) * glow * 0.9;
	ROUGHNESS = 0.95;
}
"""
			var xmm := ShaderMaterial.new()
			xmm.shader = xsh
			return xmm
		"varnisol":
			# grassland + darker forest patches + dirt scars + snow poles
			var gsh := Shader.new()
			gsh.code = "shader_type spatial;\nvarying vec3 vn;\n" + _NOISE_GLSL + """
void vertex(){ vn = NORMAL; }
void fragment(){
	vec3 n = normalize(vn);
	float g = fbm(n * 4.0);
	float f = fbm(n * 8.0 + 11.0);
	vec3 grass = vec3(0.24, 0.52, 0.2);
	vec3 forest = vec3(0.1, 0.3, 0.12);
	vec3 dirt = vec3(0.42, 0.34, 0.22);
	vec3 col = mix(grass, forest, smoothstep(0.5, 0.62, f));
	col = mix(col, dirt, smoothstep(0.62, 0.75, g));
	col = mix(col, vec3(0.93, 0.95, 1.0), smoothstep(0.8, 0.88, abs(n.y)));
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
"""
			var gmm := ShaderMaterial.new()
			gmm.shader = gsh
			return gmm
		"blackhole":
			var bm := StandardMaterial3D.new()
			bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			bm.albedo_color = Color.BLACK
			return bm
		_:
			return _surface_material(kind, color)

## Lit procedural surface texture for ordinary planets.
func _surface_material(kind: String, color: Color) -> ShaderMaterial:
	var style := "rock"
	match kind:
		"home": style = "crystal"
		"sand": style = "sand"
		"life": style = "organic"
	var sh := Shader.new()
	sh.code = _surface_shader(style)
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("base", Vector3(color.r, color.g, color.b))
	return mat

func _surface_shader(style: String) -> String:
	var head := "shader_type spatial;\nuniform vec3 base;\nfloat h(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5);}\n"
	match style:
		"crystal":
			return head + "void fragment(){\n vec2 uv=UV*24.0; vec2 c=floor(uv); vec2 f=fract(uv);\n float tri=step(f.x+f.y,1.0);\n float sh=mix(0.7,1.1,h(c+tri*0.5));\n float edge=smoothstep(0.0,0.05,abs(f.x+f.y-1.0));\n ALBEDO=base*sh*mix(0.55,1.0,edge);\n METALLIC=0.35; ROUGHNESS=0.3;\n}"
		"sand":
			return head + "void fragment(){\n vec2 uv=UV*vec2(70.0,70.0);\n float grain=h(floor(uv));\n float dune=sin(UV.y*44.0+sin(UV.x*11.0)*3.0)*0.5+0.5;\n ALBEDO=base*(0.82+0.18*grain)*(0.85+0.15*dune);\n ROUGHNESS=0.95;\n}"
		"organic":
			return head + "void fragment(){\n vec2 uv=UV*18.0;\n float n=h(floor(uv))*0.5+h(floor(uv*2.3))*0.5;\n ALBEDO=mix(base*0.55,base*1.25,n);\n ROUGHNESS=0.8;\n}"
	return head + "void fragment(){\n vec2 uv=UV*30.0;\n float n=h(floor(uv))*0.6+h(floor(uv*0.5))*0.4;\n ALBEDO=base*(0.65+0.5*n);\n METALLIC=0.2; ROUGHNESS=0.7;\n}"

func _wireframe_overlay(parent: Node3D, sphere: SphereMesh) -> void:
	var faces := sphere.get_faces()
	var pts := PackedVector3Array()
	for i in range(0, faces.size(), 3):
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		pts.append(a); pts.append(b)
		pts.append(b); pts.append(c)
		pts.append(c); pts.append(a)
	var am := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	am.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color("#12ff9a")
	mat.emission_energy_multiplier = 3.0
	mat.albedo_color = Color("#12ff9a")
	mi.material_override = mat
	parent.add_child(mi)

func _unshaded(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m

func _shader_code(kind: String) -> String:
	match kind:
		"pixel":
			return "shader_type spatial;\nvoid fragment(){\n vec3 q=floor(VERTEX*0.7);\n float n=fract(sin(dot(q,vec3(12.9898,78.233,37.719)))*43758.5453);\n vec3 c=vec3(step(0.5,n),step(0.33,fract(n*3.0)),step(0.66,fract(n*7.0)));\n ALBEDO=c; EMISSION=c*0.4;\n}"
		"datamosh":
			return "shader_type spatial;\nvoid fragment(){\n float t=TIME;\n float band=floor(VERTEX.y*4.0+t*6.0);\n float g=fract(sin(band)*43758.5453);\n vec3 c=vec3(fract(VERTEX.x*0.3+t),g,fract(VERTEX.z*0.3-t));\n if(g>0.7){c=vec3(1.0)-c;}\n ALBEDO=c; EMISSION=c*0.6;\n}"
		"wireframe":
			return "shader_type spatial;\nvoid fragment(){\n vec2 gr=abs(fract(UV*40.0)-0.5);\n float line=1.0-smoothstep(0.0,0.05,min(gr.x,gr.y));\n ALBEDO=vec3(0.02); EMISSION=vec3(0.1,0.9,0.5)*line;\n}"
		"contrast":
			return "shader_type spatial;\nvoid fragment(){\n float v=step(0.5,fract(VERTEX.y*0.15+VERTEX.x*0.1));\n ALBEDO=vec3(v); EMISSION=vec3(v);\n}"
	return "shader_type spatial;\nvoid fragment(){ ALBEDO=vec3(0.5); }"

# -------------------------------------------------------------- content
