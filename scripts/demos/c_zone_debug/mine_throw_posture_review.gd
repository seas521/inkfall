extends SceneTree

const Manifest = preload("res://scripts/actors/hood_actor_manifest.gd")
var level
var failed := false
var reports: Array = []
var trace: Array = []
var diagnose := true
var output_dir := "res://artifacts/mine-throw-posture-v2/"

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func tap() -> void:
	Input.action_press("interact")
	await frames(1)
	Input.action_release("interact")
	await frames(1)

func shot(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	if root.use_hdr_2d: image.linear_to_srgb()
	image.save_png(output_dir + label + ".png")

func run() -> void:
	diagnose = "--diagnose" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(output_dir)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	for pair_room in [false, true]:
		for facing in [-1.0, 1.0]:
			if "--right-hoist" in OS.get_cmdline_user_args() and (not pair_room or facing < 0): continue
			await review_throw(pair_room, facing)
	print("MINE THROW POSTURE ", "FAIL" if failed else "PASS", " ", JSON.stringify(reports))
	var tag := "native" if "--capture-trace" in OS.get_cmdline_user_args() else "four-cases"
	var output := FileAccess.open(output_dir + tag + "-verification.json", FileAccess.WRITE)
	output.store_string(JSON.stringify({"passed": not failed, "cases": reports}, "  "))
	var trace_output := FileAccess.open(output_dir + tag + "-trace.json", FileAccess.WRITE)
	trace_output.store_string(JSON.stringify(trace))
	quit(1 if failed else 0)

func review_throw(pair_room: bool, facing: float) -> void:
	level = load("res://scenes/chapters/chapter_01_route.tscn").instantiate()
	root.add_child(level)
	if DisplayServer.get_name() != "headless":
		preload("res://scripts/effects/film_look.gd").attach(level)
	await frames(10)
	if pair_room: level.enter_mine_cart_pair_test()
	else: level.enter_mine_cart_gap_test()
	await frames(25)
	var route = level.bridge_to_c
	var trial = route.mine_trial
	var gap = trial.gap
	var room = gap.art.pair_room
	var hoist = room.hoist
	var x: float = hoist.stone_origin.x - 40 if pair_room else trial.escape.chock_body.position.x + 45
	var floor_y: float = room.lower_floor_y(x) if pair_room else trial.ground(x)
	level.player.position = Vector2(x - 13, floor_y - 55)
	level.player.velocity = Vector2.ZERO
	route.fall_origin = floor_y
	await frames(20)
	await tap()
	for i in 200:
		await frames(1)
		if (hoist.task == hoist.Task.CARRY if pair_room else gap.rock_state == 2): break
	check(hoist.attached if pair_room else gap.rock_attached, "Real input must pick up the stone")
	await frames(10)
	level.facing = facing
	var actor = level.actor
	var scale_before: Vector2 = actor.body.scale.abs()
	var label := ("hoist" if pair_room else "gap") + ("-left" if facing < 0 else "-right")
	await tap()
	var recovery_frames := {}
	var previous_clip: StringName = actor.current_clip
	var last_recovery := -1
	var last_rect := Rect2()
	var last_texture: Texture2D
	var saw_idle := false
	var max_scale_delta := 0.0
	var max_sole_step := 0.0
	var previous_sole := INF
	var late_eye_min := INF
	var late_eye_max := -INF
	var last_eye := Vector2.ZERO
	var throw_x: float = level.player.position.x
	var max_player_drift := 0.0
	for i in 170:
		await frames(1)
		if pair_room and "--hide-stone" in OS.get_cmdline_user_args() and not hoist.attached and hoist.throws > 0:
			hoist.stone.modulate.a = 0.0
		if "--capture-trace" in OS.get_cmdline_user_args() and facing > 0:
			if actor.current_clip == &"hug_throw_release" or (actor.current_clip == &"hug_recover" and (actor.current_frame_index <= 12 or actor.current_frame_index >= 47)):
				var prefix := "unobstructed-" if "--hide-stone" in OS.get_cmdline_user_args() else ""
				await shot(prefix + "trace-" + String(actor.current_clip) + "-%02d" % actor.current_frame_index)
		var eye_row: Array = actor.EyeTracks.DATA[String(actor.current_clip)][actor.current_frame_index]
		var eye_world: Vector2 = actor.body.to_global(Vector2(eye_row[0], eye_row[1]))
		trace.append({"scene": label, "tick": i, "clip": actor.current_clip, "frame": actor.current_frame_index,
			"action": actor.pose.action, "progress": actor.pose.action_progress,
			"player": [level.player.position.x, level.player.position.y], "actor": [actor.position.x, actor.position.y],
			"body": [actor.body.position.x, actor.body.position.y], "scale": [actor.body.scale.x, actor.body.scale.y],
			"sprite": [actor.sprite.position.x, actor.sprite.position.y], "eye_world": [eye_world.x, eye_world.y],
			"camera": [level.camera.position.x, level.camera.position.y], "zoom": level.camera.zoom.x,
			"ghost_time": actor.ghost_time, "grip_offset": actor.grip_offset_x, "support_offset": actor.support_offset,
			"sync_count": actor.pose_sync_count})
		max_scale_delta = maxf(max_scale_delta, actor.body.scale.abs().distance_to(scale_before))
		max_player_drift = maxf(max_player_drift, absf(level.player.position.x - throw_x))
		if actor.current_clip == &"hug_recover":
			last_recovery = actor.current_frame_index
			recovery_frames[last_recovery] = true
			last_rect = Rect2(actor.sprite.position, actor.sprite.texture.get_size())
			last_texture = actor.sprite.texture
			last_eye = eye_world
			if last_recovery >= 47:
				late_eye_min = minf(late_eye_min, eye_world.x)
				late_eye_max = maxf(late_eye_max, eye_world.x)
			if last_recovery in [8, 28, 47, 59] and facing > 0:
				await shot(label + "-recover-%02d" % last_recovery)
		if last_recovery >= 20:
			var sole := -INF
			for point: Vector2 in actor._sole_points_of_frame():
				sole = maxf(sole, actor.sprite.to_global(point).y)
			if is_finite(previous_sole): max_sole_step = maxf(max_sole_step, absf(sole - previous_sole))
			previous_sole = sole
		if actor.current_clip == &"idle_left" and previous_clip == &"hug_recover":
			saw_idle = true
			check(last_recovery == Manifest.CLIPS.hug_recover.frames - 1, label + ": recovery must reach its final frame")
			check(last_rect == Rect2(actor.sprite.position, actor.sprite.texture.get_size()), label + ": idle must preserve the drawn rect")
			if not diagnose:
				check(last_texture.get_image().get_data() == actor.sprite.texture.get_image().get_data(), label + ": idle must preserve the exact bitmap")
			check(not actor.ghost.visible, label + ": idle must have a single silhouette")
			check(eye_world.distance_to(last_eye) < .001, label + ": idle must preserve the eye position")
			if facing > 0: await shot(label + "-idle")
		previous_clip = actor.current_clip
	check(saw_idle, label + ": throw must return to idle")
	check(recovery_frames.size() >= 40, label + ": recovery must show continuous intermediate frames")
	check(max_scale_delta < .0001, label + ": throw must preserve uniform body scale")
	check(max_player_drift < .001, label + ": recovery must not move the player")
	if not diagnose:
		check(late_eye_max - late_eye_min < .5, label + ": upright recovery must not slide backwards")
	check(max_sole_step < 1.0, label + ": standing recovery must preserve ground contact")
	check(hoist.throws == 1 if pair_room else gap.rock_released, label + ": real stone must detach")
	reports.append({"scene": label, "recovery_frames": recovery_frames.size(), "scale_delta": max_scale_delta, "sole_step": max_sole_step, "player_drift": max_player_drift, "upright_eye_drift": late_eye_max - late_eye_min, "final_recovery_frame": last_recovery, "idle_handoff": saw_idle})
	level.queue_free()
	await frames(5)
