class_name SaveImporter
## Brings saves from the old user://saves folder into user://worlds.
## The old folder is only ever READ. Every converted file is read back
## off the disk and compared with the original; one that does not match
## to the character is thrown away and reported. Each old file is done
## once, so deleting a world does not bring it back next launch.

const OLD_DIR := "user://saves"
const ARCHIVE := "archive"
const LEDGER := "imported.json"

## Returns what happened: {"ok": [names], "failed": [names]}.
static func run(new_dir: String) -> Dictionary:
	var report := {"ok": [], "failed": []}
	var old := DirAccess.open(OLD_DIR)
	if old == null:
		return report
	var ledger_path := new_dir.path_join(LEDGER)
	var done := {}
	if FileAccess.file_exists(ledger_path):
		done = SaveFile.parse(FileAccess.get_file_as_string(ledger_path))
	for f in old.get_files():
		if done.has(f):
			continue
		var target := new_dir.path_join(_new_name(f))
		if FileAccess.file_exists(target):
			continue   # never over the top of something already there
		var good := _copy_exact(OLD_DIR.path_join(f), target) if f.ends_with(".png") \
			else _convert(OLD_DIR.path_join(f), target)
		if good:
			done[f] = target.get_file()
			report["ok"].append(f)
		else:
			report["failed"].append(f)
			push_error("save import: %s was left alone, it could not be converted" % f)
	if not report["ok"].is_empty():
		SaveFile._write_text(ledger_path, JSON.stringify(done, "\t"))
	return report

## save_4.json -> world_4.json. Hand-made backups with other endings go
## in the archive, where the game does not list them.
static func _new_name(f: String) -> String:
	var n := f.replace("save_", "world_")
	if f.ends_with(".json") or f.ends_with(".json.bak") or f.ends_with("_paint.png"):
		return n
	return ARCHIVE.path_join(n)

## The values are MOVED, never read: the engine's JSON reader drops the
## last digits of small numbers, so each one is cut out of the old file
## as text and set down in the new one character for character.
static func _convert(from: String, to: String) -> bool:
	var text := FileAccess.get_file_as_string(from)
	if SaveFile.parse(text).is_empty():
		return false
	var before := split(text)
	if before.is_empty():
		return false
	DirAccess.make_dir_recursive_absolute(to.get_base_dir())
	if not SaveFile._write_text(to, _join(SaveFormat.pack(before))):
		return false
	var landed := FileAccess.get_file_as_string(to)
	if not SaveFile.parse(landed).is_empty() and _unjoin(landed) == before:
		return true
	DirAccess.remove_absolute(to)
	return false

## One JSON object, opened one level deep: key -> its value's exact text.
static func split(text: String) -> Dictionary:
	var rx := RegEx.create_from_string("\"(?:[^\"\\\\]|\\\\.)*\"|[{}\\[\\]:,]")
	var out := {}
	var depth := 0
	var key := ""
	var from := -1
	var last_string := ""
	for m in rx.search_all(text):
		var t := m.get_string()
		match t[0]:
			"{", "[":
				depth += 1
			"}", "]":
				depth -= 1
				if depth == 0 and from >= 0:
					out[key] = text.substr(from, m.get_start() - from).strip_edges()
			":":
				if depth == 1:
					key = str(JSON.parse_string(last_string))
					from = m.get_end()
			",":
				if depth == 1:
					out[key] = text.substr(from, m.get_start() - from).strip_edges()
			_:
				last_string = t
	return out if depth == 0 else {}

## A packed save whose values are still raw text -> the file.
static func _join(packed: Dictionary) -> String:
	var parts: Array = []
	for sec in packed:
		if sec == "format":
			parts.append("\"format\":%d" % packed[sec])
		elif sec == "galaxies":
			var gs: Array = []
			for g in packed[sec]:
				gs.append(JSON.stringify(g) + ":" + _block(packed[sec][g]))
			parts.append("\"galaxies\":{" + ",".join(gs) + "}")
		else:
			parts.append(JSON.stringify(sec) + ":" + _block(packed[sec]))
	return "{" + ",".join(parts) + "}"

static func _block(raw: Dictionary) -> String:
	var parts: Array = []
	for k in raw:
		parts.append(JSON.stringify(k) + ":" + str(raw[k]))
	return "{" + ",".join(parts) + "}"

## The file -> the flat key -> raw text it came from.
static func _unjoin(text: String) -> Dictionary:
	var packed := split(text)
	for sec in packed:
		if sec != "format":
			packed[sec] = split(packed[sec])
	for g in packed["galaxies"]:
		packed["galaxies"][g] = split(packed["galaxies"][g])
	return SaveFormat.unpack(packed)

static func _copy_exact(from: String, to: String) -> bool:
	var bytes := FileAccess.get_file_as_bytes(from)
	DirAccess.make_dir_recursive_absolute(to.get_base_dir())
	var f := FileAccess.open(to, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(bytes)
	f.close()
	return FileAccess.get_file_as_bytes(to) == bytes
