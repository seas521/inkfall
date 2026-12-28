#!/usr/bin/env python3
"""Inventory the formal chapter dependency graph and all source assets, stdlib only.
A literal reference is NOT proof that a layer is enabled. Runtime snapshots and
manual source review remain separate evidence. No game asset is rewritten.
"""
from pathlib import Path
import collections,csv,json,re,struct,subprocess
from datetime import datetime
from zoneinfo import ZoneInfo
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'docs/art/chapter-01-study'
REF=re.compile(r'''["'](res://[^"'\n]+)["']''')
EXCLUDED=('scripts/chapters/maze_entrance/','assets/art/maze-canopy-','scenes/chapters/maze_entrance')
TEXT={'.gd','.gdshader','.gdshaderinc','.tscn','.tres','.gltf'}
FRAMES=re.compile(r'/f_\d+\.(png|webp)$')

def strings(path):
 try:return path.read_text(errors='replace')
 except OSError:return ''

def dimensions(path):
 try:
  with path.open('rb') as f:
   head=f.read(32)
   if head.startswith(b'\x89PNG\r\n\x1a\n'):
    w,h=struct.unpack('>II',head[16:24]);return w,h,str(head[25] in (4,6))
   if head[:2]==b'\xff\xd8':
    f.seek(2)
    while True:
     c=f.read(1)
     if not c:break
     if c!=b'\xff':continue
     while c==b'\xff':c=f.read(1)
     marker=c[0]
     if marker in (0xd8,0xd9) or 0xd0<=marker<=0xd7:continue
     length=struct.unpack('>H',f.read(2))[0]
     if marker in (0xc0,0xc1,0xc2,0xc3,0xc5,0xc6,0xc7,0xc9,0xca,0xcb,0xcd,0xce,0xcf):
      _,h,w=struct.unpack('>BHH',f.read(5));return w,h,'False'
     f.seek(length-2,1)
 except (OSError,ValueError,struct.error,IndexError):pass
 return '','',''

def main():
 OUT.mkdir(parents=True,exist_ok=True)
 queue=collections.deque(['scenes/chapters/chapter_01_route.tscn','scripts/effects/film_look.gd'])
 seen=set();owners=collections.defaultdict(set);edges=[];excluded=[];missing=[]
 while queue:
  name=queue.popleft()
  if name in seen:continue
  if name.startswith(EXCLUDED):excluded.append(name);continue
  path=ROOT/name
  if not path.exists():missing.append(name);continue
  seen.add(name)
  if path.suffix not in TEXT:continue
  for line_no,line in enumerate(strings(path).splitlines(),1):
   # Comments may explain retired assets; do not turn them into dependencies.
   if line.lstrip().startswith(('#','//')):continue
   for match in REF.finditer(line):
    target=match.group(1)[6:]
    if any(x in target for x in ('%','{','\\')) or target.endswith('/'):continue
    if not (ROOT/target).is_file():continue
    owners[target].add(f'{name}:{line_no}')
    edges.append({'source':name,'line':line_no,'target':target,'kind':'literal-declaration'})
    queue.append(target)
 # Runtime dynamic layer array in the real composition, not just preload().
 composition='scripts/demos/fog_bay_static_v90/composition.gd'
 text=strings(ROOT/composition)
 for item in re.search(r'const LAYERS=\[(.*?)\]',text,re.S).group(1).split(','):
  match=re.search(r'"([^"]+\.png)"',item)
  if match:
   target='assets/art/fog_bay_static_v90/'+match.group(1)
   seen.add(target);owners[target].add(composition+':dynamic LAYERS')
 # Register the actor library by canonical manifest, not by old prototype dirs.
 manifest='scripts/actors/hood_actor_manifest.gd'
 data=json.loads(re.search(r'const CLIPS := (.*)',strings(ROOT/manifest)).group(1))
 clips=[];actor_paths={}
 for name,entry in data.items():
  group=entry['group'];directory=f'assets/art/actors/hood_boy/{group}/{name}'
  files=sorted((ROOT/directory).glob('f_*.png'))
  clips.append({'clip':name,'group':group,'frames_declared':int(entry['frames']),'frames_present':len(files),'fps':entry['fps'],'loop':entry['loop'],'root':json.dumps(entry['root']), 'directory':directory,'frame_pattern':directory+'/f_%03d.png'})
  for file in files:actor_paths[file.relative_to(ROOT).as_posix()]=name
 rows=[]
 for path in sorted((ROOT/'assets').rglob('*')):
  if not path.is_file() or path.suffix in ('.import','.uid'):continue
  name=path.relative_to(ROOT).as_posix()
  if path.name.startswith('.'):continue
  w,h,alpha=dimensions(path) if path.suffix.lower() in ('.png','.jpg','.jpeg') else ('','','')
  if name.startswith('assets/art/maze-canopy-'):
   status='unaccepted-current-work';reuse='Do not use as formal chapter baseline'
  elif name in actor_paths:
   status='canonical-actor-manifest';reuse='Reuse existing clip and tracked roots; load owning group'
  elif name in seen:
   status='declared-in-chapter-closure';reuse='Check active role, placement, material and physics before reuse'
  elif '/prototypes/' in name or '/legacy' in name:
   status='prototype-or-legacy-path';reuse='Reference only unless explicitly authorized'
  else:
   status='present-not-proven-active';reuse='Not automatically obsolete; review provenance and callers'
  family='/'.join(name.split('/')[:5]) if name.startswith('assets/art/actors/') else '/'.join(name.split('/')[:-1])
  rows.append({'path':name,'family':family,'type':path.suffix.lower().lstrip('.'),'bytes':path.stat().st_size,'width':w,'height':h,'has_alpha_channel':alpha,'status':status,'actor_clip':actor_paths.get(name,''),'owners':'; '.join(sorted(owners.get(name,()))),'reuse':reuse})
 fields=list(rows[0])
 with (OUT/'assets.csv').open('w',newline='',encoding='utf-8-sig') as f:
  writer=csv.DictWriter(f,fieldnames=fields);writer.writeheader();writer.writerows(rows)
 with (OUT/'actor-clips.csv').open('w',newline='',encoding='utf-8-sig') as f:
  writer=csv.DictWriter(f,fieldnames=list(clips[0]));writer.writeheader();writer.writerows(clips)
 families=collections.defaultdict(lambda:{'files':0,'bytes':0,'statuses':collections.Counter()})
 for row in rows:
  family=families[row['family']];family['files']+=1;family['bytes']+=row['bytes'];family['statuses'][row['status']]+=1
 family_rows=[{'family':name,'files':value['files'],'bytes':value['bytes'],'statuses':json.dumps(value['statuses'],ensure_ascii=False,sort_keys=True)} for name,value in sorted(families.items())]
 with (OUT/'asset-families.csv').open('w',newline='',encoding='utf-8-sig') as f:
  writer=csv.DictWriter(f,fieldnames=list(family_rows[0]));writer.writeheader();writer.writerows(family_rows)
 code=[{'path':name,'lines':len(strings(ROOT/name).splitlines()),'functions':len(re.findall(r'^\s*(?:static )?func ',strings(ROOT/name),re.M))} for name in sorted(seen) if (ROOT/name).suffix in TEXT]
 with (OUT/'source-map.csv').open('w',newline='',encoding='utf-8-sig') as f:
  writer=csv.DictWriter(f,fieldnames=['path','lines','functions']);writer.writeheader();writer.writerows(code)
 summary={'generated_date':'2026-12-03','roots':['scenes/chapters/chapter_01_route.tscn','scripts/effects/film_look.gd'],'asset_source_files':len(rows),'asset_bytes':sum(r['bytes'] for r in rows),'literal_resource_closure':len(seen),'text_sources':len(code),'literal_edges':len(edges),'canonical_actor_frames_declared':sum(int(c['frames_declared']) for c in clips),'actor_frame_count_differences':[{'clip':c['clip'],'declared':c['frames_declared'],'present':c['frames_present']} for c in clips if c['frames_declared']!=c['frames_present']],'canonical_actor_clips':len(clips),'canonical_actor_frames_present':len(actor_paths),'families':len(families),'statuses':dict(collections.Counter(r['status'] for r in rows)),'excluded_unaccepted_branches':sorted(set(excluded)),'missing_literals':sorted(set(missing)),'limitations':['Literal closure describes declarations, not branch activation.','Dynamic actor frame paths are resolved separately through the manifest.','Only known dynamic static-scene layer arrays are expanded; other dynamic paths may require manual review.','An alpha channel does not by itself prove clean transparency or a correct root/contact anchor.','File existence and version number do not prove approval or active formal use.']}
 summary['generated_date']=datetime.now(ZoneInfo('Asia/Shanghai')).date().isoformat()
 revision=subprocess.run(['git','rev-parse','HEAD'],cwd=ROOT,capture_output=True,text=True)
 summary['git_head']=revision.stdout.strip() if revision.returncode==0 else None
 summary['snapshot_scope']='Current working files, including uncommitted changes; git_head alone cannot reproduce this snapshot.'
 (OUT/'inventory-summary.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2)+'\n')
 (OUT/'dependencies.json').write_text(json.dumps(edges,ensure_ascii=False,indent=2)+'\n')
 assert all((ROOT/r['path']).is_file() for r in rows)
 assert not any(r['path'].endswith('.import') for r in rows)
 print(json.dumps(summary,ensure_ascii=False,indent=2))
if __name__=='__main__':main()
