const assert=require('node:assert/strict')
const m=require('./logic.js')(require('./routes.json'))
const E=m.paths,N=m.rooms
const ids=new Map(), states=[],graph=[],reverse=[]
function add(s) {
  const key=JSON.stringify(s)
  if(ids.has(key))return ids.get(key)
  const i=states.length; ids.set(key,i);states.push(s);graph.push([]);reverse.push([])
  return i
}
function connect(i,s,e,label) {
  const j=add(s)
  if(i===j)return
  graph[i].push({j,e,label});reverse[j].push(i)
}
add(m.initial)
for(let i=0;i<states.length;i++){
  const s=states[i]
  for(const [b,e] of m.adj[s.at]){
    const t=m.walk(s,e)
    if(t){assert.equal(t.at,b);connect(i,t,e,N[b].name)}
  }
  for(const a of m.actions(s))connect(i,a.state,a.edge,a.label)
}
const exits=states.flatMap((s,i)=>s.at===31?[i]:[])
assert.ok(exits.length)
const good=new Set(exits)
for(const i of good)for(const j of reverse[i])good.add(j)
assert.equal(good.size,states.length,'unrecoverable states')
assert.equal(new Set(states.map(s=>s.at)).size,69)
const seen=new Set(graph.flat().map(g=>g.e))
assert.equal(seen.size-1,E.length)
assert.deepEqual(E.filter(e=>e.from===31||e.to===31).map(e=>[e.from,e.to,e.type]),[[2,31,'gate']])
const firstGate=m.walk(m.walk(m.initial,0),1)
assert.equal(firstGate.at,2)
assert.deepEqual(m.petals(firstGate),[false,false,false])
assert.ok(states.some(s=>s.at===2 && m.petals(s).filter(Boolean).length===1))
assert.ok(states.some(s=>s.at===2 && m.petals(s).filter(Boolean).length===2))
for(const s of states){
  if(s.at===31)assert.ok(m.open(s))
  if(s.end)assert.ok(s.dew && s.moth===7 && m.beam(s) && s.water===2)
  if(s.bone)assert.ok(m.wind(s))
  if(s.water===2)assert.ok(s.jet && s.rope===2 && s.bone)
  if(s.at===2)assert.equal(!!m.walk(s,E.findIndex(e=>e.type==='gate')),m.open(s))
}
console.log(states.length,'states, all recoverable;',seen.size-1,'live paths')
// Force each pool solution, and postpone the west puzzle until after the canopy.
function canReach(allowed,goal) {
  const q=new Set([0])
  for(const i of q){
    if(goal(states[i]))return true
    for(const a of graph[i])if(allowed(states[i],states[a.j]))q.add(a.j)
  }
  return false
}
const escaped=s=>s.at===31
for(const k of [4,6])assert.ok(canReach((_,t)=>t.moth!==k,escaped))
const missedWest=s=>s.at===2 && s.end && !s.shell
assert.ok(canReach((_,t)=>!t.shell,missedWest))
for(const start of states.filter(missedWest)){
  const reachable=new Set([ids.get(JSON.stringify(start))])
  for(const i of reachable)for(const {j,e} of graph[i]){
    if(e<0 || E[e].phase===1 || E[e].type==='gate')reachable.add(j)
  }
  assert.ok(exits.some(i=>reachable.has(i)),'missing west flower forces a second expedition')
}
assert.ok(canReach((_,t)=>!t.water || t.shell===2,escaped))
for(const k of [0,1,2]){
  assert.equal(canReach((_,t)=>!m.petals(t)[k],escaped),false)
  assert.ok(states.some(s=>s.at===2 && m.petals(s)[k]===false))
}
assert.equal(canReach((_,t)=>t.moth!==4 && t.moth!==6,escaped),false)
// For each stage, assign cost only to first use of a room/edge in its partition.
// Discard any label whose used set contains a cheaper subset at the same state.
const owner=Array(N.length).fill(99)
for(const e of E)for(const n of [e.from,e.to])owner[n]=Math.min(owner[n],e.phase)
function minSet(stage,rooms) {
  const bit=i=>1n<<BigInt(i)
  const used=states.map(()=>[])
  const queues=[[]]
  function offer(j,set,c){
    if(used[j].some(s=>(s&set)===s))return
    used[j]=used[j].filter(s=>(s&set)!==set)
    used[j].push(set)
    if(!queues[c])queues[c]=[]
    queues[c].push([j,set])
  }
  offer(0,rooms&&stage===1?1n:0n,0)
  for(let c=0;c<queues.length;c++)for(const [i,set] of queues[c]) {
    if(!used[i].includes(set))continue
    if(m.open(states[i]))return c+(rooms&&stage===1?1:0)
    for(const {j,e} of graph[i]){
      const id=rooms?states[j].at:e
      const next=id>=0&&(rooms?owner[id]:E[id].phase)===stage?set|bit(id):set
      offer(j,next,c+Number(next!==set))
    }
  }
  throw Error('exit unreachable')
}
const route=[0],prev=new Map([[0,null]])
for(const i of route){
  if(states[i].at===31){
    const steps=[],rooms=new Set(),edges=new Set()
    let k=i
    while(k!==0){const item=prev.get(k);steps.push(item.label);rooms.add(states[k].at);if(item.e>=0)edges.add(item.e);k=item.i}
    console.log('Shortest action sequence',steps.length,'steps,',rooms.size+1,'rooms,',edges.size,'paths')
    if(process.argv.includes('--solution'))console.log(steps.reverse().join(' → '))
    break
  }
  for(const a of graph[i])if(!prev.has(a.j)){prev.set(a.j,{i,...a});route.push(a.j)}
}
for(const rooms of [true,false]){
  const costs=[1,2,3,4].map(s=>minSet(s,rooms))
  const total=costs.reduce((a,b)=>a+b)
  console.log(rooms?'rooms':'paths',costs,total)
  assert.ok(total>=(rooms?52:51),'route too short before the gate opens')
}
