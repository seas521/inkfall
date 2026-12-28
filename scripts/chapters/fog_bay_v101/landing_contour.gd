extends RefCounted
# Visual strata only; walking plane and colliders retain their registration.
const STRATA=[Vector2(0,0),Vector2(8,0),Vector2(19,-5),Vector2(37,-8),Vector2(54,-3),Vector2(73,-13),Vector2(98,-15),Vector2(122,-9),Vector2(147,-12),Vector2(172,-23),Vector2(196,-28),Vector2(222,-18),Vector2(253,-23),Vector2(281,-14),Vector2(321,-27),Vector2(362,-37),Vector2(410,-29),Vector2(452,-43),Vector2(506,-36),Vector2(575,-49),Vector2(650,-43)]
static func sample(source:PackedVector2Array,mapping:Vector2)->PackedVector2Array:
 var output:=PackedVector2Array()
 var cursor:=0
 var strata:=0
 for i in 64:
  var y:=lerpf(source[0].y,source[-1].y,i/63.)
  while cursor<source.size()-2 and source[cursor+1].y<y:cursor+=1
  var a:Vector2=source[cursor];var b:Vector2=source[cursor+1]
  var x:=lerpf(a.x,b.x,clampf((y-a.y)/maxf(.001,b.y-a.y),0.,1.))
  var depth:float=(y-source[0].y)*.5
  while strata<STRATA.size()-2 and STRATA[strata+1].x<depth:strata+=1
  var lo:Vector2=STRATA[strata];var hi:Vector2=STRATA[strata+1]
  var t:=clampf((depth-lo.x)/(hi.x-lo.x),0.,1.)
  # Shorter ledges and broad fractures use an uneven authored rhythm.
  var offset:=lerpf(lo.y,hi.y,lerpf(t,smoothstep(0.,1.,t),.45))
  output.append((Vector2(x,y)-mapping)*.5+Vector2(offset,0))
 return output
