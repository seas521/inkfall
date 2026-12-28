extends "../dew_leaf/garden.gd"
## Several physics ticks may precede a single draw. Only the last tick is
## visible. Keep the time integration, build the render meshes just once.
var pending := 0.0

func update_water(dt: float) -> void:
	if dt == 0:
		pending = 0
		super(0)
	else:
		pending += dt

func _process(_dt: float) -> void:
	if pending>0:
		super.update_water(pending)
		pending = 0
