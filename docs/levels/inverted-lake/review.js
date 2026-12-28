const m=lakeModel(data), $=id=>document.getElementById(id)
const stack=[{state:m.initial,edge:-1,label:'蛛洞',effect:'落根坡下传来空洞的回声。先沿树根走，看看声音来自哪里。'}]
const current=()=>stack.at(-1).state
const modes={passage:'',lift:'上浮',drop:'滑下',crouch:'蹲行',gate:'穿过'}
function choices(s) {
  const out=m.actions(s)
  for(const [b,i] of m.adj[s.at]){
    const state=m.walk(s,i)
    if(state)out.push({state,edge:i,label:m.rooms[b].name})
  }
  return out
}
// Find the shortest remaining demonstration from the visitor's actual state.
function solution(s){
  const q=[{state:s}], known=new Set([JSON.stringify(s)])
  for(const item of q){
    if(item.state.at===31){
      const result=[]
      for(let p=item;p.prev;p=p.prev)result.push(p)
      return result.reverse()
    }
    for(const next of choices(item.state)){
      const key=JSON.stringify(next.state)
      if(known.has(key))continue
      known.add(key)
      q.push({...next,prev:item})
    }
  }
  throw Error('No solution from '+JSON.stringify(s))
}
const descriptions={
  1:'黑根从地底绕上来，前方露出了洞口。',
  3:'隔湖能看见白花。西岸的水却在往岩石深处流。',
  8:'一条干瘪的叶脉从门边沿着坡面垂下，末端通向叶舟滩。',
  9:'横槽底下有个漏口。水潭里的空叶翻过来能浮很久。',
  10:'一只干燥的蜕壳，边缘恰好压着一圈旧水痕。',
  12:'浮花的长根缠在石鞍下面。对岸只有一处高台可以落脚。',
  18:'翅果在鲸骨缝里忽明忽暗。谷底一直传来低鸣。',
  26:'花梗上压着翅爪的痕迹。白绒一路散向东边。',
  30:'根桥下有一朵亮花。站直时，影子恰好落在花心。',
  31:'你回到了最早看见的洞口。三束黑根已经退开，身后的湖面映着三朵白花。',
  32:'隔着岩缝，能看到脚下的门根和故去的蛾翅。',
  37:'一颗石果陷在叶心里。叶缘两侧各有一道深槽。',
  40:'两只瓢挂在同一根弯枝上，左瓢底部破了个口。',
  41:'根闸刚露出一线空隙。滑过泄水喉时，脚下的根会被带下去。',
  50:'断开的骨节夹着一束根。旁边的椎骨比缝隙宽了一指。',
  56:'耳骨里有三股回声。漏气的地方，翅果会先飞出去。',
  62:'鳞池照出了第二朵花。水上的花和天上的花一样亮。',
  65:'白蛾栖在最近的亮花上。远处有一朵相同的花。'
}
function scene(s,prev){
  if(s.at===2){
    if(m.open(s))return '三朵花全开了。最后一束根松开，洞口显露。'
    const closed=['西边的干根','地底的空根','头顶的吊根'].filter((_,i)=>!m.petals(s)[i])
    return closed.length===3?'这是出口。黑根交错着封住洞口，根上三朵花各连向不同方向。':closed.join('和')+'还拦在门前。开花的根已经退开。'
  }
  if(prev && !prev.water && s.water)return '脚下的闸根被带下，水淹过弯管，虹吸开始。湖水退去，旧岸露出来了。'
  if(s.at===28 && prev?.moth===3)return '弯下的花枝钩住岩角。白蛾飞向桥尾，停在上方唯一的亮花旁。'
  if(s.at===8 && m.petals(s)[0])return '饱满的西根沿水槽发出微光。沿坡滑下就能看见三萼门。'
  if(s.at===9 && s.shell===2)return '倒扣的蜕壳浮在槽底，紧紧封住了漏口。'
  if(s.at===26 && s.moth===2)return '白蛾正在巢边休息，另一朵花亮在垂铃下方。'
  if((s.at===30&&s.end)||(s.at===41&&s.water)||(s.at===10&&s.shell)||(s.at===50&&s.bone)||(s.at===65&&s.moth))return '回到'+m.rooms[s.at].name+'。原先的障碍已经解除。'
  return descriptions[s.at] || (prev?'从'+m.rooms[prev.at].name+'进入'+m.rooms[s.at].name+'。':'')
}
function flower(on){
  const blade='<path d="M0 0Q-11 -10 0 -22Q11 -10 0 0Z"/>'
  return '<svg viewBox="-26 -26 52 52" stroke="currentColor" fill="'+(on?'white':'none')+'">'+
    (on?[0,72,144,216,288].map(a=>'<g transform="rotate('+a+')">'+blade+'</g>').join(''):'<path d="M0 19Q3 7 -3 0Q-12 -9 1 -21Q14 -8 2 1M0 11Q-8 11 -14 4Q-5 3 0 11"/>')+'</svg>'
}
function render(){
  const entry=stack.at(-1),s=entry.state,prev=stack.at(-2)?.state,at=s.at
  const places=new Set(stack.map(i=>i.state.at)),edges=new Set(stack.map(i=>i.edge))
  edges.delete(-1)
  const options=choices(s),next=new Map(options.filter(o=>o.edge>=0).map(o=>[o.state.at,o]))
  $('stats').textContent='已走 '+places.size+' / 69 地点　·　'+edges.size+' / 98 通道'
  $('name').textContent=m.rooms[at].name
  $('water').textContent=['满湖','退水','回升'][s.water]
  const img=at>=33&&at<=44||[8,9,10].includes(at)?'05-leaf':at>=45&&at<=56||[17,18].includes(at)?'04-whale':at>=12&&at<=22?'02-pod':at>=23&&at!==31?'03-canopy':'01-lake'
  if($('art').getAttribute('src')!==img+'.png')$('art').src=img+'.png'
  const opened=m.petals(s)
  $('barrier').innerHTML=['西根 · 引水','下根 · 送风','上根 · 天光'].map((name,i)=>
    '<div class="flower '+(opened[i]?'on':'')+'">'+flower(opened[i])+'<div>'+name+'<div class="muted">'+(opened[i]?'花开 · 已松脱':'花闭 · 封锁中')+'</div></div></div>').join('')
  $('notice').textContent=entry.effect || scene(s,prev)
  if(prev)opened.forEach((on,i)=>{if(on&&!m.petals(prev)[i])$('notice').textContent+=[' 西根吸满水，花开了。',' 风穿过椎骨，下根的花被吹开。',' 天光落上花心，上根缓缓松开。'][i]})
  for(const [i,e] of m.paths.entries()){
    const line=$('p'+i)
    if(e.type==='gate')line.classList.toggle('open',m.open(s))
    line.classList.toggle('seen',edges.has(i))
    line.classList.toggle('shut',!edges.has(i)&&!!m.block(s,i,e.from)&&!!m.block(s,i,e.to))
  }
  for(const r of m.rooms){
    const node=$('n'+r.id),action=next.get(r.id)
    node.classList.toggle('now',at===r.id)
    node.classList.toggle('seen',places.has(r.id))
    node.classList.toggle('next',!!action)
    node.onclick=action?()=>take(action):null
  }
  const scroll=$('scroll'),r=m.rooms[at]
  scroll.scrollLeft=(r.x+10)/1380*scroll.scrollWidth-scroll.clientWidth/2
  for(const id of ['go','do','locked'])$(id).replaceChildren()
  for(const a of options){
    const button=document.createElement('button')
    button.textContent=a.label
    button.onclick=()=>take(a)
    if(a.effect){button.className='act';$('do').append(button)}
    else{
      const type=document.createElement('small')
      type.textContent=modes[m.paths[a.edge].type]||'→'
      button.append(type)
      $('go').append(button)
    }
  }
  $('ways').hidden=at===31
  if(at!==31)for(const [b,i] of m.adj[at]){
    if(next.has(b))continue
    const p=document.createElement('p')
    p.innerHTML='<b>'+m.rooms[b].name+'　</b>'+m.block(s,i)
    $('locked').append(p)
  }
  $('undo').disabled=stack.length===1
  $('step').disabled=$('demo').disabled=at===31
  $('log').textContent=stack.map(x=>x.label).join(' → ')
  $('log').scrollTop=$('log').scrollHeight
}
let timer,plan
function stop(){clearTimeout(timer);timer=null;$('demo').textContent='自动推演'}
function take(a){stop();plan=null;stack.push(a);render()}
function advance(){
  if(!plan)plan=solution(current())
  if(plan.length)stack.push(plan.shift())
  if(!plan.length)stop()
  render()
}
$('reset').onclick=()=>{stop();plan=null;stack.splice(1);render()}
$('undo').onclick=()=>{stop();plan=null;stack.pop();render()}
$('step').onclick=()=>{stop();advance()}
$('demo').onclick=()=>{
  if(timer){stop();return}
  $('demo').textContent='暂停接手'
  function replay(){
    advance()
    if(timer && plan.length){
      const a=stack.at(-1)
      timer=setTimeout(replay,a.effect||a.state.at===2?3200:800)
    }
  }
  advance()
  if(plan.length)timer=setTimeout(replay,1100)
}
$('zoom').onclick=()=>{$('zoom').textContent=$('scroll').classList.toggle('zoom')?'缩小地图':'放大地图';render()}
render()
