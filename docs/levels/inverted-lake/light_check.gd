extends SceneTree
# Compare the same horizontal framing. For taller captures, ignore only the extra sky/floor.
func measure(image: Image, ratio: float) -> Array:
	var w := image.get_width()
	var h := mini(image.get_height(), roundi(w / ratio))
	var offset := (image.get_height() - h) >> 1
	var black := 0
	var light := 0
	var grid := PackedFloat64Array()
	grid.resize(15)
	var counts := PackedInt32Array()
	counts.resize(15)
	for y in h:
		for x in w:
			var v := image.get_pixel(x, y + offset).get_luminance() * 255.0
			black += int(v < 24.0)
			light += int(v >= 200.0)
			var cell := floori(5.0*x/w) + 5*floori(3.0*y/h)
			grid[cell] += v
			counts[cell] += 1
	var values := []
	for i in 15:
		values.append(roundi(grid[i] / counts[i]))
	return [snappedf(100.0*black/(w*h),0.01), snappedf(100.0*light/(w*h),0.01), values]

func _initialize() -> void:
	var base := "res://docs/levels/inverted-lake/"
	var args := OS.get_cmdline_user_args()
	var targets := DirAccess.get_files_at(base)
	if not args.is_empty():
		if args.size() != 2 or not targets.has(args[0]) or not args[0].ends_with(".png"):
			quit(2)
			return
		targets = PackedStringArray([args[0]])
	for file in targets:
		if not file.ends_with(".png"):
			continue
		var ref := Image.load_from_file(ProjectSettings.globalize_path(base + file))
		if ref == null:
			quit(1)
			return
		var ratio := float(ref.get_width()) / ref.get_height()
		print(file, " ", measure(ref, ratio))
		if args.size() == 2:
			var shot := Image.load_from_file(ProjectSettings.globalize_path(args[1]))
			if shot == null or float(shot.get_width()) / shot.get_height() > ratio + 0.01:
				push_error("Use a capture with matching horizontal framing and equal or taller height.")
				quit(1)
				return
			print("capture ", measure(shot, ratio))
	quit()
