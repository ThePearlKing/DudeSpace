class_name SaveFormat
## How a run is laid out on disk. The game works with one flat
## dictionary; the file groups it into sections and gives every galaxy
## its own block. pack() and unpack() are exact opposites, and a key
## neither of them recognises is carried in "other" instead of dropped.

const VERSION := 2

const SECTIONS := {
	"dude": ["name", "character"],
	"world": ["galaxy", "wseed", "playtime", "zone", "zone_g", "facility_power"],
	"player": ["pos", "selected", "last_death", "has_last_death",
		"in_rocket", "in_rocket_hyper", "in_rocket_mk2", "in_rocket_nuc",
		"in_rocket_edge", "rocket_vel", "hyper_charge", "pet", "pet_g", "pet_stay"],
	"bags": ["coins", "bank_coins", "zeptobux", "bank_zepto", "hotbar", "backpack",
		"prism_pack", "universe_pack", "equip", "enchant", "caged", "floppies",
		"floppy_blanks", "fuel", "fuel_max", "jet_fuel", "jet_max", "jet_power",
		"jet_on", "has_jetpack", "has_rcs", "hyper_rockets", "engine_mk2", "wrath_ward"],
	"progress": ["score", "tut_done", "door_open", "mind_core", "ak47_recipe",
		"artifact_taken", "monolith_stage", "void_loot", "ai_blessed", "chem_manual",
		"charts_unlocked", "white_beaten", "lime_taken", "lime_wall_open",
		"harold_shelf_open"],
	"god": ["wrath", "god_peace", "god_cycles", "god_standby_until"],
	"cheats": ["cheated", "c_god", "c_fuel", "c_creative", "c_keepinv", "c_freecraft"],
	"lan": ["host_cfg", "guest_data"],
	"past": ["snaps"],
}

## Per-galaxy keys. The Milky Way's are bare ("world"); anyone else's
## carry a suffix ("world_sloom"). Longest first: "spawn_up" is not the
## spawn of a galaxy called "up".
const GALAXY_KEYS := ["spawn_up", "spawn", "world"]

static func is_packed(d: Dictionary) -> bool:
	return d.has("format") and d.has("galaxies")

static func pack(flat: Dictionary) -> Dictionary:
	var out := {"format": VERSION, "galaxies": {}}
	var left := flat.duplicate()
	for sec in SECTIONS:
		var block := {}
		for k in SECTIONS[sec]:
			if left.has(k):
				block[k] = left[k]
				left.erase(k)
		out[sec] = block
	for k in left.keys():
		var gk := _galaxy_key(str(k))
		if not gk.is_empty():
			if not out["galaxies"].has(gk[0]):
				out["galaxies"][gk[0]] = {}
			out["galaxies"][gk[0]][gk[1]] = left[k]
			left.erase(k)
	out["other"] = left
	return out

static func unpack(d: Dictionary) -> Dictionary:
	if not is_packed(d):
		return d   # the old flat layout reads as it always did
	var flat := {}
	for sec in SECTIONS:
		flat.merge(d.get(sec, {}))
	for g in d["galaxies"]:
		for base in d["galaxies"][g]:
			flat[base if g == "milky" else "%s_%s" % [base, g]] = d["galaxies"][g][base]
	flat.merge(d.get("other", {}))
	return flat

## "world_sloom" -> ["sloom", "world"]; not a galaxy key -> [].
static func _galaxy_key(k: String) -> Array:
	for base in GALAXY_KEYS:
		if k == base:
			return ["milky", base]
		if k.begins_with(base + "_"):
			return [k.trim_prefix(base + "_"), base]
	return []
