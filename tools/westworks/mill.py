"""Bake the mill's orthographic layers with Blender --background --python tools/westworks/mill.py."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from iron_bake import *
# Axial exhaust, twisted sheet blades pitched to the discharge side.
for j in range(7):
 pts=[];quads=[]
 for i in range(25):
  u=i/24;r=31+129*u
  for k in range(13):
   v=k/12-.5
   chord=34+50*sin(u*1.92)-13*u**6
   pitch=1.12-.61*u
   theta=j*tau/7+.19+.28*u*u+v*chord*cos(pitch)/r
   radius=r-7*v*v*u**5
   pts.append((radius*cos(theta),radius*sin(theta),chord*v*sin(pitch)+8*(1-4*v*v)))
   idx=i*13+k
   if k*i:quads.append((idx-14,idx-13,idx,idx-1))
 mesh(pts,quads)
ring(0,0,42,42,0,57);ring(0,0,47,12,19,7)
bake('rotor',460,460,1.45,15,-6)
ring(0,0,188,17,0,88)
ring(0,0,194,12,-44,6)
for j in range(3):
 a=1.39+j*tau/3
 tie(0,0,181*cos(a),181*sin(a),12,-35,10)
ring(0,0,53,53,-34,37)
bake('throat',460,460,1.9,15,-6)
ring(0,0,193,18,44,8)
for j in range(16):
 a=j*tau/16
 ring(192*cos(a),192*sin(a),4,4,48,9,6)
for side in [-1,1]:
 x=side*204
 bar(x,-31,14,475,22,55)
 bar(x,-264,42,13,26,62)
 tie(x,-205,side*115,-143,19,43,8)
 tie(x,154,side*141,122,17,43,8)
 bar(x,-199,26,32,48,5)
bar(0,-197,422,20,36,39)
bar(0,-186,419,4,36,51)
bar(0,193,436,28,22,60)
for x in range(-150,151,50):
 y=sqrt(178**2-x*x)
 if x in (-100,-50):
  # One impact pulled the grille away from its bottom weld.
  k=1 if x==-50 else -1
  tie(x,y,x,2,2.3,53,2)
  tie(x,2,x+k*13,-55,2.3,53,2)
  tie(x+k*13,-55,x+k*10,-79+13*k,2,53,2)
  tie(x,-y,x+k*8,-y+23,2,53,2)
 else:bar(x,0,2.3,2*y,53,2)
for y in [-86,1,87]:
 if y==-86:
  tie(-158,y,-119,-91,2.6,54,3)
  tie(-119,-91,-87,-105,2.6,54,3)
  tie(-21,-80,61,-86,2.5,54,3)
  tie(61,-86,159,-86,2.5,54,3)
 else:bar(0,y,2*sqrt(180**2-y*y),2.3,54,3)
# Power feed strapped to one column with a slack return into the motor.
wire((-201,108),(-222,-194),64,5,35)
wire((-200,105),(-219,-194),116,2,34)
bar(-210,101,37,14,42,22)
tie(-218,-192,-160,-202,5,34,8)
sheet([(-209,-200),(-176,-199),(-182,-211),(-203,-227)],56,6)
bake('volute',500,570,.83,15,-6)
# The cage floor is at -66. The back has a half-height gate on the
# machinery side only. Both shoes overlap the fixed +/-152 guide rails.
for end in (-1,1):
 x=119*end
 bar(x,3,11,151,-33,10)
 bar(x*1.07,4,7,145,30,12)
 bar(x*1.07,9,12,154,36,3)
 for h in (66,-57):
  bar(137*end,h,31,11,20,20)
  bar(150*end,h,10,28,20,14)
  ring(143*end,h,9,9,26,10,32)
 tie(x,32,86*end,71,6,-33,5)
 sheet([(x,70),(x-end*22,70),(x,48)],30,4)
 bar(x,-55,22,28,15,39)
bar(0,-74,276,15,1,80);bar(0,-84,252,5,0,91)
# Overhanging canopy with a folded left return, separate from the hoist beam.
sheet([(-144,83),(-135,89),(-111,88),(-75,90),(-41,87),(138,88),(138,83),(-115,83),(-142,78)],0,83)
bar(0,76,258,10,0,62)
tie(-135,85,-127,69,4,36,3)
wire((-106,-83),(-42,-83),12,2.4,-11)
bar(0,70,263,4,0,70)
bar(0,93,106,10,0,34)
bar(0,102,14,13,0,20)
ring(0,115,10,6,0,15,36)
wire((-127,68),(-48,75),26,3,-23)
wire((-114,70),(-41,75),32,1.5,-21)
# Folded side guard, handrail sockets and brake line.
sheet([(69,-66),(119,-66),(117,-10),(100,-12),(93,-18),(73,-21)],-26,4)
tie(70,-18,98,-10,3,-23,5)
tie(98,-10,115,-11,3,-23,5)
for x in [70,114]:bar(x,-32,4,69,-28,4)
tie(68,-4,118,2,4,-27,6)
tie(-119,-27,-81,-33,4,-26,6);tie(-81,-32,-77,-66,4,-27,4)
tie(-79,-34,-115,-59,3,-26,3)
wire((106,74),(88,0),13,3,-26)
bake('skip',334,258,.73,10,-3)
# Floor-mounted winding brake. Keep the upper arc clear of the grip.
sheet([(-18,-5),(-18,0),(-12,2),(-11,8),(-6,12),(1,13),(9,11),(14,6),(16,0),(22,-1),(22,-5)],0,12)
ring(1,3,9,9,7,5)
bar(0,-4,45,3,0,17)
bake('brake',52,48,.45)
# Tapered forged shank, with a raised boss concentric with the pivot.
sheet([(-7,-12),(-5,-5),(-2,3),(-2,17),(2,17),(3,4),(7,-9),(6,-13),(-4,-16)],0,7)
ring(0,-11,6,6,3,6,32)
bake('lever',26,44,.42,9,0)
# Slim turned sleeve on the cab brake.
sections=[(-10,2.6),(-9,3.2),(5,3.4),(8,3.8),(10,3.3),(11,0)]
pts=[(r*cos(tau*j/32),h,r*sin(tau*j/32)) for h,r in sections for j in range(32)]
mesh(pts,[(i*32+j,i*32+(j+1)%32,(i+1)*32+(j+1)%32,(i+1)*32+j) for i in range(len(sections)-1) for j in range(32)])
bake('grip',38,32,.39,8,0)
# Offset ratchet arm clears the gearbox. A transverse grip sits on the palm.
sheet([(-6,-12),(-6,5),(-1,12),(-1,19),(2,19),(2,11),(-2,4),(5,-10),(4,-14),(-3,-16)],0,6)
ring(0,-11,5,5,3,5,32)
bake('ratchet_arm',26,44,.4,8,0)
tie(-10,0,8,0,4,0,5)
bar(-10,0,1.5,5,0,6)
bar(0,-2,5,6,0,6)
bake('crossbar',28,16,.32,8,0)
# Two stacks in a single tension frame, clevis at either end.
for i in [-1,1]:
 bar(33*i,0,5,79,0,9)
 tie(32*i,33,6*i,42,6,0,9)
for i in range(4):bar(0,-26+i*16,77,12.9,0,30)
bar(0,-37,81,7,0,41)
bar(0,34,81,6,0,39)
for i in [-1,1]:ring(0,45*i,8,5,0,11,24)
# Keep the stacked plates face-on so their lit sidewalls cannot read as a second silhouette.
bake('ballast',94,114,.78,0,-1)
# A plate girder with an exposed return, two unequal bays and a utility tray.
bar(0,30,630,12,0,40);bar(0,20,628,10,-6,22)
bar(0,-13,626,6,0,24)
for x in [-301,-129,38,299]:
 bar(x,1,8,30,0,15)
 sheet([(x-20,17),(x+19,17),(x+6,3),(x-6,3)],9,3)
for x,y in [(-304,-128),(-128,37),(37,299)]:
 tie(x,-12,y,18,5,0,8)
sheet([(-251,16),(-18,16),(-20,-15),(-84,-15),(-120,-11),(-192,-11),(-253,-18)],9,7)
bar(227,0,161,29,10,9)
wire((31,2),(183,7),29,3,6)
bake('span',640,88,.82,8,-5)
# Riveted channel pier. The return leg is seen behind the open knee.
for z in (-50,20):
 bar(0,0,26,324,z,19)
 bar(-14,0,4,324,z,26)
 for i in [-1,1]:
  tie(0,33,116*i,154,12,z,10)
  sheet([(i*9,8),(i*9,71),(i*43,76),(i*37,52)],z+7,6)
 bar(0,157,247,14,z,34)
 bar(0,132,55,44,z,23)
 bar(0,-148,46,29,z,33)
bake('pier',274,344,.94,13,-4)
# Lift table. The pad eyes align to the rope ends at x=+/-65.
bar(0,5,151,7,0,39)
for side in [-1,1]:
 x=side*65
 ring(x,13,6,3,0,6,30)
 bar(x,8,10,7,0,9)
 tie(x,2,x-side*17,-12,6,0,6)
 bar(x,-3,10,12,0,32)
bar(0,-12,106,5,0,20)
bar(-17,-3,19,14,0,18)
bar(28,-4,7,15,0,10)
bake('platform',164,50,.6,8,-4)

# Short die and keyed wear plate. The broad sliding stock is drawn separately.
sheet([(-38,-22),(-38,22),(-33,28),(34,28),(37,23),(37,-24)],0,32)
bar(-36,1,5,43,16,5)
bar(0,-23,73,5,0,25)
sheet([(-41,-33),(-41,-25),(-37,-24),(39,-24),(40,-31),(39,-33)],0,34)
bar(37,-19,5,16,0,18)
bake('drop_shoe',94,76,.55,0,0)
# Fixed crosshead and slide ways. Side webs stop at different heights.
sheet([(-217,80),(-217,-14),(-178,-34),(-104,-34),(-98,-24),(42,-24),(65,-38),(182,-38),(217,-20),(217,80)],0,34)
for x in (-130,0,130):
 bar(x,1,96,42,20,12)
for x,h in [(-179,33),(-80,19),(76,26),(178,51)]:
 bar(x,-28-h*.5,11,h+12,7,25)
 tie(x,-28-h*.65,x+(-21 if x<0 else 21),-14,7,4,13)
wire((-214,-11),(-158,-24),26,2,0)
wire((-208,-13),(-161,-26),35,1.5,0)
bake('slide_guide',452,180,.72,5,0)
