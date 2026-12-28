import bpy as b, numpy as np
from math import *
from pathlib import Path
from mathutils import Vector,Euler
out=Path.cwd()/'assets/art/westworks/ironworks'
out.mkdir(exist_ok=True,parents=True)
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene
sc.render.engine='CYCLES'
sc.cycles.samples=12
sc.cycles.max_bounces=1
# A broad shaft grazing the side faces. Leave the front webs in shadow.
sun=b.data.lights.new("Shaft",'SUN')
sun.energy=3.4
sun.angle=.24
lamp=b.data.objects.new("Shaft",sun)
sc.collection.objects.link(lamp)
lamp.rotation_euler=Vector((.78,-.63,.17)).to_track_quat('-Z','Y').to_euler()
sc.world=b.data.worlds.new("Pit")
sc.world.color=(0,0,0)
sc.cycles.use_denoising=False
sc.render.film_transparent=True
sc.render.image_settings.file_format='PNG'
sc.render.image_settings.color_mode='RGBA'
sc.view_settings.view_transform='Standard'
cam=b.data.cameras.new('Ortho')
cam.type='ORTHO'
cam.clip_end=4000
sc.camera=b.data.objects.new('Lens',cam)
sc.collection.objects.link(sc.camera)
sc.camera.location=(0,0,1200)
verts=[];faces=[]
def mesh(v,f):
 n=len(verts);verts.extend(v);faces.extend([tuple(i+n for i in q) for q in f])
def sheet(points,z,d):
 n=len(points)
 mesh([(x,y,a) for a in (z-d/2,z+d/2) for x,y in points],[list(reversed(range(n))),list(range(n,2*n))]+[(j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n)])
def bar(x,y,w,h,z=0,d=6):
 sheet([(x-w/2,y-h/2),(x+w/2,y-h/2),(x+w/2,y+h/2),(x-w/2,y+h/2)],z,d)
def tie(x,y,a,c,w,z=0,d=4):
 u=(c-y)*w*.5/hypot(a-x,c-y);v=(x-a)*w*.5/hypot(a-x,c-y)
 sheet([(x+u,y+v),(a+u,c+v),(a-u,c-v),(x-u,y-v)],z,d)
def ring(x,y,r,t,z,d,n=128):
 coords=[(x+k*cos(tau*i/n),y+k*sin(tau*i/n),a) for i in range(n) for k,a in [(r,z+d/2),(r-t,z+d/2),(r-t,z-d/2),(r,z-d/2)]]
 mesh(coords,[(i*4+j,i*4+(j+1)%4,((i+1)%n)*4+(j+1)%4,((i+1)%n)*4+j) for j in range(4) for i in range(n)])
def wire(a,c,s,w,z):
 p=a
 for i in range(1,25):
  t=i/24;q=(a[0]+(c[0]-a[0])*t,a[1]+(c[1]-a[1])*t-4*s*t*(1-t))
  tie(*p,*q,w,z,w);p=q
def bake(name,w,h,blur,yaw=8,pitch=-4):
 m=b.data.meshes.new(name);m.from_pydata(verts,[],faces);m.update()
 verts.clear();faces.clear()
 ob=b.data.objects.new(name,m);sc.collection.objects.link(ob)
 ob.rotation_euler=Euler((radians(pitch),radians(yaw),0))
 sc.render.resolution_percentage=100
 sc.render.resolution_x=w*2;sc.render.resolution_y=h*2
 cam.ortho_scale=max(w,h)
 sc.render.filepath=str(out/(name+'.png'))
 b.ops.render.render(write_still=True)
 im=b.data.images.load(sc.render.filepath,check_existing=False)
 buf=np.empty(w*h*16,np.float32);im.pixels.foreach_get(buf)
 rgba=buf.reshape(h*2,w*2,4);a=rgba[:,:,3]
 # Filter premultiplied coverage and illumination together. Broad
 # rolls of light are interrupted where the metal turns away.
 y,x=np.mgrid[0:h*2,0:w*2].astype(np.float32)
 # Blender exposes this PNG as byte-backed pixels. Recover linear
 # irradiance before mapping the grazing faces into the toe of the film.
 light=rgba[:,:,0]**2.2
 edge=(.67+.17*np.sin(x*.037+y*.072)+.16*np.sin(y*.031-x*.013))
 gain=.098 if name in ('rotor','throat') else .157
 value=(.009+np.minimum(np.maximum(light-.032,0.)*.25,gain))*edge
 layers=np.stack([a,a*value],axis=-1)
 for ax in [0,1]:
  sigma=blur*1.55;k=ceil(3*sigma);weights=np.exp(-.5*(np.arange(-k,k+1)/sigma)**2)
  pad=[(0,0)]*3;pad[ax]=(k,k);p=np.pad(layers,pad)
  layers=sum(v*(p[i:i+a.shape[0],:] if ax==0 else p[:,i:i+a.shape[1]]) for i,v in enumerate(weights/weights.sum()))
 # Disturb the silhouette at stock scale, without roughening the whole face.
 # The operator's grip and rail contacts keep their registration.
 amp={'drop_shoe':.58,'slide_guide':.48,'volute':1.1,'skip':.95,'span':1.35,'pier':.8,'platform':.55,'ballast':.7}.get(name,0.)
 if amp:
  rng=np.random.default_rng(sum(map(ord,name)))
  def field(period):
   grid=rng.normal(size=(2*h//period+2,2*w//period+2))
   i,j=(y//period).astype(int),(x//period).astype(int)
   u,v=x/period-j,y/period-i
   return (1-v)*((1-u)*grid[i,j]+u*grid[i,j+1])+v*((1-u)*grid[i+1,j]+u*grid[i+1,j+1])
  def offset():
   return amp*(field(34)*.7+field(8)*.62+field(3)*.38)
  xx=np.clip(x+offset(),0,w*2-1.01);yy=np.clip(y+offset(),0,h*2-1.01)
  i,j=yy.astype(int),xx.astype(int)
  u=(xx-j)[:,:,None];v=(yy-i)[:,:,None]
  layers=(1-v)*((1-u)*layers[i,j]+u*layers[i,j+1])+v*((1-u)*layers[i+1,j]+u*layers[i+1,j+1])
 rgba[:,:,:3]=(layers[:,:,1]/np.maximum(layers[:,:,0],.005))[:,:,None]
 rgba[:,:,3]=layers[:,:,0]
 im.pixels.foreach_set(buf);im.save()
 b.data.images.remove(im);ob.hide_render=True
