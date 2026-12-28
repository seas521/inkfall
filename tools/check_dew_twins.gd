extends SceneTree
## Input-only traversal of the 2.5D west grove from the debug menu.
const Game := preload("res://scripts/demos/dew_twins/grove.gd")
const S := Game.Support
var g: Game
var fails := 0
var frames := 0
var shots := 0
var record := "--record" in OS.get_cmdline_user_args()
var path := "res://artifacts/inverted-lake/leaf-play/twins/"

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, why: String) -> void:
	if not ok:
		push_error(why+" at "+str(g.player.position)+" floor "+str(g.footing))
		fails += 1

func advance(n: int) -> void:
	for j in n:
		await physics_frame
		frames+=1
		if record and frames%2==0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(path+"film/%04d.jpg"%shots,.95)
			shots+=1

func mark(label: String) -> void:
	print(frames," ",label," ",g.player.position," floor ",g.footing," fruit ",g.leaf.fruit," tilt ",g.pair.lean," drain ",g.pair.drained)
	if record or "--shots" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var folder := path if record else "res://artifacts/inverted-lake/jump/"
		root.get_texture().get_image().save_png(folder+label+".png")

func walk(x: float, hold := false) -> void:
	var sign_x := signf(x-g.player.position.x)
	var action := "move_right" if sign_x>0 else "move_left"
	if hold: Input.action_press("interact")
	Input.action_press(action)
	for j in 530:
		if sign_x*(x-g.player.position.x)<(1. if hold else 20.): break
		await advance(1)
	Input.action_release(action)
	if hold: Input.action_release("interact")
	await advance(19)

func jump(x: float, goal: int, drop := false) -> void:
	if drop: Input.action_press("climb_down")
	Input.action_press("jump")
	await advance(3)
	Input.action_release("jump")
	Input.action_release("climb_down")
	var sign_x := signf(x-g.player.position.x)
	var direction := "move_right" if sign_x>0 else "move_left"
	var air := false
	for j in 100:
		if sign_x*(x-g.player.position.x)>36.:
			Input.action_press(direction)
		else: Input.action_release(direction)
		await advance(1)
		if g.footing==S.AIR: air=true
		if air and g.footing!=S.AIR: break
	Input.action_release(direction)
	await advance(12)
	check(g.footing==goal,"jump to "+str(goal))

func climb(goal: int) -> void:
	var link: Vector2i = g.roots[g.footing]
	await walk(link.x)
	Input.action_press("interact")
	for j in 180:
		await advance(1)
		if j==51: await mark("root"+str(goal))
		if g.footing==goal: break
	check(g.footing==goal,"held root arrival")
	Input.action_release("interact")
	await advance(10)
	check(g.footing==goal,"climb to "+str(goal))

func jump_height(hold: bool) -> void:
	var y := g.player.position.y
	var peak := y
	Input.action_press("jump")
	for i in 46:
		if i==2 and not hold: Input.action_release("jump")
		await advance(1)
		peak = minf(peak,g.player.position.y)
	Input.action_release("jump")
	print("rise ",y-peak)
	check(absf(y-peak-(68. if hold else 41.))<4.,"chapter jump height")

func descend() -> void:
	await jump(g.player.position.x,S.FROND,true)
	await walk(563)
	await jump(420,S.CURL,true)
	await jump(282,S.MOSS,true)
	await jump(179,S.STEP,true)
	await jump(164,S.BANK,true)
	await walk(313)

func test_balance() -> void:
	var b := Game.Balance.new()
	for i in 480:
		b.step(1./60.,1.,0.)
		b.plug(1./60.,true)
	check(not b.open and not b.sealed and b.leak>.1,"bypass via split")
	for i in 480:
		b.step(1./60.,0.,1.)
		b.plug(1./60.,false)
	check(b.aligned() and not b.open and b.patch==0.,"alignment")
	for i in 70:
		b.plug(1./60.,true)
	check(b.sealed and not b.open,"premature drain")
	for i in 780: b.step(1./60.,1.,0.)
	check(b.open,"full left pitcher")
	for i in 900: b.step(1./60.,0.,0.)
	check(not b.open and b.sealed,"spring cut")

func run() -> void:
	if record or "--shots" in OS.get_cmdline_user_args():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://artifacts/inverted-lake/jump/"))
	if record:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path+"film"))
	if DisplayServer.get_name()!="headless":
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(1280,720)
	set_meta(&"inkfall_debug_return",20)
	change_scene_to_file("res://scenes/main.tscn")
	await advance(14)
	Input.action_press("ui_down")
	await advance(2)
	Input.action_release("ui_down")
	Input.action_press("ui_accept")
	await advance(2)
	Input.action_release("ui_accept")
	await advance(14)
	g=current_scene as Game
	if not g:
		push_error("wrong scene")
		quit(1)
		return
	test_balance()
	await jump_height(false)
	await jump_height(true)
	await walk(1021)
	await walk(1275,true)
	await advance(24)
	await mark("weight")
	await jump(1275,S.SMALL,true)
	await advance(24)
	await descend()
	await mark("bark")
	check(g.pair.aligned(),"not aligned")
	Input.action_press("interact")
	Input.action_press("move_right")
	await advance(43)
	await mark("push")
	await advance(25)
	Input.action_release("interact")
	Input.action_release("move_right")
	await advance(15)
	check(g.pair.sealed and not g.pair.open,"patch only")
	await mark("sealed")
	await climb(S.STEP)
	await climb(S.MOSS)
	await climb(S.CURL)
	await climb(S.FROND)
	await mark("climb")
	await climb(S.SMALL)
	await climb(S.MAIN)
	await mark("back")
	await walk(1270)
	await walk(799,true)
	await advance(30)
	await mark("reverse")
	await descend()
	await mark("lower")
	for i in 475:
		if g.pair.drained>.97: break
		await advance(1)
	await mark("dry")
	check(g.pair.open,"gate")
	await jump(300,S.PASSAGE,true)
	await walk(1560)
	await mark("across")
	check(g.pair.completed,"passage")
	g.reset()
	check(not g.pair.sealed and not g.pair.open and g.footing==S.MAIN,"reset")
	var esc := InputEventKey.new()
	esc.pressed = true
	esc.keycode = KEY_ESCAPE
	Input.parse_input_event(esc)
	await advance(12)
	esc.pressed = false
	Input.parse_input_event(esc)
	if current_scene.get("debug_selection")!=21:
		push_error("return to menu")
		fails+=1
	print("failures ",fails," frames ",shots)
	current_scene.queue_free()
	for i in 45:
		await process_frame
		if DisplayServer.get_name()=="headless": OS.delay_msec(5)
	quit(fails)
