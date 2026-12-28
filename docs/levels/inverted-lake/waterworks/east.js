// A route study. Time is compressed; both banks advance on one clock.
const $=id=>document.getElementById(id)
const text=(id,value)=>{if($(id).textContent!==value)$(id).textContent=value}
const att=(id,key,value)=>$(id).setAttribute(key,value)
const move=(id,y)=>att(id,'transform','translate(0 '+y+')')
const visible=(id,on)=>$(id).style.opacity=on?1:0
const clamp=n=>Math.max(0,Math.min(1,n))
const toward=(n,target,step)=>n+Math.sign(target-n)*Math.min(Math.abs(target-n),step)
const meter=document.createElement('div')
meter.id='meter'
meter.innerHTML='<button id="westTab">西岸 · 上游<small id="westState"></small></button><div>总井水位<progress id="gauge" max="1" aria-label="总井水位"></progress><small id="surface"></small></div><button id="eastTab">东岸 · 下游<small id="eastState"></small></button>'
document.querySelector('header').after(meter)
function showBank(){
 const east=location.hash==='#east'
 $('westPanel').hidden=east;$('eastPanel').hidden=!east
 att('eastTab','aria-pressed',east);att('westTab','aria-pressed',!east)
 document.title=east?'东岸 · 清栅排水':'西岸 · 引水试验'
}
$('westTab').onclick=()=>location.hash='west'
$('eastTab').onclick=()=>location.hash='east'
window.addEventListener('hashchange',showBank)
showBank()
const retry=document.createElement('button')
retry.textContent='重试当前岸'
document.querySelector('header').insertBefore(retry,document.querySelector('header button'))
retry.onclick=()=>{
 if(location.hash==='#east')e=initialEast()
 else w=initialWest()
 draw()
}
document.querySelector('header button:last-child').textContent='重置两岸'
let w,e
function initialWest(){return {tank:1,feed:false,fill:0,gate:true,flow:false,tail:0,tried:false}}
function initialEast(){return {gate:true,pressure:1,lift:0,pulling:false,jam:0,well:1,front:0,passing:false}}
function reset(){
 w=initialWest();e=initialEast()
 draw()
}
$('pump').onclick=()=>{
 if(w.feed||w.tank<.999||w.fill>=1)return
 w.feed=w.tried=true;draw()
}
$('gate').onclick=()=>{w.gate=!w.gate;tick(0)}
$('feedGate').onclick=()=>{e.gate=!e.gate;tick(0)}
$('lift').onclick=()=>{
 if(e.lift===1||e.pulling)return
 e.pulling=true;draw()
}
function advance(dt){
 // The float seats when both columns meet. The check valves hold a full prime.
 if(w.feed){
  const dose=Math.min(w.tank,dt/5)
  w.tank-=dose
  if(!w.gate)w.fill=Math.min(1,w.fill+dose*1.000001)
  if(w.tank<1e-6||w.fill>=1)w.feed=false
 }else w.tank=Math.min(1,w.tank+dt/6)
 w.flow=w.fill===1&&w.gate
 if(w.gate&&!w.flow){
  if(w.feed||w.fill>0)w.tail=.55
  w.fill=Math.max(0,w.fill-dt*.55)
 }else w.tail=0
 w.tail=Math.max(0,w.tail-dt)
 // Isolating the rack allows the short channel to bleed through the twigs.
 e.pressure=toward(e.pressure,e.gate&&e.lift<1?1:0,dt*(e.gate?1.3:.52))
 if(e.pulling){
  if(e.pressure>.01){e.jam=.85;e.pulling=false}
  else e.lift=toward(e.lift,1,dt/.98)
  if(e.lift===1)e.pulling=false
 }
 e.jam=Math.max(0,e.jam-dt)
 const out=e.gate&&e.lift===1?Math.min(.094*dt,e.well):0
 const incoming=w.flow?0:.13*dt*clamp((1-e.well)/.12)
 e.well=clamp(e.well+incoming-out)
 e.passing=e.gate&&e.lift===1&&e.well>0
 e.front=toward(e.front,e.passing?1:0,dt*1.25)
}
const tube=$('tube'),len=tube.getTotalLength()
let summit=0,limit=0
for(let d=0;d<len;d+=.25){
 const p=tube.getPointAtLength(d)
 if(p.x<475)summit=d
 if(p.x<826)limit=d
}
for(const id of ['wet','drift','returnWater'])att(id,'d',tube.getAttribute('d'))
function west(){
 const y=11-61*w.tank
 att('tank','y',y);att('tank','height',11-y);move('line',y)
 visible('seep',!w.feed&&w.tank<1);visible('feed',w.feed)
 visible('trial',w.tail>0);visible('out',w.flow);visible('drift',w.flow)
 move('valve',w.gate?-45:0)
 att('tap','transform',w.feed?'rotate(90 140 36)':'')
 const a=65+(summit-65)*w.fill,b=limit-(limit-summit)*w.fill
 att('wet','stroke-dasharray',(w.flow?len:a)+' '+(len+1))
 att('returnWater','stroke-dasharray','0 '+b+' '+(limit-b)+' '+len)
 for(const [id,d] of [['bubbles',a],['other',b]]){
  const p=tube.getPointAtLength(d)
  att(id,'transform','translate('+p.x+' '+p.y+')')
  visible(id,w.fill>0&&w.fill<1)
 }
 visible('air',w.feed&&!w.gate)
 move('float',-33*clamp((w.fill-.8)*5))
 text('bubbleLabel',w.fill===1?'浮球封住气口':w.feed&&!w.gate?'空气正在排出':'管顶有空气')
 text('capacity',w.feed?'正在放水':w.tank<.999?'岩缝正在补水':'水箱已满')
 text('pump',w.feed?'①　正在放水':w.fill===1?'①　管道已满':w.tank<.999?'①　补水中 '+Math.floor(w.tank*100)+'%':'①　放一箱水')
 $('pump').disabled=w.feed||w.tank<.999||w.fill===1
 text('gate',w.gate?'②　关上出口闸':'②　打开出口闸')
 text('basinState',w.flow?'主河改道 → 旧河床':'主河 → 总井')
 let cue=w.flow?['水箱停了，粗管还在走水','出口低于主河。下落的水牵着整管水越过堰顶，主河不再流进总井。']
 :w.fill===1?['浮球封住了最后一个气孔','两边的水已经连在一起。水箱停了，右端的水被闸板挡着。']
 :w.tail>0?['只有细管在出水','出口敞着，试水直接从低处流走了。粗管顶部仍隔着空气。']
 :w.feed?['两股水正在靠近','水被出口闸拦住，越积越高，管顶的气泡正从小孔排出。']
 :w.gate&&w.tried?['水箱的水流完了','出口的细流也停了。主河还在进入总井。']
 :w.gate?['出口敞开，粗管是空的','水箱接着两根细管。留意放水后，粗管的哪一段还留着空气。']
 :['出口已经关上','右边的水有地方积起来了。']
 if(w.flow)cue[1]=e.well<.055?'主河已改道，东岸也已排空总井，旧梯脚露出来了。':e.passing?'主河已改道，东岸正把井里的存水排走。':'下落的水牵着主河越过堰顶。总井不再进水，存水还得从东岸排走。'
 text('status',cue[0]);text('report',cue[1])
}
function east(){
 const y=306-e.well*180,up=e.lift===1
 att('well','y',y);move('lineE',y)
 att('incoming','d','M35 86Q71 115 71 '+(y+2))
 visible('incoming',!w.flow);text('source',w.flow?'西岸已截流':'西岸来水')
 const jam=Math.sin(e.jam/.85*Math.PI),rise=e.lift*113+jam*8
 move('rack',197-rise)
 att('chain','d','M567 76Q'+(e.pulling||e.jam||up?567:579)+' '+(125-rise*.45)+' 567 '+(197-rise))
 att('debris','transform','translate('+(-12*(1-e.pressure)*(1-e.lift))+' 0)')
 move('board',e.gate?-98:0)
 const h=306-80*e.pressure
 att('before','d','M278 '+(e.gate?h:226)+'H350V'+h+'H548V306H278Z')
 visible('bleed',!up&&!e.gate&&e.pressure>0)
 if(up)att('before','d',e.gate?'':'M278 '+Math.max(y,226)+'H350V306H278Z')
 else if(!e.gate)att('before','d','M278 226H350V306H278Z M350 '+h+'H548V306H350Z')
 visible('pressure',e.gate&&!up&&e.pressure>.55)
 visible('stream',e.front>0);visible('current',e.front===1)
 att('stream','stroke-dasharray',e.front+' 2')
 text('force',up?'枯枝已离开水道':e.jam?'链条绷紧，栅框卡住':e.pressure>.01?(e.gate?'水把枯枝压在栅上':'积水正从栅缝漏走'):'枯枝松开了')
 text('rung',e.well<.055?'露出水面':'仍在水下')
 text('feedGate',e.gate?'①　关上进水闸':'①　打开进水闸')
 text('lift',up?'②　栅框已吊起':e.pulling?'②　正在提栅':'②　拉动吊链')
 $('lift').disabled=up||e.pulling||e.jam>0
 $('feedGate').disabled=e.pulling
 text('eastIntro',up?'栅框已经吊起。对照西岸来水和右侧河滩，观察井里的水位。':'旧梯还在水下。看看水从哪里压过来，试试吊链能不能带动栅框。')
 const cue=up?(!e.gate?['枯枝已经被吊离水面','水道空出来了，进水闸还挡着总井里的水。']
 :!w.flow?['河滩出水了，旧梯还淹着','西岸一直在往井里灌水。对照上方水位，看看能否让主河改道。']
 :e.well<.055?['旧梯脚露出水面','西岸截住来水，东岸排掉存水。现在可以沿总井旧梯下行。']
 :['总井在退水','西岸来水已经停止。沿着旧梯往下看，水面正在接近最后一根横档。'])
 :e.jam?['吊链拉紧，栅框又落了回去','枯枝和栅框一起被水压在导轨上。']
 :e.gate?['水流堵在枯枝前','左边水位很高，栅框右边却是干的。']
 :e.pressure>.01?['进水停了，栅前的水还没漏完','栅框承受的压力在减小。']
 :['枯枝离开了栅面','只有栅前的小段水退了，井里的水还在。']
 text('eastTitle',cue[0]);text('notice',cue[1])
}
function draw(){
 west();east()
 text('westState',w.flow?'已改道':'仍在进水 →')
 text('eastState',e.lift<1?'枯枝堵塞':!e.gate?'闸门关闭':e.passing?'→ 正在排水':'水道已通')
 $('gauge').value=e.well
 text('surface',e.well<.055?'旧梯脚露出':e.passing&&w.flow?'水位下降中':!w.flow&&e.well<.9?'水位回升中':'旧梯脚淹没')
}
function tick(dt){
 do{advance(Math.min(dt,.05));dt-=.05}while(dt>1e-8)
 draw()
}
reset();setInterval(()=>tick(.05),50)
