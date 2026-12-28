extends "res://scripts/demos/hanging_mill/mill.gd"

const Atlas=preload("res://scripts/demos/labyrinth/atlas.gd")
const Terrain=preload("res://scripts/demos/labyrinth/terrain.gd")
const Chart=preload("res://scripts/demos/labyrinth/chart.gd")
var world:=Atlas.new()
var chart:=Chart.new()
var lane:=10 # 0 delegates to the original moving mill
var shaft:Dictionary={}
var aligning:=false
var stance:=0.0
var stride:=0.0
var seen:Dictionary={}
var trail:Dictionary={}
var cart_x:=-7550.0
var cart_speed:=0.0
var riding:=false
var seat:=0.0
var soaring:=false
var secret:=false
var found_at:Dictionary={}
const LAMP_SITES:=[38,59,56]
const LIFT_X:=10820.0

func nest_open() -> bool:
	return seen.has(38) and seen.has(59) and seen.has(56)

func discover(n:int) -> void:
	found_at[n]=clock
	if n in [44,68,45,52,55,28]:
		say(world.names[n]+"   ·   "+objective())

func can_ride() -> bool:
	return lane==24 and seen.has(38) and cart_x< -5600 and near(cart_x,72) and grounded

func can_fly() -> bool:
	return lane in [36,37] and seen.has(59) and near(LIFT_X,60) and grounded

func transport(dt:float) -> bool:
	if not shaft.is_empty(): return false
	if Input.is_action_just_pressed("interact") and stance==0:
		if can_ride(): riding=true
		elif can_fly(): soaring=true
		if riding or soaring:
			speed=Vector2.ZERO
			windup=0
			facing=1
	if riding:
		if absf(feet.x-cart_x)>1:
			feet.x=move_toward(feet.x,cart_x,dt*185)
		else:
			var braking:=sqrt(maxf(0,2*470*(-5570-cart_x)))
			cart_speed=move_toward(cart_speed,minf(590,braking),dt*350)
			cart_x=minf(-5570,cart_x+dt*cart_speed)
			feet.x=cart_x
			if cart_x>=-5570:
				riding=false
				cart_speed=0
		feet.y=world.height(24,feet.x)
		return true
	if soaring:
		var target:=36 if lane==37 else 34
		var y:=world.height(target,LIFT_X)
		feet.x=move_toward(feet.x,LIFT_X,dt*180)
		feet.y=move_toward(feet.y,y,dt*minf(460,90+absf(feet.y-y)*2))
		grounded=is_equal_approx(feet.y,y)
		if grounded:
			lane=target
			soaring=false
		return true
	return false

func _ready() -> void:
	art.free()
	art=Terrain.new()
	feet=world.marks[0]
	super._ready()
	actor.load_group("low_stance")
	DisplayServer.window_set_title("INKFALL  /  地下迷宫 · 连续路线白盒")
	chart.game=self
	caption.get_parent().add_child(chart)
	chart.hide()
	keys.text="A D 走   W S 梯   空格 跳   Shift 蹲   F 互动   M 地图   H 提示   R 重来"
	camera.zoom=Vector2.ONE*.82

func _unhandled_key_input(event:InputEvent) -> void:
	if not event.is_pressed() or event.is_echo(): return
	match event.keycode:
		KEY_R: get_tree().reload_current_scene()
		KEY_H: guide=not guide
		KEY_M:
			chart.visible=not chart.visible
			chart.queue_redraw()

func open(lock:String) -> bool:
	match lock:
		"nest": return nest_open()
		"return": return seen.has(68)
		"down": return landed()
		"bridge": return transfer>=FULL_TRANSFER
		"ridge": return landed() and roof_car>=1 and seen.has(45) and seen.has(55) and seen.has(52)
		"exit": return seen.has(28) and open("ridge")
	return true

func door_help(lock:String) -> String:
	match lock:
		"nest": return "旧巢   ·   三盏灯，分别连着矿道、蛾窗和谷底"
		"return": return "回程梯还收在井底，先上梯穿过蛾巢"
		"down": return "通往深部的井道还未对齐"
		"bridge": return "浮桥尚未升起，先从下站进入装卸坑"
		"exit": return "封门 · 闩在另一侧的屋脊上"
		"ridge": return "垂铃上方尚未接通  ·  "+objective()
	return ""

func objective() -> String:
	if finished: return "已走出地下迷宫"
	if lane==10: return "向右走，在下箭头处按 S 滑落"
	if not seen.has(3): return "沿封门前的长梯下到悬楼"
	if not landed():
		var targets:=PackedStringArray()
		if not seen.has(44): targets.append("西 · 卸料崖")
		elif not released or not uncoupled: targets.append("西 · 回旧轨处理矿车")
		if not seen.has(68): targets.append("东 · 远烟囱")
		elif not unlocked: targets.append("东 · 回灯库借蛾升空")
		if targets.is_empty(): return "回到悬楼的制动链"
		return "    ".join(targets)
	if roof_car<1: return "从下站过浮桥，绕回楼背登顶"
	if not open("ridge"):
		var places:=PackedStringArray()
		for i in [45,52,55]:
			if not seen.has(i): places.append(world.names[i])
		return "深部  ·  "+"  /  ".join(places)
	if not open("exit"): return "由蛾巢经垂铃往西，登上屋脊"
	return "从屋脊回到封门，向右出谷"

func route_lane() -> int:
	if lane!=0: return lane
	if moving() or climbing or flying: return -1
	if deck==Deck.MAIN: return 16 if landed() else 14
	if deck==Deck.FREIGHT and landed(): return 17
	if deck==Deck.ROOF: return 14
	return -1

func near_shaft(id:int) -> Dictionary:
	for s in world.shafts:
		if id==s.top or id==s.bottom:
			if near(s.a.x,41): return s
	return {}

func prompt() -> String:
	if riding: return "矿车滑行中"
	if soaring: return "随蛾群上升"
	if can_ride(): return "F   搭乘矿车，顺坡回到落砂井上方"
	if can_fly(): return "F   乘蛾群上升一层"
	if finished: return "山外   ·   已走通     M   查看足迹"
	if not shaft.is_empty():
		if shaft.fall: return "落差   ·   单向"
		return "W / S   攀梯"
	if moving() or climbing or flying: return super.prompt()
	if hint_time>0: return hint
	var id:=route_lane()
	var s:=near_shaft(id)
	if not s.is_empty():
		if not open(s.lock): return door_help(s.lock)
		if s.fall: return "S   单向滑落" if id==s.top else "上方是单向落差"
		return "W   上梯" if id==s.bottom else "S   下梯"
	if lane:
		for gate in world.gates:
			if gate.lane==lane and near(gate.at.x,110) and not open(gate.lock):
				return door_help(gate.lock)
		if low_at(feet.x,88): return "低洞   ·   按住 Shift 蹲行，进入后保持低姿"
		return ""
	if not landed() and deck==Deck.MAIN and feet.x< -970 and not seen.has(44):
		return "沿旧轨向西走到卸料崖，再回来分车"
	if not landed() and deck==Deck.FREIGHT and feet.x>750 and not seen.has(68):
		return "穿过灯库向右，东栈通往远烟囱"
	if landed() and deck==Deck.ROOF and near(328,39) and roof_car>=1: return "S   从盖口下梯"
	if landed() and deck==Deck.ROOF: return "走过屋顶可返回两翼   ·   M 查看路线"
	if landed() and deck==Deck.FREIGHT and feet.x>1170: return "向右走入深谷，或回梯上楼"
	return super.prompt()

func interact(pressed:bool,hold:bool,dt:float) -> void:
	# The distant ends stand in for room content not built in this walk test.
	if not landed() and not moving():
		if deck==Deck.MAIN and feet.x< -970 and not seen.has(44): return
		if deck==Deck.FREIGHT and not seen.has(68): return
	super.interact(pressed,hold,dt)

func low_at(x:float,pad:float) -> bool:
	for d in world.ducts:
		if d.x==lane and x>=d.y-pad and x<=d.z+pad: return true
	return false

func enter(id:int) -> void:
	lane=id
	match id:
		14:
			lane=0
			deck=Deck.ROOF if landed() else Deck.MAIN
		16:
			lane=0
			deck=Deck.MAIN
		17:
			lane=0
			deck=Deck.FREIGHT

func try_shaft(updown:float) -> bool:
	if not grounded or stance>0 or updown==0 or climbing or flying or moving(): return false
	var id:=route_lane()
	var s:=near_shaft(id)
	if s.is_empty() or not open(s.lock): return false
	if (id==s.top and updown<0) or (id==s.bottom and (updown>0 or s.fall)): return false
	shaft=s
	aligning=true
	speed=Vector2.ZERO
	windup=0
	actor.begin_rope_ladder()
	return true

func on_shaft(dt:float,direction:float) -> void:
	var s:=shaft
	feet.x=move_toward(feet.x,s.a.x,dt*190)
	if aligning:
		feet.y=world.height(route_lane(),feet.x)
		if feet.x!=s.a.x: return
		aligning=false
	if s.fall:
		speed.y=minf(680,speed.y+1250*dt)
		feet.y=minf(s.b.y,feet.y+speed.y*dt)
	else:
		feet.y=clampf(feet.y+direction*dt*185,s.a.y,s.b.y)
	phase=fposmod((s.b.y-feet.y)/40,1)
	if feet.y==s.b.y or feet.y==s.a.y:
		enter(s.bottom if feet.y==s.b.y else s.top)
		speed=Vector2.ZERO
		shaft={}
		actor.finish_rope_ladder()

func walk_lane(dt:float,axis:float) -> void:
	var crouch:=Input.is_key_pressed(KEY_SHIFT) or (Input.is_action_pressed("climb_down") and axis!=0) or low_at(feet.x,22)
	if grounded:
		stance=move_toward(stance,1 if crouch else 0,dt*3.6)
		if stance==0 and Input.is_action_just_pressed("jump"): windup=Pose.HOOD_JUMP_WINDUP
	if windup>0:
		windup=maxf(0,windup-dt)
		if windup==0 and stance==0:
			grounded=false
			speed.y=-595*Pose.HOOD_JUMP_SCALE
	if axis!=0: facing=signf(axis)
	var limit:=lerpf(165,65,stance)
	speed.x=move_toward(speed.x,axis*limit,dt*(730 if axis else 1180))
	var bounds:=world.limits(lane)
	var x:=clampf(feet.x+speed.x*dt,bounds.x,bounds.y)
	for gate in world.gates:
		if gate.lane==lane and not open(gate.lock):
			var stop:float=gate.at.x
			x=minf(x,stop-22) if feet.x<stop else maxf(x,stop+22)
	if low_at(x,19) and (stance<.95 or not grounded): x=feet.x
	if x==feet.x: speed.x=0
	stride+=absf(x-feet.x)
	feet.x=x
	var ground:=world.height(lane,x)
	if not grounded:
		speed.y+=1430*dt
		feet.y+=dt*speed.y
		if feet.y>=ground:
			grounded=true
			speed.y=0
	if grounded:
		feet.y=ground
		if axis>0 and x>=bounds.y:
			match lane:
				45:
					if seen.has(56): enter(49)
				49: enter(48)
				13: enter(14)
				15: enter(16)
				22: enter(20)
				31: enter(30)
				44: enter(37)
		elif axis<0 and x<=bounds.x:
			match lane:
				48:
					if seen.has(56): enter(49)
				49: enter(45)
				18:
					if not landed():
						lane=0
						deck=Deck.FREIGHT
				19:
					lane=0
					deck=Deck.ROOF
				20: enter(22)
				30: enter(31)
				37: enter(44)
				42: enter(17)

func _physics_process(dt:float) -> void:
	if not chart.visible: super._physics_process(dt)

func move_hero(dt:float) -> void:
	var axis:=Input.get_axis("move_left","move_right")
	var v:=Input.get_axis("climb_up","climb_down")
	if transport(dt):
		pass
	elif not shaft.is_empty() or try_shaft(v):
		on_shaft(dt,v)
	elif lane:
		walk_lane(dt,axis)
	else:
		var escaped:=finished
		super.move_hero(dt)
		finished=escaped
		if grounded and not climbing and not flying and not moving():
			if axis<0:
				if near(-1560,1) and deck in [Deck.MAIN,Deck.ROOF]: enter(13)
				if landed() and deck==Deck.MAIN and near(-403,1): enter(15)
			if axis>0:
				if deck==Deck.FREIGHT:
					if landed() and near(1280,1): enter(42)
					elif not landed() and near(1630,1): enter(18)
				if deck==Deck.ROOF and near(1040,1): enter(19)
	var id:=route_lane()
	var cell:=Vector2i((feet/90).round())
	if not trail.has(cell): trail[cell]=true
	if lane==32 and feet.x< -280 and not secret:
		secret=true
	if not shaft.is_empty() or soaring: return
	for n in world.marks:
		if seen.has(n) or world.levels[n]!=id or not grounded: continue
		if feet.distance_to(world.marks[n])<(245 if n==3 else 150):
			seen[n]=true
			if n==31: finished=true
			discover(n)

func update_view(dt:float) -> void:
	var on_ladder:bool=climbing or (not shaft.is_empty() and not shaft.fall)
	var falling:bool=not shaft.is_empty() and shaft.fall
	seat=move_toward(seat,1 if riding else 0,dt*5)
	pose.apply({"feet":feet+Vector2(0,2-36*smoothstep(0,1,seat)),"grounded":grounded and not flying and not falling,"velocity":speed,"facing":facing,
		"jump_windup":1-windup/Pose.HOOD_JUMP_WINDUP if windup>0 else -1.0})
	if seat>.45:
		pose.action=&"low_idle"
		pose.action_progress=fposmod(clock,1)
	elif on_ladder:
		pose.action=&"back_ladder_up"
		pose.action_progress=floor(phase*26)/25.0
	elif stance>0:
		if stance==1:
			pose.action=&"low_walk" if absf(speed.x)>2 else &"low_idle"
			pose.action_progress=fposmod(stride/64 if absf(speed.x)>2 else clock,1)
		else:
			pose.action=&"low_enter"
			pose.action_progress=stance
	elif pushing: pose.action=Pose.ACTION_PUSH
	actor.sync_pose(dt,pose)
	for stream in leaks: stream.param("clock",clock)
	var focus:=feet-Vector2(0,65)
	if not grounded and not flying and not soaring: focus.y=(world.height(lane,feet.x) if lane else floor_at(deck))-65
	var z:=.85
	if moving() or dwell>0:
		focus=Vector2(0,drop*.54)
		z=.71
	elif riding or soaring:
		focus+=Vector2(175,0) if riding else Vector2(0,-150)
		z=.66
	elif lane==32 and feet.x<490:
		z=.64
		focus.y-=92
	elif on_ladder or falling: z=.76
	elif lane and low_at(feet.x,100): z=.98
	elif lane in [41,45,46,47,48,49]: z=.73
	if not moving() and not riding and not soaring:
		for n in [35,38,45,56,59]:
			var view:=1.0-smoothstep(130,740,feet.distance_to(world.marks[n]))
			z=lerpf(z,.63,view)
			focus.y-=view*92
	camera.position=camera.position.lerp(focus,1-exp(-dt*4.4))
	camera.zoom=camera.zoom.lerp(Vector2.ONE*z,1-exp(-dt*2.0))
	var area:String=world.zones[lane] if lane else "悬楼"
	status.text=area+("   /   "+objective() if lane==10 or lane==0 else "")
	caption.text=prompt()
	for label in [caption,keys,status]: label.visible=guide and not chart.visible
	art.queue_redraw()
