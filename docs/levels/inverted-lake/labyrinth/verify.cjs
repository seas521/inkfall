const data=require('./build.cjs'), {network,puzzles,has,types}=require('./model.js')
const {edges,initial,step,solve}=network(data)
const assert=require('node:assert/strict')
assert.deepEqual(puzzles.flatMap(p=>p[1]).sort((a,b)=>a-b),data.rooms.map(r=>r.id))
const key=s=>s.at+69*s.bits
// Only operations which can directly or indirectly affect the outcome.
// All other outcomes add optional routes, never close an existing edge.
const essential=new Set([0,1,2,5,7,8,10,11,13,14,15,16,17,18,19,20,21,22])
for(const all of [false,true]){
 const q=[initial],seen=new Set([key(initial)]),prev=new Map(),solved=new Set()
 for(const s of q){
  if(s.at===31)continue
  const t=solve(s)
  const actions=edges[s.at].map(e=>step(s,e.to))
  if(t){
   const id=Math.log2(t.bits^s.bits)
   solved.add(id)
   if(all||essential.has(id))actions.push(t)
  }
  for(const v of actions){
   if(!v||seen.has(key(v)))continue
   seen.add(key(v));prev.set(key(v),s);q.push(v)
  }
 }
 const valid=new Set()
 for(let i=q.length-1;i>=0;i--){
  const s=q[i]
  if(s.at===31){
   for(const id of essential)if(id!==16&&id!==19)assert(has(s.bits,id))
   assert(has(s.bits,16)||has(s.bits,19))
   valid.add(key(s))
  }
 }
 // Monotone solves increase bits. Walk backwards within each subset of solved rooms.
 for(const k of valid){
  const s={at:k%69,bits:Math.floor(k/69)}
  for(const e of edges[s.at]){
   const p={...s,at:e.to}
   if(seen.has(key(p))&&step(p,s.at))valid.add(key(p))
  }
  const id=puzzles.findIndex(r=>r[2]===s.at)
  if(id>=0&&has(s.bits,id)){
   const p={...s,bits:s.bits^(1<<id)}
   if(seen.has(key(p))&&solve(p))valid.add(key(p))
  }
 }
 assert.equal(valid.size,seen.size)
 assert(q.some(s=>has(s.bits,8)&&!has(s.bits,14))&&q.some(s=>has(s.bits,14)&&!has(s.bits,8)))
 if(all){assert.equal(solved.size,24);assert.equal(new Set(q.map(s=>s.at)).size,69)}
 const route=[]
 for(let s=q.find(s=>s.at===31);s;s=prev.get(key(s)))route.unshift(s.at)
 console.log({all,states:q.length,steps:route.length-1,locations:new Set(route).size,route:route.join(' ')})
}
console.log(types)
