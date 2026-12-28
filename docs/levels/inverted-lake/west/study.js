const $=id=>document.getElementById(id)
const shots={
  gate:['三萼门 · 闭蕾','gate.png'],lake:['倒星湖 · 满湖','../01-lake.png'],
  shell:['叶舟滩 · 回水潭','spout.png'],leaf:['承露叶 · 引水','../05-leaf.png'],
  stone:['承露叶 · 推石果','stone.png'],leak:['双瓢 · 左瓢漏水','leak.png'],cups:['双瓢 · 右沉左升','cups.png'],
  fixed:['双瓢 · 补好后','fixed.png'],low:['倒星湖 · 退水','low.png'],bloom:['三萼门 · 西根开花','bloom.png']
}
const w=west(lake), stack=[{state:w.start,label:'蛛洞 → 落根坡 → 三萼门'}]
const get=()=>stack.at(-1).state
const paint=section($('diagram'),$('instrument'),$('meter'))
const gallery=document.querySelector('dialog'),keys=Object.keys(shots)
let index=0,active='',drag=null
function show(i){
  index=(i+keys.length)%keys.length
  const [title,path]=shots[keys[index]]
  gallery.querySelector('img').src=path
  gallery.querySelector('span').textContent=title
  if(!gallery.open)gallery.showModal()
}
for(const [k,[title,path]] of Object.entries(shots)){
  const btn=document.createElement('button')
  btn.id='thumb'+k
  btn.innerHTML='<img alt="" src="'+path+'">'+title
  btn.onclick=()=>show(keys.indexOf(k))
  $('strip').append(btn)
}
$('frame').onclick=e=>{e.preventDefault();show(keys.indexOf(active))}
$('prevshot').onclick=()=>show(index-1)
$('nextshot').onclick=()=>show(index+1)
$('close').onclick=()=>gallery.close()
const clues={
  2:'离开这里前记住最下方的花。西根要同时有水、又留得住水。',3:'朝向对岸看一眼，再沿近岸反向走。',5:'沉叶堵的是下口。到高处去，看看那条细滴的水槽。',
  9:'枯叶都很轻，怎样让空壳钻到漏口下面时还有一肚子空气？',10:'先向后拉，等卷尖离开卡住它的细根，再放手。',
  33:'走上层能找到泉头。沿斜坡滑下，能看见卷叶为什么够不到。',36:'看水打在叶背上还是叶心里。湿透的卷叶会伸开。',
  37:'人的重量一走就没了。什么能留下？看左瓢裂口与岸沿的高度差。',40:'两只瓢长在同一根弯枝上。如果想把裂口抬起来，该给哪边加水？',
  43:'树皮堵住缺口后，还要让另一边的水流走。',41:'弯管里还有空气，要让它的最高处也灌满。',6:'满湖时要从远端进入。湖退后再看原来的岸。'
}
function contextual(s){
  if(w.won(s))return ['你回到了最早的门前。最低的花亮了，水珠在下方留下一条细小的倒影。另两根仍然挡住门。','西岸分镜结束。下一段从湖面下新露出的旧岸低洞开始。']
  if(s.water && s.at===2)return ['只听见滴水。西根依然干瘪，水在抵达这里之前就漏走了。','从倒星湖回西岸，还能补上这一步。']
  if(s.water && s.at===3)return ['岸尖和头顶的花还在原地。长长的花影消失，右边根下出现了能蹲着走的低洞。','回门前检查西根。旧岸后的鲸骨谷留待下一段。']
  if(s.at===6 && s.water)return ['空根灌满了水。喉口咳出最后一串气泡，水声连续起来，沉叶下露出一条干廊。','沿干廊走回最初的岸尖。']
  if(s.at===9 && s.shell===1)return ['空壳停在回水潭。凹面里还有浅浅一层水，卷尖刚好能抓稳。','F 抓卷尖。向前推或后退翻面，观察壳口的朝向。']
  if(s.at===9 && s.shell===2)return ['壳顶贴住横槽。再也没有水从底下漏出来。',s.water?'水往门根去了。':'这里仅剩几滴残水，得去找上游。']
  if(s.at===10 && s.shell)return ['根窝空了。壳停在下面的回水潭里。','回到浅潭，试试壳能不能装下一团空气。']
  if(s.at===36 && s.feed)return ['水顺着叶脉往下流。一条卷叶搭回叶盘，另一条沿着苔井伸下去。','两片卷叶都能踩，沿不同的方向能看见同一组机关。']
  if(s.water && s.at>=33)return ['湖水退去，叶盘上的水已排尽。根闸卡在石槽里。','沿原路退回叶舟滩，或经根闸滑到泄水喉。']
  if(s.at===33 && s.feed)return ['水声现在来自伞冠下方，湿叶沿着崖壁展开。','上层可以绕行到双瓢。沿齿蕨低洞回叶盘更近。']
  if(s.at===37 && !s.feed)return ['石果和三道凹痕还在。叶面干燥，哪边都没有水流过去。','回齿蕨，沿芦管往高处找。']
  if(s.at===40 && !s.patch && s.nut===1 && s.feed)return ['漏水把石台下面冲出一道白线。手能够到瓢沿，碰不到更下面的裂口。','留意裂口下端离石台的高度。']
  if(s.at===40 && s.patch)return [lake.lifted(s)?'树皮压牢了。左瓢沉下去，贴在石拱上的水线正在下降。':'裂口堵住了，左瓢仍是空的。','观察水线，再决定沿哪条路走。']
  if(s.at===43 && lake.lifted(s))return ['弧廊的水已经退到膝盖。亮线沿水面穿过了石拱。','压低身体，沿左瓢带起的提根往上攀。']
  return w.rooms[s.at].slice(1).filter((_,i)=>i!==1)
}
function take(a){
  if(!a?.state)return
  stack.push(a)
  render(stack.at(-2).state)
}
function render(prev){
  const s=get(), [title,,image]=w.rooms[s.at], won=w.won(s),a=stack.at(-1)
  const [text,control]=contextual(s)
  const westLit=lake.petals(s)[0]
  active=s.at===2&&westLit?'bloom':image==='lake'&&s.water?'low':
    s.at>=33 && s.water?'low':s.at===37&&s.feed&&s.nut?'stone':s.at>=40?lake.lifted(s)?'fixed':s.feed&&s.nut===2?'cups':s.feed&&s.nut===1?'leak':'leaf':image
  const [caption,src]=shots[active]
  if($('key').getAttribute('src')!==src)$('key').src=src
  $('frame').href=src
  $('key').alt=caption
  $('caption').textContent=caption+(['lake','leaf'].includes(active)?'　/　已确认原稿':'　/　补充分镜') + (active==='leaf'&&!s.feed?' · 来水后参考':'')
  for(const k of keys)$('thumb'+k).setAttribute('aria-current',k===active)
  $('phase').textContent=won?'西岸完成':s.water?'返程　/　退水':s.at>=33?'承露林　/　偏载':s.at>=9?'叶舟滩　/　浮力':'入口　/　追水'
  $('state').textContent=westLit?'西根已开':s.shell===2?'漏口已封':'西根未开'
  $('room').textContent=title
  $('copy').textContent=a.effect||text
  if(s.at===9 && s.shell===1 && a.action)$('copy').textContent='水从尖端灌进去，壳一沉就脱离了漏口。回流把它送回岸边。'
  $('input').textContent=control
  $('actions').replaceChildren()
  $('paths').replaceChildren()
  $('blocked').replaceChildren()
  $('hint').textContent=''
  $('history').textContent=stack.map(x=>x.route?x.route.map(i=>lake.rooms[i].name).join(' → '):x.label).join(' → ')
  $('next').disabled=$('suggest').disabled=won
  $('back').disabled=stack.length===1
  const options=w.options(s)
  for(const o of options){
    if(o.reason){
      const p=document.createElement('p')
      p.textContent=o.label+'　·　'+o.reason
      $('blocked').append(p)
      continue
    }
    const btn=document.createElement('button')
    btn.id=o.id
    btn.textContent=o.label
    if(o.route){
      const span=document.createElement('small')
      span.textContent='→ '+lake.rooms[o.state.at].name
      btn.append(span)
      btn.title=o.route.map(i=>lake.rooms[i].name).join(' → ')
    }
    btn.onclick=()=>take(o)
    $(o.action?'actions':'paths').append(btn)
  }
  $('diagram').classList.toggle('active',s.at===37&&!s.water)
  paint(s,prev,a.action && s.at===9 && s.shell===1)
}
$('next').onclick=()=>take(w.hint(get()))
$('suggest').onclick=()=>{
  const s=get()
  $('hint').textContent=s.water?'沿原路回门。缺一处时，听听叶舟滩的漏水声。':s.patch&&s.at===37?'裂口已经堵好。往牵着提根的那边送水。':clues[s.at]
}
$('restart').onclick=()=>{stack.splice(1);render()}
$('back').onclick=()=>{if(stack.length>1)stack.pop();render()}
function moveNut(dir){
  // The centre notch stops a moving fruit. Crossing it takes a second push.
  const s=get()
  if(s.at!==37||s.water||s.nut===dir){paint(s);return}
  take(lake.actions(s).find(a=>a.state.nut===(s.nut?0:dir)))
}
const diagram=$('diagram')
function pos(e){return Math.max(-1,Math.min(1,((e.clientX-diagram.getBoundingClientRect().left)/diagram.clientWidth*800-400)/181))}
diagram.onpointerdown=e=>{
  if(get().at!==37||get().water)return
  drag=e.pointerId
  diagram.setPointerCapture(drag)
  paint(get(),null,false,pos(e))
}
diagram.onpointermove=e=>{if(drag===e.pointerId)paint(get(),null,false,pos(e))}
diagram.onpointerup=e=>{if(drag===e.pointerId){
  drag=null
  const v=pos(e)
  moveNut(v<-.45?1:v>.45?2:0)
}}
diagram.onpointercancel=()=>{drag=null;paint(get())}
const held=new Set()
window.onblur=()=>held.clear()
window.onkeyup=e=>held.delete(e.code)
window.onkeydown=e=>{
  if(gallery.open){
    if(e.key==='ArrowRight')show(index+1)
    if(e.key==='ArrowLeft')show(index-1)
    return
  }
  if(e.repeat||e.metaKey||e.ctrlKey||e.altKey)return
  held.add(e.code)
  const s=get()
  if(e.code==='KeyS' && s.at===2){take(w.options(s).find(a=>a.route));return}
  if(e.code==='KeyF' && [2,10,36,40].includes(s.at)){take(w.options(s).find(a=>a.action));return}
  if(!held.has('KeyF'))return
  const dir=held.has('KeyA')?1:held.has('KeyD')?2:0
  if(!dir)return
  if(get().at===37)moveNut(dir)
  if(get().at===9 && get().shell===1)take(lake.actions(get())[dir===1?1:0])
}
render()
