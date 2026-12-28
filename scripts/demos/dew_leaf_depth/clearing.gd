extends "../dew_leaf/clearing.gd"
const HybridWater := preload("depth_water.gd")
const DepthGarden := preload("depth_garden.gd")

func _ready() -> void:
	# The inherited controller preallocates these nodes before _ready.
	for node in [garden.rim,garden.near,garden.dew,garden.stems,garden.wet_front]:
		node.free()
	garden.free()
	garden = preload("depth_pass.gd").new()
	garden.cavern_brightness = 0.87
	super()
	garden.add_child(DepthGarden.new())

func _frame_cavern() -> void:
	super()
	if lens:
		saved_lens[&"environment_softness"] = lens.get_shader_parameter(&"environment_softness")
		lens.set_shader_parameter(&"environment_softness", 0.42)

var standby: HybridWater
var prime_task := -1

func _finish_prime() -> void:
	if prime_task>=0:
		WorkerThreadPool.wait_for_task_completion(prime_task)
		prime_task = -1

func _exit_tree() -> void:
	_finish_prime()
	super()

func reset() -> void:
	climbing = Support.AIR
	# Keep one running spring ready so R doesn't do 120 substeps in a frame.
	if standby==null:
		standby = HybridWater.new(preload("cup_blade.gd").new())
		standby.prime()
	else:
		_finish_prime()
	water = standby
	leaf = water.leaf
	standby = HybridWater.new(preload("cup_blade.gd").new())
	prime_task = WorkerThreadPool.add_task(standby.prime,false,"Dew spring reset")
	footing = Support.MAIN
	slipping = false
	player.position = Vector2(785,leaf.top(785))
	player.velocity = Vector2.ZERO
	facing = 1
	flinch = 0
	grip = 0
	release = 0
	windup = 0
	if DisplayServer.get_name()!="headless":
		water.hood_surface = _hood_surface
		water.cloth_edge = _cloth_edge
	actor.reset_grip_animation()
	_present(0)
	garden.reset(leaf,water)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.keycode==KEY_ESCAPE:
		get_tree().set_meta(&"inkfall_debug_return",21)
		get_tree().change_scene_to_file("res://scenes/main.tscn")
		return
	super(event)

func _physics_process(dt: float) -> void:
	var speed := player.velocity.y
	var previous := footing
	super(dt)
	if footing==Support.SMALL:
		var b := (water as HybridWater).small
		if previous==Support.AIR:
			b.kick(player.position.x,minf(320,speed*.45))
			water.spray(Vector2(player.position.x,water.contact_y(player.position.x,true)),.44,10,2)
		elif absf(player.velocity.x)>20 and floori(player.position.x/42)!=floori((player.position.x-player.velocity.x*dt)/42):
			b.kick(player.position.x,78)
