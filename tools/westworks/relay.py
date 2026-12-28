"""blender --background --python tools/westworks/relay.py"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from iron_bake import *

# Turn profiles around the upright shaft. Coordinates in game pixels.
def lathe(x,profile,z=0):
 v=[];f=[]
 for j,(y,r) in enumerate(profile):
  for k in range(48):
   t=k*tau/48
   v.append((x+r*cos(t),y,z+r*sin(t)))
   i=j*48+k;n=j*48+(k+1)%48
   if j:f.append((i-48,i,n,n-48))
 mesh(v,f)
# Bell weight with forged lifting eye and a flared foot.
lathe(0,[(-28,0),(-28,32),(-24,33),(-22,31),(-21,28),(-3,23),(1,21),(5,16),(7,8),(10,8),(10,0)])
ring(0,16,10,4,0,6)
bake('relay_bell',80,66,.69,16,-5)
# Quarter turn nozzle. An elliptical opening reveals the lip on the dark side.
for k in range(3):
 v=[];f=[]
 for j in range(25):
  t=pi*.5*j/24
  for i in range(48):
   a=tau*i/48
   r=16-4*t+(3 if j in (0,1,23,24) else 0)
   if k==1:r-=3
   if k==2:r=17.5
   x=-26+(36+r*cos(a))*cos(t)
   y=-19+(36+r*cos(a))*sin(t)
   v.append((x,y,r*sin(a)))
   n=j*48+i;m=j*48+(i+1)%48
   if j and (k<2 or j in (10,11)):f.append((n-48,m-48,m,n))
 mesh(v,f)
bar(9,-22,51,7,0,35)
tie(-19,-19,-4,0,4,12,4)
bar(1,-26,68,4,0,41)
bake('relay_elbow',84,68,.66,-19,-6)
# Dynamo trolley on two small rail wheels.
for x in [-29,29]:
 for z in [-13,13]:
  ring(x,-17,11,10,z,6)
  ring(x,-17,5,5,z+4,3)
 tie(x*1.55,-8,x*1.34,8,3,0,26)
 lathe(x*.95,[(0,6),(6,6),(7,9),(10,8),(11,4),(14,7),(17,6),(18,3),(22,3),(22,0)])
bar(0,-6,91,6,0,30)
bar(0,-1,78,6,0,28)
ring(0,4,18,17,0,24)
ring(0,4,13,4,14,5)
ring(0,4,6,6,16,4)
wire((-28,21),(28,21),14,2,-8)
bake('relay_cart',112,68,.61,10,-6)
# Coil pair under a common yoke, large central opening.
for x in [-33,33]:
 lathe(x,[(-38,0),(-38,13),(-31,13),(-30,22),(-25,22),(-24,18),(2,18),(3,22),(8,22),(9,13),(19,13),(19,0)])
 tie(x,13,x*.4,34,6,0,10)
 wire((x-18,-4),(x+17,-8),14,3,15)
bar(0,15,101,10,0,34)
ring(0,31,11,4,0,10)
bake('relay_magnet',128,94,.7,9,-4)
# Bridging contact bar. Recessed web and projecting pole shoes.
bar(0,5,178,6,0,22)
bar(0,-5,174,4,0,17)
for x in [-80,-52,-14,14,52,80]:
 tie(x,-6,x*.93,4,6,0,10)
for x in [-79,79]:
 bar(x,-8,20,5,0,15)
bake('relay_bridge',196,30,.52,6,-5)
# One quarter turn, four identical blades. Bake together so root occlusion
# and the edge highlights change continuously through the cycle.
for frame in range(32):
 cx=(frame%4-1.5)*280;cy=(3.5-frame//4)*76
 for blade in range(4):
  v=[];f=[]
  for j in range(26):
   u=j/25
   for i in range(13):
    t=i/12-.5
    r=16+111*u-16*(t+.07)**2*u**9
    chord=14+38*sin(1.68*u)-7*u**9
    pitch=1.11-.65*u
    a=tau*(blade+frame/32)/4+.32*u*u+atan2(chord*t*cos(pitch),r)
    v.append((cx+r*cos(a),cy+chord*t*sin(pitch)+5*(1-4*t*t)-.066*r*sin(a),r*sin(a)))
    n=j*13+i
    if j*i:f.append((n-14,n-13,n,n-1))
  mesh(v,f)
 lathe(cx,[(cy+y,r) for y,r in [(-20,0),(-20,14),(-11,15),(-9,24),(5,24),(8,18),(16,16),(21,9),(22,0)]])
bake('relay_impeller',1120,608,.72,0,0)
lathe(0,[(-57,0),(-57,33),(-46,34),(-40,28),(7,28),(16,24),(22,12),(27,10),(28,8),(60,8)])
for j in range(5):lathe(0,[(j*8-33,27),(j*8-33,34),(j*8-30,34),(j*8-29,27)])
bar(0,-50,87,11,0,57)
bake('relay_motor',100,130,.6,6,-4)
lathe(0,[(-50,0),(-50,16),(-43,16),(-40,11),(-34,8),(-15,6),(37,6),(42,11),(50,11),(50,0)])
for j in range(4):lathe(0,[(j*11-6,5),(j*11-6,13),(j*11-4,13),(j*11,6)])
bake('relay_shoe',40,112,.51,7,-5)
