const {paths,rooms}=require('./build.cjs'),{choices,yes,chapters}=require('./story.js'),assert=require('node:assert/strict')
assert.deepEqual(chapters.flatMap(c=>c[1]).sort((a,b)=>a-b),rooms.map(r=>r.id))
const key=s=>s.bits*100+s.at
const initial={at:0,bits:0}, nodes=[initial], prev=new Map([[0,null]]),back=new Map(),ends=[]
for(const s of nodes){
 if(s.at===31){
  for(const i of [0,1,2,6,7,8,10,11,12,13,14,15])assert(yes(s,i))
  ends.push(s)
 }
 for(const to of choices(s,paths)){
  const k=key(to)
  if(!back.has(k))back.set(k,[])
  back.get(k).push(key(s))
  if(prev.has(k))continue
  prev.set(k,s);nodes.push(to)
 }
}
// Remove only the upward ride, keeping every other action and both wings available.
const withoutLift=new Map([[0,initial]])
for(const s of withoutLift.values()){
 assert(![8,9,31].includes(s.at)&&!yes(s,2),'bypassed west lift at '+s.at)
 for(const t of choices(s,paths)){
  if(s.at===4&&t.at===8)continue
  if(!withoutLift.has(key(t)))withoutLift.set(key(t),t)
 }
}
assert(exits(9).some(o=>o.at===5))
assert(!exits(5).some(o=>o.at===9))
const ok=new Set(ends.map(key))
for(const k of ok)for(const from of back.get(k)||[])ok.add(from)
assert.equal(ok.size,nodes.length)
assert.equal(new Set(nodes.map(s=>s.at)).size,69)
for(const [a,b] of [[2,7],[7,2],[11,12],[12,11]])assert(nodes.some(s=>yes(s,a)&&!yes(s,b)))
for(const [a,b,c] of [[false,false,false],[true,true,false],[true,false,true],[false,false,true]])assert(ends.some(s=>yes(s,3)===a&&yes(s,4)===b&&yes(s,5)===c&&!yes(s,9)))
const route=[]
for(let s=ends[0];s;s=prev.get(key(s)))route.unshift(s.at)
console.log({states:nodes.length,returnable:ok.size,ends:ends.length,shortest:route.join(' '),distinct:new Set(route).size})

// Deliberately lose all six first attempts. For each device test both
// recoveries, in combination, using only the actions available to a player.
for(let mask=0;mask<64;mask++){
 let s=initial
 function walk(...moves){
  for(const id of moves){
   const action=choices(s,paths).find(o=>typeof id==='string'?o.title.includes(id):o.at===id)
   assert(action,'unavailable '+id+' at '+s.at)
   s=action
  }
 }
 walk(1,2,2,3,4,8,9,33,'没抓稳')
 if(mask&1)walk(33,9,10,35,36,39,40)
 else walk(37,40)
 walk(41,41,43,44,'错过岔轨')
 if(mask&2)walk(42,'逐块',40,41)
 else walk(43,'攀上',41)
 walk(6,5,4,3,22,23,24,25,57,'惊飞',63)
 if(mask&4)walk(61,'移布',57,'亮斑',59,60,64)
 else walk('反转',66,65,'乘风')
 walk(64,65,68,'破口')
 if(mask&8)walk(65,'撬开',66)
 else walk(66,'百叶')
 walk(67,24,23,22,3,11,13,17,18,45,'滑脱')
 if(mask&16)walk(49,'泄风口',48)
 else walk('短骨')
 walk(47,47,50,52,19,19,52,54,55,'脱槽')
 if(mask&32)walk(53,'千斤顶')
 else walk(54,'滚木')
 walk(52,52,19,20,67,24,26,27,28,28,2,31)
 assert.equal(s.at,31)
 for(const id of [3,16,17,18,19,20])assert(yes(s,id))
}
console.log('64 combined six-miss walks passed')

function exits(at,bits=1){return choices({at,bits},paths)}
assert(!exits(4).some(o=>o.at===7))
const blown=exits(7).find(o=>o.at===4)
assert(yes(blown,21)&&!exits(4,blown.bits).some(o=>o.at===7))
const brace=exits(43).find(o=>yes(o,22))
const cart=exits(41,brace.bits).find(o=>yes(o,1))
assert(!exits(44,cart.bits).some(o=>yes(o,17)))
assert(exits(44,cart.bits).some(o=>yes(o,2)))
assert(!exits(43,3).some(o=>yes(o,22)))
