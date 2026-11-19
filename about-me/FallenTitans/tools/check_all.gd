extends SceneTree
## Loads every script in the project (with autoloads available) and reports
## compile errors. Run: godot --headless --path . --script res://tools/check_all.gd
func _initialize() -> void:
	var files: Array = []
	_scan("res://", files)
	var bad := 0
	for f in files:
		var s = load(f)
		if s == null or (s is GDScript and not (s as GDScript).can_instantiate() and not f.ends_with("check_all.gd")):
			print("FAILED: ", f)
			bad += 1
	print("CHECKED %d scripts, %d failed" % [files.size(), bad])
	quit()

func _scan(dir: String, out: Array) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		if not sub.begins_with("."):
			_scan(dir.path_join(sub), out)
