extends Node2D
## Independent section study. All decks use world coordinates, positive y down.
const Actor = preload("res://scripts/demos/c_zone_debug/hood_river_actor.gd")
const Pose = preload("res://scripts/actors/actor_pose_state.gd")
const Section = preload("res://scripts/demos/hanging_mill/section.gd")
const Ribbon = preload("res://scripts/demos/dew_leaf/ribbon.gd")
const FALL = preload("res://scripts/demos/dew_leaf/fall.gdshader")
const STOREY := 300.0
const TRAVEL := 5.2
const DROP_X := -960.0
const LEFT_LEVEL := 661.0
const RIGHT_LEVEL := 811.0
const DISPLACEMENT := 52.0
const FULL_TRANSFER := (RIGHT_LEVEL-LEFT_LEVEL+DISPLACEMENT)*0.5
const STEPS := 124.0
enum Deck { MAIN, FREIGHT, LOFT, BALCONY, REAR, ROOF }
var deck := Deck.MAIN
var feet := Vector2(-870,0)
var speed := Vector2.ZERO
var facing := 1.0
var windup := 0.0
var grounded := true
var climb := Vector3.ZERO # x, top deck, bottom deck
var climbing := false
var phase := 0.0
var actor := Actor.new()
var pose := Pose.new()
var camera := Camera2D.new()
var art := Section.new()
var clock := 0.0
var ride := 0.0
var drop := 0.0
var dwell := 0.0
var uncoupled := false
var released := false
var cart := 0.0
var dark := false
var pawl := 0.0
var unlocked := false
var flying := false
var flight := 0.0
var origin := Vector2.ZERO
var moth_return := 0.0
var moth_from := Vector2.ZERO
var wheel := -725.0
var sunk := 0.0
var valve := false
var transfer := 0.0
var sail := false
var roof_car := 0.0
var finished := false
var hint := ""
var hint_time := 0.0
var guide := true
var caption := Label.new()
var status := Label.new()
var keys := Label.new()
var leaks: Array[MeshInstance2D] = []
var high := LEFT_LEVEL
var low := RIGHT_LEVEL
var pushing := false

func landed() -> bool:
	return ride >= TRAVEL

func moving() -> bool:
	return ride > 0 and not landed()

func bridge_y() -> float:
	return 600.0 + FULL_TRANSFER - transfer

func floor_at(d: int) -> float:
	match d:
		Deck.MAIN: return drop
		Deck.FREIGHT: return drop + STOREY
		Deck.LOFT: return 48.0
		Deck.BALCONY: return 412.0
		Deck.REAR: return STOREY
	return 0.0

# Bounds are continuous along a walk. Only the shafts change neighbours.
func span() -> Vector2:
	match deck:
		Deck.MAIN:
			if landed(): return Vector2(-403,216)
			return Vector2(-403 if moving() else -1560,216)
		Deck.FREIGHT:
			if landed(): return Vector2(-897,1280 if transfer>=FULL_TRANSFER else 427)
			return Vector2(-401,1630)
		Deck.LOFT: return Vector2(1250,1680)
		Deck.BALCONY: return Vector2(286,1280)
		Deck.REAR: return Vector2(257,402)
	return Vector2(-1560,1040)

func ladders() -> Array[Vector3]:
	var paths: Array[Vector3] = []
	if moving(): return paths
	paths.append(Vector3(-198,Deck.MAIN,Deck.FREIGHT))
	if unlocked and not landed(): paths.append(Vector3(1280,Deck.LOFT,Deck.FREIGHT))
	if landed():
		paths.append(Vector3(1130,Deck.BALCONY,Deck.FREIGHT))
		paths.append(Vector3(328,Deck.REAR,Deck.BALCONY))
		if roof_car>=1: paths.append(Vector3(328,Deck.ROOF,Deck.REAR))
	return paths

func _ready() -> void:
	DisplayServer.window_set_title("INKFALL   /   悬楼矿场   ·   独立空间白盒")
	art.game = self
	add_child(art)
	add_child(actor)
	actor.z_index = 4
	actor.load_group("back_ladder")
	camera.position = feet + Vector2(80,-60)
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)
	camera.make_current()
	var ui := CanvasLayer.new()
	add_child(ui)
	for label in [caption,status,keys]:
		ui.add_child(label)
		label.add_theme_font_size_override("font_size",17 if label==caption else 15)
		label.add_theme_color_override("font_color",Color("e1dfd7"))
		label.add_theme_color_override("font_outline_color",Color("121315"))
		label.add_theme_constant_override("outline_size",5)
		label.size = Vector2(1232,36)
	status.position = Vector2(24,14)
	keys.position = Vector2(24,14)
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	keys.text = "A D  走    W S  梯    空格  跳    F  互动    H  提示    R  重来"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.position = Vector2(24,658)
	for i in 2:
		var stream := Ribbon.new(FALL,-1)
		add_child(stream)
		stream.param("seed",float(i)+0.37)
		var a := PackedVector2Array()
		var b := PackedVector2Array()
		var age := PackedFloat32Array()
		for j in 49:
			var t := j/48.0
			var p := Vector2(-325+16*t,-163+408*t*t) if i==0 else Vector2(962+24*t,476+349*t*t)
			var side := Vector2(lerpf(9,3,t),0)
			a.append(p-side)
			b.append(p+side)
			age.append(t*.77)
		stream.strip(a,b,age)
		leaks.append(stream)
	update_view(0.0)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo(): return
	match event.keycode:
		KEY_R: get_tree().reload_current_scene()
		KEY_H: guide = not guide
		KEY_1:
			if ride==0:
				unlocked=true
				released=true
				uncoupled=true
				dark=true
				say("快速测试 · 两翼已释放，回到楼内的垂链")

func say(s: String) -> void:
	hint = s
	hint_time = 2.3

func near(x: float, dist:=60.0) -> bool:
	return absf(feet.x-x)<=dist

func prompt() -> String:
	if finished: return "山外   ·   已走通，仍可沿屋顶返回"
	if moving(): return "按住 F  继续下沉     松手制动"
	if climbing: return "W / S   攀梯"
	if flying: return "按住 F   随蛾上升"
	if hint_time>0: return hint
	if deck==Deck.REAR:
		if not sail: return "F   展开篷布"
		if roof_car<1: return "按住 W   顶起盖板，让风推走空车"
		return "W   爬上屋顶     S   下梯"
	if deck==Deck.ROOF: return "D   向右走出矿场     S   在盖口下梯"
	if deck==Deck.FREIGHT and landed() and near(1130,39): return "W   沿右侧检修梯上行"
	for l in ladders():
		if near(l.x,39):
			if deck==int(l.y): return "S   下梯"
			if deck==int(l.z): return "W   上梯"
	match deck:
		Deck.MAIN:
			if landed(): return "屋顶和旧轨齐平了。沿歪灯旁的梯子下到新坑道"
			if near(0,62): return "按住 F   松开制动链"
			if near(-1150) and not uncoupled: return "F   拔出车钩销"
			if near(-1380) and not released: return "F   松开制轮楔"
			if feet.x < -970: return "观察两辆矿车之间的挂钩和左端的轮楔" if cart<1 else "配重井已空，向右返回"
			if feet.x < -490: return "左侧通往矿车秤台     右侧进入悬楼"
			return "靠近楼内垂链试车，沿歪灯旁的梯子下楼"
		Deck.FREIGHT:
			if not landed():
				if near(988) and not dark: return "F   拉过遮光布"
				if near(1460,72): return "按住 F   抓住飞蛾"
				return "向右去灯库" if not unlocked else "向左回到楼内的梯子"
			if near(-352) and not valve: return "F   接通两池"
			if wheel<=DROP_X and not valve: return "右侧手轮  ·  接通两池"
			if wheel<=DROP_X and transfer<FULL_TRANSFER: return "沿透明管向右，观察浮桥"
			if near(wheel,90) and wheel>DROP_X: return "按住 F + A   推动重轮"
			if transfer>=FULL_TRANSFER: return "浮桥已对齐，向右过桥"
			return "左侧是装卸场，右侧浮桥低于轨面"
		Deck.LOFT: return "F   翻倒托爪上的砂斗" if near(1590) and not unlocked else ("左侧下梯" if unlocked else "右侧砂斗压着托爪")
		Deck.BALCONY: return "沿检修廊向左，找到歪灯背面的梯子"
	return ""

func interact(pressed: bool, hold: bool, dt: float) -> void:
	if not grounded or climbing or flying: return
	match deck:
		Deck.MAIN:
			if landed(): return
			if pressed and near(-1150): uncoupled=true
			if pressed and near(-1380):
				released=true
				if not uncoupled: say("空车抵到盲道，满车仍被车钩牵住")
			if near(0,62) and hold:
				if cart>=1 and pawl>=1:
					ride = minf(TRAVEL,ride+dt)
					drop = STOREY*smoothstep(0.0,TRAVEL,ride)
					feet.y = drop
					dwell=1.7
					hint_time=0
				elif pressed:
					say(("左窗 · 车尾挡住配重    " if cart<1 else "")+("右窗 · 托爪未收回" if pawl<1 else ""))
		Deck.FREIGHT:
			if landed():
				if near(-352) and pressed: valve=true
			elif near(988) and pressed: dark=true
			elif near(1460,72) and hold and not unlocked and moth_return<=0:
				flying=true
				origin=feet
				flight=0
				speed=Vector2.ZERO
		Deck.LOFT:
			if near(1590) and pressed: unlocked=true
		Deck.REAR:
			if pressed: sail=true

func moth() -> Vector2:
	if flying: return feet+Vector2(0,-92)
	return Vector2(1460,200).lerp(moth_from,smoothstep(0,1,moth_return))

func move_hero(dt: float) -> void:
	var axis := Input.get_axis("move_left","move_right")
	var vertical := Input.get_axis("climb_up","climb_down")
	var hold := Input.is_action_pressed("interact")
	pushing=false
	interact(Input.is_action_just_pressed("interact"),hold,dt)
	if moving():
		windup=0
		speed=Vector2.ZERO
		return
	if flying:
		flight=minf(1,flight+dt*.43)
		var end := Vector2(1440,48) if dark else Vector2(1185,187)
		feet=origin.lerp(end,smoothstep(0,1,flight))
		if not hold or flight>=1:
			moth_from=moth()
			moth_return=1
			flying=false
			if dark and flight>=1: deck=Deck.LOFT
			else:
				grounded=false
				if not dark: say("它追着近灯飞回来了")
		return
	if deck==Deck.REAR and sail and vertical<0:
		roof_car=minf(1,roof_car+dt*.9)
	if grounded and not climbing and vertical!=0:
		for l in ladders():
			if not near(l.x,39): continue
			if (deck==int(l.y) and vertical>0) or (deck==int(l.z) and vertical<0):
				climb=l
				climbing=true
				windup=0
				actor.begin_rope_ladder()
				break
	if climbing:
		speed=Vector2.ZERO
		feet.x=move_toward(feet.x,climb.x,dt*200)
		if feet.x!=climb.x: return
		var top:=floor_at(int(climb.y))
		var bottom:=floor_at(int(climb.z))
		feet.y=clampf(feet.y+vertical*STEPS*dt,top,bottom)
		phase=fposmod((bottom-feet.y)/40,1)
		if feet.y==top or feet.y==bottom:
			deck=int(climb.y) if feet.y==top else int(climb.z)
			climbing=false
			actor.finish_rope_ladder()
		return
	if grounded and deck!=Deck.BALCONY and Input.is_action_just_pressed("jump"): windup=Pose.HOOD_JUMP_WINDUP
	if windup>0:
		windup=maxf(0,windup-dt)
		if windup==0:
			grounded=false
			speed.y=-595*Pose.HOOD_JUMP_SCALE
	if axis!=0: facing=signf(axis)
	speed.x=move_toward(speed.x,axis*(135 if grounded else 186),dt*(480 if axis!=0 else 1100))
	var bounds:=span()
	var x:=clampf(feet.x+speed.x*dt,bounds.x,bounds.y)
	if deck==Deck.FREIGHT and landed() and wheel>DROP_X:
		if hold and axis<0 and near(wheel,74) and grounded:
			pushing=true
			wheel=maxf(DROP_X,wheel-dt*85)
			speed.x=-85
			x=maxf(bounds.x,move_toward(feet.x,wheel+58,220*dt))
		else: x=maxf(x,wheel+48)
	if is_equal_approx(x,feet.x): speed.x=0
	feet.x=x
	if not grounded:
		speed.y+=1430*dt
		feet.y+=speed.y*dt
		if feet.y>=floor_at(deck):
			feet.y=floor_at(deck)
			grounded=true
			speed.y=0
	if deck==Deck.ROOF and feet.x>=892: finished=true

func _physics_process(dt: float) -> void:
	clock+=dt
	hint_time-=dt
	dwell=maxf(0,dwell-dt)
	moth_return=maxf(0,moth_return-dt)
	if released: cart=move_toward(cart,1.0 if uncoupled else .28,dt*.6)
	if unlocked: pawl=minf(1,pawl+dt)
	if wheel<=DROP_X: sunk=minf(1,sunk+dt*1.25)
	# Equal tank areas. Transfer conserves total volume, including the submerged load.
	var displaced:=smoothstep(.32,.89,sunk)*DISPLACEMENT
	var target:=(RIGHT_LEVEL-LEFT_LEVEL+displaced)*.5
	if valve: transfer=move_toward(transfer,target,minf(95,(target-transfer)*2.1+4)*dt)
	high=LEFT_LEVEL+transfer-displaced
	low=RIGHT_LEVEL-transfer
	move_hero(dt)
	update_view(dt)

func update_view(dt: float) -> void:
	pose.apply({"feet":feet+Vector2(0,2),"grounded":grounded and not flying,"velocity":speed,"facing":facing,
		"jump_windup":1-windup/Pose.HOOD_JUMP_WINDUP if windup>0 else -1.0})
	if climbing:
		pose.action=&"back_ladder_up"
		pose.action_progress=floor(phase*26)/25.0
	elif pushing: pose.action=Pose.ACTION_PUSH
	actor.sync_pose(dt,pose)
	for stream in leaks: stream.param("clock",clock)
	var focus:=Vector2(feet.x,feet.y-68 if climbing or flying else floor_at(deck)-68)
	var scale_target:=1.03
	if moving() or dwell>0:
		focus=Vector2(0,drop*.54)
		scale_target=.71
	elif deck==Deck.MAIN:
		scale_target=lerpf(.86,1.03,smoothstep(360,850,absf(feet.x)))
	elif deck==Deck.FREIGHT and landed():
		scale_target=.81
		focus.y=547
	elif deck==Deck.ROOF: scale_target=.88
	elif deck==Deck.FREIGHT and not landed() and feet.x>600:
		scale_target=.90
		focus.y=155
	camera.position=camera.position.lerp(focus,1-exp(-dt*3.6))
	camera.zoom=camera.zoom.lerp(Vector2.ONE*scale_target,1-exp(-dt*2.35))
	status.text=("悬楼  /  山外" if finished else ("悬楼  /  落座     − 1 层" if landed() else ("悬楼  /  下沉   %d%%" % roundi(drop/3) if moving() else "悬楼  /  西 %s    东 %s" % ["●" if cart>=1 else "○","●" if pawl>=1 else "○"])))
	caption.text=prompt() if guide else ""
	status.visible=guide
	keys.visible=guide
	art.queue_redraw()
