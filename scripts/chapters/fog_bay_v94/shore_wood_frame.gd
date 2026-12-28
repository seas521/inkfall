extends AnimatableBody2D

const Softness = preload("res://scripts/chapters/mine_cached_softness.gd")
const FRAME_INK := Color("080808")
const ART_SCALE := 0.56
const ART_ORIGIN := Vector2(-51.0, -96.0)
const ART_BOUNDS := Rect2(-34.0, -58.0, 69.0, 62.0)
const ART_DENSITY := 2
const HALF_WIDTH := 51.0 * ART_SCALE
const HEIGHT := 96.0 * ART_SCALE
const START_X := 1703.0
const DRAG_SPEED := 49.0
const GRIP_TIME := 0.22
const HAND_HEIGHT := 22.0
const LEFT_SKID := Vector2(-54.0, 0.0) * ART_SCALE
const RIGHT_SKID := Vector2(56.0, 0.0) * ART_SCALE
const SOIL_INSET := 3.4

var ground_height: Callable
var travel_limit: Vector2
var action: StringName
var facing := 0.0
var speed := 0.0
var reach := 0.0
var grip_age := 0.0
var drag_distance := 0.0
var off_ground_time := 0.0
var starting_feet := Vector2.ZERO

func install(height_at: Callable, limits: Vector2) -> void:
	ground_height = height_at
	travel_limit = limits
	sync_to_physics = false
	collision_layer = 2
	collision_mask = 0
	var collider := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(HALF_WIDTH * 2.0 - 5.0, HEIGHT - 3.0)
	collider.shape = box
	collider.position.y = -HEIGHT + box.size.y * 0.5
	add_child(collider)
	# Both the bay tree and the player-plane grass can cross the wood.
	z_index = 4
	build_silhouette()
	reset()

func build_silhouette() -> void:
	# Antialias the edge at its source so the braces stay crisp at play distance.
	var target := Softness.view(self, Vector2i(ART_BOUNDS.size * ART_DENSITY))
	target.msaa_2d = Viewport.MSAA_4X
	var art := Node2D.new()
	art.scale = Vector2.ONE * ART_SCALE * ART_DENSITY
	art.position = (ART_ORIGIN * ART_SCALE - ART_BOUNDS.position) * ART_DENSITY
	art.draw.connect(func(): draw_frame_boards(art))
	target.add_child(art)
	var silhouette := Sprite2D.new()
	silhouette.centered = false
	silhouette.position = ART_BOUNDS.position
	silhouette.scale = Vector2.ONE / ART_DENSITY
	silhouette.texture = target.get_texture()
	silhouette.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var ink := ShaderMaterial.new()
	ink.shader = Softness.PREMULTIPLIED
	silhouette.material = ink
	add_child(silhouette)

func draw_frame_boards(art: Node2D) -> void:
	# The wide cap and two feet carry the load. Keep the old frame's short
	# internal braces as wood joinery and leave sky visible behind them.
	var boards: Array[PackedVector2Array] = [
		PackedVector2Array([
			Vector2(0, 1), Vector2(38, 0), Vector2(64, 1), Vector2(102, 0), Vector2(105, 4),
			Vector2(101, 11), Vector2(92, 14), Vector2(57, 13), Vector2(32, 15), Vector2(6, 13), Vector2(-2, 9),
		]),
		PackedVector2Array([
			Vector2(1, 9), Vector2(16, 10), Vector2(14, 37), Vector2(16, 56), Vector2(12, 89),
			Vector2(14, 97), Vector2(-3, 96), Vector2(1, 84), Vector2(2, 59), Vector2(0, 46),
		]),
		PackedVector2Array([
			Vector2(88, 9), Vector2(101, 7), Vector2(101, 34), Vector2(97, 56), Vector2(98, 80),
			Vector2(107, 95), Vector2(93, 97), Vector2(86, 89), Vector2(86, 64), Vector2(89, 40),
		]),
		PackedVector2Array([
			Vector2(-2, 86), Vector2(30, 87), Vector2(60, 85), Vector2(89, 87), Vector2(101, 86),
			Vector2(106, 96), Vector2(89, 98), Vector2(45, 96), Vector2(1, 98),
		]),
		PackedVector2Array([
			Vector2(9, 11), Vector2(21, 12), Vector2(41, 34), Vector2(63, 52), Vector2(91, 71),
			Vector2(96, 87), Vector2(80, 80), Vector2(55, 64), Vector2(34, 46), Vector2(10, 25),
		]),
		PackedVector2Array([Vector2(7, 67), Vector2(36, 65), Vector2(40, 71), Vector2(8, 75)]),
		PackedVector2Array([Vector2(24, 88), Vector2(22, 54), Vector2(29, 56), Vector2(31, 87)]),
		PackedVector2Array([Vector2(66, 44), Vector2(91, 40), Vector2(92, 48), Vector2(71, 51), Vector2(64, 49)]),
	]
	for board in boards:
		art.draw_colored_polygon(board, FRAME_INK)

func reset() -> void:
	release()
	_place(START_X)

func release() -> void:
	action = &""
	facing = 0.0
	speed = 0.0
	grip_age = 0.0
	drag_distance = 0.0
	off_ground_time = 0.0

func begin_motion(feet: Vector2, grounded: bool, direction: float, dt: float) -> bool:
	off_ground_time = 0.0 if grounded else off_ground_time + dt
	var holding := facing != 0.0
	if (not grounded and (not holding or off_ground_time > .08)) or not Input.is_action_pressed("interact") or Input.is_action_just_pressed("jump"):
		release()
		return false
	var side := facing if facing != 0.0 else signf(global_position.x - feet.x)
	var post_x := -side * (HALF_WIDTH - 3.0)
	var upper := to_global(Vector2(post_x, -HEIGHT + 5.0))
	var lower := to_global(Vector2(post_x, -4.0))
	var hand_y := feet.y - HAND_HEIGHT
	var contact_x := lerpf(upper.x, lower.x, clampf(inverse_lerp(upper.y, lower.y, hand_y), 0.0, 1.0))
	reach = (contact_x - feet.x) * side
	var usable_reach := 38.0 if holding else 29.0
	if side == 0.0 or reach < 5.0 or reach > usable_reach or hand_y < upper.y - 5.0 or hand_y > lower.y + 4.0:
		release()
		return false
	facing = side
	starting_feet = feet
	grip_age += dt
	speed = 0.0
	if grip_age < GRIP_TIME:
		action = &"grip_engage"
		return true
	speed = (clampf(position.x + direction * DRAG_SPEED * dt, travel_limit.x, travel_limit.y) - position.x) / dt
	action = &"grip_hold"
	return true

func follow(feet: Vector2) -> void:
	if absf(speed) < 0.01:
		return
	var moved := feet.x - starting_feet.x
	if absf(moved) < 0.01:
		return
	_place(clampf(position.x + moved, travel_limit.x, travel_limit.y))
	drag_distance += absf(moved)
	action = &"pull" if moved * facing < 0.0 else &"push"

func slide_gripping_player(player: CharacterBody2D) -> void:
	# The frame follows the actual step in follow(). Its own side cannot block
	# that step before both bodies move together. Other collisions still apply.
	var pushing := speed * facing > 0.0
	if pushing:
		player.add_collision_exception_with(self)
	player.move_and_slide()
	if pushing:
		player.remove_collision_exception_with(self)

func apply_grip(actor, pose, body_scale: float) -> void:
	if action == &"":
		return
	pose.action = action
	pose.action_progress = clampf(grip_age / GRIP_TIME, 0.0, 1.0)
	pose.facing = facing
	actor.contact_reach = reach / body_scale
	actor.contact_sink = 1.0
	actor.grip_distance = drag_distance / body_scale
	actor.rope_allowed = false

func drag_ground() -> Callable:
	return ground_height if action != &"" else Callable()

func _place(x: float) -> void:
	var left: float = ground_height.call(x + LEFT_SKID.x)
	var right: float = ground_height.call(x + RIGHT_SKID.x)
	rotation = atan2(right - left, RIGHT_SKID.x - LEFT_SKID.x)
	# Re-sample the actual rotated ends on the slope. At a grade change a
	# midpoint averages away the contact on one end of the frame.
	var left_skid := LEFT_SKID.rotated(rotation)
	var right_skid := RIGHT_SKID.rotated(rotation)
	var left_seat: float = ground_height.call(x + left_skid.x) - left_skid.y
	var right_seat: float = ground_height.call(x + right_skid.x) - right_skid.y
	position = Vector2(x, maxf(left_seat, right_seat) + SOIL_INSET)
