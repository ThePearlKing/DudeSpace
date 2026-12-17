extends Node
## The save system, put through everything that used to lose a world.
## Run through tests/run.sh, which gives it a throwaway user folder.

const A := 7
const B := 8
var failed := 0
var watching := false
var file_before := ""

func check(what: String, ok: bool) -> void:
	print("SAVETEST %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failed += 1

func _ready() -> void:
	if OS.get_environment("DUDE_TEST") == "":
		print("SAVETEST refused: run it with tests/run.sh, never on real saves")
		get_tree().quit(1)
		return
	if has_meta("second_half"):
		return
	_files()
	_importer()
	_sessions()
	# the rest needs a real world: hand over to a copy that outlives this scene
	var w := Node.new()
	w.set_script(get_script())
	w.set_meta("second_half", true)
	w.set("failed", failed)
	get_tree().root.add_child.call_deferred(w)
	w.ready.connect(w.call.bind("_load_a_world"))

func _put(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _run(world: Array) -> Dictionary:
	return {"name": "T", "character": {"color": "ff0000", "shader": "none"},
		"coins": 41.0, "pos": [1500.0, 2000.0, -900.0], "spawn": [1.0, 2.0, 3.0],
		"spawn_up": [0.0, 1.0, 0.0], "world": world, "galaxy": "milky",
		"world_sloom": [{"id": "chest", "pos": [0.5, 1.0, 2.0]}], "spawn_sloom": [4.0, 5.0, 6.0],
		"spawn_up_sloom": [0.0, 0.0, 1.0], "wseed": 99.0, "playtime": 5000.0,
		"something_new": {"kept": true}}

func _files() -> void:
	var run := _run([{"id": "chest", "pos": [1.0, 50.0, 2.0], "up": [0.0, 1.0, 0.0]}])
	check("layout packs and unpacks to the same thing",
		SaveFormat.unpack(SaveFormat.pack(run)) == run)
	var p := "user://worlds/t.json"
	check("write and read back", SaveFile.write(p, run) and SaveFile.read(p) == run)
	check("no side file left over", not FileAccess.file_exists(p + ".tmp"))
	SaveFile.back_up(p)
	var whole := FileAccess.get_file_as_string(p)
	_put(p, whole.left(whole.length() / 2))
	check("a torn file falls back to its backup", SaveFile.read(p) == run)
	SaveFile.back_up(p)
	check("a torn file never replaces a good backup", SaveFile.read(p) == run)
	_put(p + ".bak", "")
	check("nothing readable is reported as nothing", SaveFile.read(p).is_empty())
	DirAccess.remove_absolute(p)
	DirAccess.remove_absolute(p + ".bak")

func _importer() -> void:
	DirAccess.make_dir_recursive_absolute("user://saves")
	var old := '{"coins":12,"name":"a \\"b\\" , {c} [","pos":[-0.000318962498567998,8.74566394486465e-05,1],"world":[{"id":"chest","t":"}],"}],"world_sloom":[],"spawn":[1,2,3],"odd":null}'
	_put("user://saves/save_70.json", old)
	_put("user://saves/save_71.json", old.left(40))
	_put("user://saves/save_70.json.mybackup", old)
	var r := SaveImporter.run("user://worlds")
	var text := FileAccess.get_file_as_string("user://worlds/world_70.json")
	check("old save converted", "save_70.json" in r["ok"])
	check("numbers carried digit for digit",
		text.contains("[-0.000318962498567998,8.74566394486465e-05,1]"))
	check("every value survived", SaveImporter._unjoin(text) == SaveImporter.split(old))
	check("damaged old save left alone and reported", "save_71.json" in r["failed"]
		and not FileAccess.file_exists("user://worlds/world_71.json"))
	check("hand-made backups archived",
		FileAccess.file_exists("user://worlds/archive/world_70.json.mybackup"))
	check("old folder untouched", FileAccess.get_file_as_string("user://saves/save_70.json") == old)
	DirAccess.remove_absolute("user://worlds/world_70.json")
	SaveImporter.run("user://worlds")
	check("a deleted world stays deleted", not FileAccess.file_exists("user://worlds/world_70.json"))

func _sessions() -> void:
	SaveFile.write(Save.slot_path(A), _run([{"id": "chest", "pos": [1.0, 50.0, 2.0], "up": [0.0, 1.0, 0.0]}]))
	Save.load_slot(A)
	Save.set_world([{"id": "chest"}])
	Save.new_slot(B, {"color": "00ff00", "shader": "none"}, "fresh")
	check("a new world starts with nobody else's things",
		Save.world_objs.is_empty() and not Save._world_set)
	Game.god_restrained_until = 99999.0
	Game.begin_run()
	check("a new world is not under the last one's timers", Game.god_restrained_until == 0.0)

func _load_a_world() -> void:
	Save.load_slot(A)
	file_before = FileAccess.get_file_as_string(Save.slot_path(A))
	watching = true
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _process(_d: float) -> void:
	if not watching:
		return
	if Main.here == null or not Main.here.world_up:
		Save.save_progress()   # anything at all asking to save mid-load
		return
	watching = false
	_world_is_up()

func _world_is_up() -> void:
	check("nothing was written while the world was loading",
		FileAccess.get_file_as_string(Save.slot_path(A)) == file_before)
	var pl := Main.here._player
	check("woke up where the save said",
		pl.global_position.distance_to(Vector3(1500, 2000, -900)) < 5.0)
	check("coins restored", Inventory.coins == 41)
	Save.save_progress()   # before any autosave has reported a position
	check("a milestone save keeps the position", Save._progress["pos"] == [1500.0, 2000.0, -900.0])
	# two machines wired together beside an object this build cannot make
	var odd := {"id": "from_the_future", "pos": [0.0, 0.0, 0.0], "data": "keep me"}
	Main.here.saver._unrestored = [odd]
	var made: Array = []
	for i in 2:
		var g := EMachines.Generator.new()
		Main.here.add_child(g)
		g.set_meta("placed_id", "generator")
		g.global_position = Vector3(float(i) * 4.0, 60, 0)
		made.append(g)
	made[0].connect_wire(made[1], "power")
	var list := Main.here.saver.collect_world()
	var from := {}
	for e in list:
		if str(e.get("id", "")) == "generator" and not (e["wires"] as Array).is_empty():
			from = e
	var at: int = from["wires"][0][0] if not from.is_empty() else -1
	check("a wire still points at the right machine",
		at >= 0 and str(list[at]["id"]) == "generator" and list[at] != from)
	check("the unknown object is still carried", odd in list)
	Main.here.saver.save_now()
	var on_disk := SaveFile.read(Save.slot_path(A))
	check("the other galaxy rode along", (on_disk["world_sloom"] as Array).size() == 1)
	check("unfamiliar settings are not invented or lost mid-file", on_disk.has("wseed"))
	Save.delete_slot(A)
	Main.here.saver.save_now()
	check("an erased world is not autosaved back", not Save.slot_exists(A))
	print("SAVETEST done, %d failed" % failed)
	get_tree().quit(1 if failed > 0 else 0)
