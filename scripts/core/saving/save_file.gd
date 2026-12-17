class_name SaveFile
## Reading and writing one save without ever being able to destroy it.
## A write goes to a side file, is read back, and only then takes the
## real name -- so a crash halfway leaves the previous save standing.

static func parse(text: String) -> Dictionary:
	var json := JSON.new()   # unlike parse_string, a bad file is not an engine error
	if json.parse(text) != OK or not (json.data is Dictionary):
		return {}
	return json.data

static func _read_raw(path: String) -> Dictionary:
	return parse(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}

## The save, flat. Falls back to the .bak beside it when the file itself
## is damaged. Empty means there is nothing readable at all.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var d := _read_raw(path)
	if d.is_empty():
		d = _read_raw(path + ".bak")
		if not d.is_empty():
			push_warning("save: %s is damaged, using its backup" % path.get_file())
	return SaveFormat.unpack(d)

static func write(path: String, flat: Dictionary) -> bool:
	return _write_text(path, JSON.stringify(SaveFormat.pack(flat), "", true, true))

static func _write_text(path: String, text: String) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("save: cannot write %s" % tmp)
		return false
	f.store_string(text)
	f.close()
	if FileAccess.get_file_as_string(tmp) != text:
		push_error("save: %s did not reach the disk whole; keeping the old save" % tmp)
		DirAccess.remove_absolute(tmp)
		return false
	return DirAccess.rename_absolute(tmp, path) == OK

## Keep the file as it stands as .bak -- unless it is damaged, in which
## case the older .bak is the better copy and stays.
static func back_up(path: String) -> void:
	if not _read_raw(path).is_empty():
		_write_text(path + ".bak", FileAccess.get_file_as_string(path))
