"""Run with Blender --background --python tools/build_rift_silk.py from the project root."""
from pathlib import Path
import math
import random
import bpy
from mathutils import Vector, geometry

ROOT = Path.cwd()
out = ROOT / "artifacts/forest-rift/silk/rebuild"
out.mkdir(parents=True, exist_ok=True)
rng = random.Random(8267)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()

def mesh(name, vertices, edges, faces):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, edges, faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    return obj

def packed(name, kind, values):
    return "metadata/%s = Packed%sArray(%s)\n" % (name, kind, ", ".join(
        str(round(float(v), 4)) if kind.startswith("Vector") else str(int(v)) for v in values))

def flattened(items):
    return [v for item in items for v in item]

# Distribute silk over an oblique, folded sheet between offset points in both banks.
# Units are Godot pixels. Blender Y recedes into the forest, Z points upwards.
anchors = [(-6,-17),(-3,0),(-7,24),(116,29),(119,7),(117,-21)]
sites = [Vector(p) for p in anchors]
for i in range(61):
    x = (rng.random()**1.55 if i%3 else rng.random())*111+1
    sites.append(Vector((x,rng.uniform(-16,24))))
positions, edges, faces, *_ = geometry.delaunay_2d_cdt(sites, [], [], 0, .0001)
verts = [(p.x,p.y,-4-11*math.sin(math.pi*max(0,min(1,p.x/114)))+
          .16*p.y+2*math.sin(p.x*.055+p.y*.085)) for p in positions]
supports = [i for i,p in enumerate(positions) if any((a-p).length < .01 for a in sites[:6])]
web = mesh("Cliff lip • load bearing silk",verts,edges,faces[:])
# The second piece starts spread out from the left anchorage. Its length winds around
# the load through the depth axis, allowing the camera to see the underside turn over.
sheet, wrapped, uv, quads = [], [], [], []
cols, rows = 24, 46
for j in range(rows+1):
    v = j/rows
    for i in range(cols+1):
        u = i/cols
        sx = 2*u-1
        girth = max(.035,1-abs(sx)**2.6)**.55
        phase = v*math.tau*1.13+.22*sx+.09*math.sin(5*u+4*v)
        fold = 1+.08*math.sin(2*phase+5*u)+.045*math.cos(9*u-3*phase)
        radius = girth*fold
        x = sx*39 + 3*math.sin(phase+sx)*girth
        z = (23+23*radius*math.cos(phase+math.pi))*(1+.09*sx)-1.4*sx
        y = 21*radius*math.sin(phase)
        wrapped.append((x,y,max(-1,z)))
        sheet.append((sx*(25+16*v)+18*(1-v), (v-.35)*67, -2+3*math.sin(8*u+3*v)+1.2*math.sin(15*v)))
        uv.append((u,v))
        if i and j:
            n=len(sheet)-1
            quads.append([n-cols-2,n-cols-1,n,n-1])
apron=mesh("Loose capture silk • roll toward bank",sheet,[],quads)
apron.shape_key_add(name="On soil")
key=apron.shape_key_add(name="Rolled over swarm")
for pt,co in zip(key.data,wrapped):
    pt.co=co
bpy.ops.wm.save_as_mainfile(filepath=str(out/"cliff-silk.blend"))
data='[gd_resource type="Resource" format=3]\n\n[resource]\n'
data+=packed("web","Vector3",flattened(verts))+packed("pins","Int32",supports)
data+=packed("links","Int32",flattened(edges))+packed("cells","Int32",flattened(faces))
data+=packed("apron","Vector3",flattened(sheet))+packed("wound","Vector3",flattened(wrapped))
data+=packed("uv","Vector2",flattened(uv))
data+=packed("indices","Int32",flattened([[a,b,c,a,c,d] for a,b,c,d in quads]))
(ROOT/"assets/art/forest_rift/cliff-silk.tres").write_text(data)
