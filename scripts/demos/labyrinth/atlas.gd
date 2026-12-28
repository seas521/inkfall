extends RefCounted
## A lane is a continuous floor, never a room transition. Numbers match routes.json.
## Triples: world x, foot height, landmark (-1 = bend). Links name the two
## lanes sharing a shaft. Distant bends are not extra objectives.
const NAMES := """蛛洞 落根坡 封门 悬楼 旧轨 岔道 落砂井 风廊 吊索台 断梁 鸦巢 下站 装卸坑 泥隙 根底 绞盘间 空腔 盲沟 鲸骨谷 沉井 回音壁 帘后 东栈 东岸 风隙 螺梯 蛾巢 垂铃 屋脊 星窗 根桥 山外 旧巢 过秤桥 斜巷 高炉顶 漏斗 双轨 侧洞 苔井 车场 摘钩台 灰坑 弧廊 卸料崖 鲸口 舌桥 肋庭 空肺 风囊 折脊 斜帆 盐床 尾骨 白沙 末端矿脉 听风洞 纱廊 空茧 蛾窗 光井 灯室 旧库 叠台 侧烟道 蛾庭 回风井 蜕道 远烟囱"""
var names:=NAMES.split(" ")
var lanes:Dictionary={}
var marks:Dictionary={}
var shafts:Array[Dictionary]=[]
var gates:Array[Dictionary]=[]
var ducts:Array[Vector3]=[]
var levels:Dictionary={}
var zones:Dictionary={}

func lane(id:int, region:String, values:Array) -> void:
	var points:=PackedVector2Array()
	for i in range(0,values.size(),3):
		var p:=Vector2(values[i],values[i+1])
		var tag:int=values[i+2]
		if tag>=0:
			marks[tag]=p
			levels[tag]=id
		if points.size()>0: assert(p.x>points[-1].x)
		points.append(p)
	lanes[id]=points
	zones[id]=region

func height(id:int,x:float) -> float:
	var path:PackedVector2Array=lanes[id]
	for i in range(1,path.size()):
		if x<=path[i].x:
			var a:=path[i-1]
			var b:=path[i]
			return lerpf(a.y,b.y,clampf((x-a.x)/(b.x-a.x),0,1))
	return path[-1].y

func limits(id:int) -> Vector2:
	return Vector2(lanes[id][0].x,lanes[id][-1].x)

func shaft(x:float,top:int,bottom:int,fall:=false,lock:="") -> void:
	var a:=Vector2(x,height(top,x))
	var b:=Vector2(x,height(bottom,x))
	assert(a.y<b.y)
	for id in [top,bottom]:
		assert(limits(id).x<=x and limits(id).y>=x)
	shafts.append({"a":a,"b":b,"top":top,"bottom":bottom,"fall":fall,"lock":lock})

func gate(id:int,x:float,lock:String) -> void:
	gates.append({"lane":id,"at":Vector2(x,height(id,x)),"lock":lock})

func _init() -> void:
	# Upper lip. A view through the locked gate precedes the descent to the mill.
	lane(10,"蛛洞",[ -3050,-3500,-1,-1940,-3400,0,-1590,-3230,-1,-1270,-3230,-1 ])
	lane(11,"落根坡",[-2520,-2490,-1,-2070,-2370,-1,-1640,-2370,-1,-1380,-2288,1,-940,-2150,-1,-710,-2150,-1])
	lane(12,"封门",[-1470,-1330,-1,-1090,-1330,2,-740,-1330,-1,-280,-1370,-1,180,-1370,-1,680,-1430,31,1000,-1430,-1])
	shaft(-1380,10,11,true)
	shaft(-1020,11,12)
	gate(12,140,"exit")
	# The four short landing strips meet the existing moving structure.
	lane(13,"旧轨",[-5190,-80,-1,-4680,-80,5,-3950,90,-1,-3270,0,4,-2750,0,-1,-2170,80,-1,-1560,0,-1])
	lane(14,"歪灯",[-1560,0,-1,-780,0,-1,0,0,3,216,0,-1])
	shaft(-780,12,14)
	ducts.append(Vector3(12,-950,-847))
	lane(15,"风廊",[-5560,880,-1,-4880,880,6,-4450,880,-1,-3750,680,-1,-3220,710,7,-2500,410,-1,-1770,300,-1,-403,300,-1])
	shaft(-4760,13,15)
	shaft(-3100,13,15)
	gate(15,-4080,"down")
	gate(15,-2540,"down")
	lane(16,"下站",[-403,300,-1,-198,300,11,216,300,-1])
	lane(17,"装卸坑",[-897,600,-1,-352,600,12,1280,600,-1])
	lane(18,"东栈",[1630,300,-1,2220,300,22,2860,92,-1,3590,92,23,4250,230,-1,5320,140,24,5840,140,-1])
	lane(19,"屋顶",[1040,0,-1,2150,0,-1])
	shaft(2050,19,18,false,"down")
	# Upper mine, lower rail and service bypass.
	lane(20,"吊索台",[-5640,-1640,-1,-4810,-1640,9,-3980,-2010,-1,-3290,-2390,-1,-2830,-2670,8,-2340,-2670,-1])
	shaft(-2360,20,11,true)
	shaft(-4900,20,13)
	shaft(-2940,20,13)
	ducts.append(Vector3(13,-2890,-2660))
	lane(21,"炉顶",[-10300,-3510,-1,-9310,-3480,35,-8480,-3250,-1,-7530,-3250,-1,-6450,-3510,-1,-5250,-3070,10,-4990,-3070,-1])
	shaft(-5130,21,20)
	lane(22,"过秤桥",[-8850,-2220,-1,-8360,-2220,34,-7630,-1920,-1,-6860,-1920,33,-6050,-1640,-1,-5640,-1640,-1])
	shaft(-8540,21,22)
	lane(23,"双轨",[-10800,-2000,-1,-10140,-2000,36,-9610,-1560,-1,-8840,-1050,-1,-8540,-900,37,-7760,-700,-1,-6940,-500,38,-6490,-500,-1])
	shaft(-10040,21,23)
	shaft(-8310,22,23,true)
	shaft(-6770,22,23)
	ducts.append(Vector3(23,-7410,-7150))
	lane(24,"车场",[-10850,20,-1,-10370,20,39,-9590,310,-1,-9110,310,40,-8260,30,-1,-7550,30,41,-6800,320,-1,-5930,430,-1,-5420,430,-1])
	shaft(-10410,23,24)
	shaft(-8620,23,24)
	shaft(-5480,24,15,true)
	lane(25,"灰坑",[-10810,1780,-1,-10270,1780,42,-9380,1630,-1,-8470,1920,-1,-7820,1920,43,-7220,1920,-1])
	shaft(-10020,24,25)
	shaft(-7490,24,25)
	lane(26,"卸料崖",[-10440,2850,-1,-9830,2850,44,-9190,2690,-1,-8330,2790,-1,-7740,2790,-1])
	shaft(-10220,25,26)
	shaft(-7900,25,26)
	ducts.append(Vector3(26,-8540,-8120))
	# East. Several vertically stacked routes meet the same chimney.
	lane(30,"蛾巢",[920,-1870,-1,1610,-1870,28,2380,-1540,-1,3140,-1540,27,4090,-1710,-1,4740,-1710,26,5670,-1320,-1,6540,-1320,25,7280,-1110,-1,7850,-1110,57,8620,-1170,-1,9440,-1170,61,9830,-1170,-1])
	gate(30,2530,"ridge")
	lane(31,"屋脊",[-410,-1870,-1,920,-1870,-1])
	shaft(-305,31,12,true)
	lane(32,"根桥",[-830,-2890,-1,-460,-2800,-1,430,-2870,-1,800,-2870,32,1270,-2870,-1])
	gate(32,490,"nest")
	shaft(1120,32,30)
	lane(33,"星窗",[1800,-3260,-1,2470,-3260,29,3480,-3040,-1,4300,-3010,30,4810,-3010,-1])
	shaft(1890,33,30)
	shaft(4600,33,30,true)
	shaft(5730,30,18)
	shaft(4940,30,18)
	shaft(3910,30,18)
	ducts.append(Vector3(18,3670,3850))
	lane(34,"蛾窗",[7550,-2450,-1,7980,-2450,58,8570,-2820,-1,9420,-2820,59,10250,-2450,-1,10910,-2200,60,11480,-2200,-1])
	shaft(7750,34,30)
	shaft(9580,34,30)
	lane(35,"旧库",[7400,510,-1,7880,510,62,8760,910,-1,9450,910,63,9810,910,-1])
	shaft(7970,30,35)
	shaft(9260,30,35)
	ducts.append(Vector3(35,8870,9160))
	lane(36,"侧烟道",[9630,-450,-1,10290,-450,-1,10880,-130,-1,11300,-130,64,11680,-130,-1])
	shaft(9720,30,36)
	shaft(11200,34,36)
	lane(37,"回风井",[5540,2040,-1,6480,2040,-1,7110,2310,67,7960,2310,-1,8700,2540,-1,9280,2540,66,10350,2120,-1,11000,2120,65,11580,2120,-1])
	shaft(5620,18,37,false,"return")
	shaft(7560,35,37)
	shaft(9490,35,37)
	shaft(11270,36,37)
	lane(38,"远烟囱",[9030,3610,-1,9910,3610,-1,10920,3960,-1,11580,3960,68,11910,3960,-1])
	shaft(9350,37,38)
	shaft(11450,37,38)
	ducts.append(Vector3(38,9560,9890))
	# Lower galleries. Three ways in after the descent, no water reset.
	lane(40,"根底",[-5640,2170,-1,-4850,2170,18,-3980,1890,-1,-3280,1890,17,-2340,1580,-1,-1580,1580,13,-1060,1580,-1])
	shaft(-1650,15,40,false,"down")
	ducts.append(Vector3(40,-1520,-1340))
	lane(41,"绞盘间",[-3570,3110,-1,-2610,3110,-1,-1760,2730,-1,-830,2730,14,0,2940,-1,980,2700,-1,1960,2700,15,2880,2880,-1,4010,2880,19,4740,2880,-1])
	shaft(-3450,40,41)
	shaft(-1240,40,41)
	lane(42,"空腔",[1280,600,-1,1770,600,-1,2600,1050,-1,3130,1050,16,3840,1330,-1,4670,1330,20,5230,1330,-1])
	gate(42,1580,"bridge")
	shaft(2300,42,41)
	shaft(4440,42,41)
	ducts.append(Vector3(42,3890,4210))
	lane(43,"帘后",[4510,660,-1,4990,660,21,5310,660,-1])
	shaft(4960,43,42)
	lane(44,"废烟道",[5080,2040,-1,5540,2040,-1])
	shaft(5160,42,44,false,"down")
	lane(45,"鲸口",[-10050,4270,-1,-9160,4270,-1,-8200,3940,-1,-7270,3940,-1,-6020,4300,-1,-5080,4300,45,-4330,4000,-1,-3580,4000,46,-3300,4000,-1])
	lane(48,"肋庭",[-3130,4230,-1,-2840,4230,-1,-2070,4230,47,-800,4510,-1,160,4510,50,1230,4170,-1,2570,4260,-1,3980,4260,52,4880,4050,-1,5820,4050,54,6420,4050,-1])
	shaft(-9950,26,45,false,"down")
	shaft(-4960,40,45)
	shaft(-570,41,48,true)
	shaft(4100,41,48)
	ducts.append(Vector3(48,5120,5540))
	lane(46,"空肺",[-6530,5820,-1,-5960,5820,56,-4880,5400,-1,-3400,5630,48,-2400,5630,-1,-1120,5940,-1,-240,5940,49,680,5660,-1,1840,5660,51,2640,5440,-1,3860,5440,-1])
	shaft(-5210,45,46)
	shaft(-2520,48,46)
	shaft(0,48,46)
	shaft(3760,48,46)
	ducts.append(Vector3(46,-2940,-2600))
	lane(47,"矿脉",[4530,5530,-1,5130,5530,53,5780,5300,-1,6660,5300,55,7080,5300,-1])
	shaft(4700,48,47)
	shaft(5670,48,47)
	lane(49,"骨桥",[-3300,4000,-1,-3130,4230,-1])
	# End-to-end floors; these share a height at the seam.
	for pair in [[13,14],[15,16],[22,20],[31,30],[44,37],[17,42]]:
		var a:Vector2=lanes[pair[0]][-1]
		var b:Vector2=lanes[pair[1]][0]
		assert(a==b)
	assert(marks.size()==69)
