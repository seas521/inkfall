const assert=require('node:assert/strict')
const fs=require('node:fs')
const lake=require('../logic.js')
const study=require('./walk.js')
const source=fs.readFileSync(__dirname+'/index.html','utf8')
const data=JSON.parse(source.match(/const lake=lakeModel\((.+)\)<\/script>/)[1])
const m=lake(data), w=study(m), complete=study(lake(require('../routes.json')))
const key=s=>JSON.stringify(s)
const all=new Set([key(w.start)])
const reached=new Set(), stages=new Set()
let final=0
for(const id of all){
  const s=JSON.parse(id)
  assert.equal(m.open(s),false)
  const choices=w.options(s)
  assert.deepEqual(choices,complete.options(s))
  for(const a of choices){
    if(!a.state)continue
    all.add(key(a.state))
    if(a.route)for(const n of a.route)reached.add(n)
    if(s.at===40 && !s.patch && a.state.patch)assert.ok(s.nut===2 && s.feed)
    if(!s.water && a.state.water)assert.ok(m.lifted(s) && s.at===41)
  }
  if(s.at===2)stages.add([s.shell,s.water].join('/'))
  if(w.won(s)){final++;continue}
  assert.ok(w.hint(s)?.state)
}
for(const state of ['0/0','2/0','0/1','2/1'])assert.ok(stages.has(state))
assert.ok(final>0)
let s=w.start,steps=0
while(!w.won(s)){
  assert.ok(steps++<50)
  s=w.hint(s).state
}
console.log('Reachable states',all.size,'walkable locations (including start)',reached.size+1,'sample successful steps',steps)
