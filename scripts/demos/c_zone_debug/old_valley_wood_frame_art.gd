extends RefCounted

const INK := Color("050606")

# Original hollow crate from the old valley route, including its short internal braces.
static func draw_into(canvas: Node2D, o: Vector2) -> void:
	_beam(canvas, o + Vector2(-3.0, 91.0), o + Vector2(107.0, 91.0), 11.0, 4.0)
	_beam(canvas, o + Vector2(7.0, 90.0), o + Vector2(5.0, 1.0), 10.0, 6.0)
	_beam(canvas, o + Vector2(93.0, 91.0), o + Vector2(98.0, 5.0), 12.0, 2.0)
	# The load-bearing top matches the collider; the damage is a chipped lower edge.
	canvas.draw_colored_polygon(PackedVector2Array([
		o + Vector2(0.0, 0.0), o + Vector2(102.0, 0.0), o + Vector2(105.0, 5.0), o + Vector2(98.0, 7.0),
		o + Vector2(102.0, 11.0), o + Vector2(82.0, 9.0), o + Vector2(67.0, 12.0), o + Vector2(41.0, 10.0),
		o + Vector2(18.0, 12.0), o + Vector2(-2.0, 8.0),
	]), INK)
	_beam(canvas, o + Vector2(8.0, 12.0), o + Vector2(93.0, 82.0), 12.0, 4.0)
	_beam(canvas, o + Vector2(9.0, 68.0), o + Vector2(42.0, 69.0), 8.0, 6.0)
	_beam(canvas, o + Vector2(58.0, 46.0), o + Vector2(94.0, 43.0), 8.0, 8.0)
	_beam(canvas, o + Vector2(23.0, 90.0), o + Vector2(24.0, 49.0), 7.0, 3.0)

static func _beam(canvas: Node2D, a: Vector2, b: Vector2, width: float, _seed_value: float) -> void:
	var normal := (b - a).normalized().orthogonal() * width * 0.5
	var points := PackedVector2Array()
	for i in range(7):
		var t := float(i) / 6.0
		points.append(a.lerp(b, t) + normal * 0.94)
	for i in range(6, -1, -1):
		var t := float(i) / 6.0
		points.append(a.lerp(b, t) - normal * 0.94)
	canvas.draw_colored_polygon(points, INK)
