// Walk only edges from the approved lake model. A long choice groups uneventful steps.
function west(m) {
  const rooms={
    2:['三萼门','门外的草一直在倒向远方。身体挤不过交错的根，脚下却有一道透着水光的窄缝。','gate','走到根前停下，回身下坡。按住 S 穿过根下的低洞。'],
    3:['倒星湖','一直走到岸尖。对岸根下的豁口泡在水里。脚边一朵落花逆着瀑布的方向往左漂。','lake','试探浅水，再往左跟着落花走。'],
    5:['沉叶','落花被吸进黑洞，水很快又把它吐出来。上方有一道横穿浅潭的树根。','lake','可先看泄水喉的另一头，记住石壁上的水线。'],
    6:['泄水喉','脚下的水声一阵一阵。向上是湿滑的倒坡，前面没有空气。','lake','退回沉叶，沿树根上行。'],
    9:['叶舟滩','树根下面漏着一线水。潭边的枯叶一片沉、一片浮。左上的石窝里卡着一只空壳。','shell','从旁边斜坡上石窝。壳放下来后，用 F 撑住卷边，向前送或后退翻面。'],
    10:['蜕壳','壳里有几滴积水。朝外的一头搭在石边，近端被细根勾住。','shell','按住 F 后退，把卷尖拉出根缝。放手让它顺湿坡滑下。'],
    33:['芦管','上面有落水声。狭窄的蕨丛后有一条更短的路，能先看见水该去的地方。','leaf','爬上伞冠找水，或蹲行穿齿蕨先看下层。'],
    36:['漏斗','泉水敲在枯伞叶背面，沿岩壁流走。下方的卷叶缩成了拳头。','leaf','站到卷边内侧，抓住垂下的叶柄，向后拉过分叉。'],
    37:['承露叶','上层大叶有三个凹口。你踩上去时水会跟脚走，人离开又流回中间。下层两颗透明露珠也在滚。','leaf','拖动剖面里的黑石果，或按住 F 配合 A / D。离开叶面以后，观察下面两瓢的高差。'],
    40:['双瓢','左瓢侧边的裂口连着一条旧水痕。一块蜷曲的树皮夹在脚边的石缝里。','leak','在岸沿用 F 把树皮送进裂口。够不着时先看看两边的高度。'],
    43:['弧廊','水顶到石拱上沿。盲鱼身上的亮线在窄口内拐弯，转去了右边。','leak','观察拱顶下有没有能换气的空隙。'],
    41:['根闸','左瓢已经把闸根提起。沿根向下看，能看见沉叶旁吐出落花的洞。','cups','踏上空根，顺坡滑过弯管。经过弯顶时，重量会把管口压入水中。']
  }
  // Destination, actual intervening nodes and direction. Kept separate from action text.
  const links={
    2:[[3,'蹲入根下窄缝']],
    3:[[5,'跟着落花往西',4],[2,'回到根门']],
    5:[[6,'探一探水声'],[9,'攀上浅潭'],[3,'回湖边',4]],
    6:[[5,'退回沉叶']],
    9:[[10,'上石窝'],[33,'穿过芦管'],[2,'沿滴露滑回门前',8,1],[5,'下到沉叶'],[3,'蹲穿滴露下的缝',8,4]],
    10:[[9,'下到潭边']],
    33:[[36,'沿高处追水声',34,35],[37,'从倒雨滑下去',34],[37,'蹲穿齿蕨',38],[9,'退到叶舟滩']],
    36:[[37,'踩卷叶下去'],[40,'沿苔井下到双瓢',39],[33,'沿伞冠退回',35,34]],
    37:[[40,'沿叶脉下到双瓢'],[36,'从卷叶上行'],[33,'钻出齿蕨',38]],
    40:[[37,'原路爬回叶面'],[36,'绕苔井回上层',39],[43,'跟着盲鱼走',42],[43,'从旧渡蹲行绕入',42,44]],
    43:[[41,'穿过石拱'],[40,'回双瓢',42]],
    41:[[6,'踩下闸根滑入水喉'],[43,'回到弧廊']]
  }
  const start=m.walk(m.walk(m.initial,0),1)
  const won=s=>s.at===2 && m.petals(s)[0]
  function options(s){
    let paths=links[s.at]
    if(s.water && s.at===6)paths=[[3,'沿干廊回到原岸',7,4],[5,'爬回沉叶']]
    if(s.water && s.at===40)paths=[...paths,[41,'跨过干槽']]
    if(s.water && s.at===41)paths=[[6,'滑回泄水喉'],[40,'沿干槽回双瓢'],[43,'回弧廊']]
    const out=m.actions(s).map((v,i)=>({...v,id:'a'+i,action:true}))
    for(const [i,[to,label,...via]] of paths.entries()){
      let state=s,reason=''
      const route=[...via,to]
      for(const dest of route){
        const e=m.adj[state.at].find(a=>a[0]===dest)[1]
        reason=m.block(state,e)
        if(reason)break
        state=m.walk(state,e)
      }
      out.push({id:'r'+i,state:reason?null:state,label,route,reason})
    }
    return out
  }
  function hint(s){
    if(won(s))return
    const queue=[{s}],visited=new Set([JSON.stringify(s)])
    for(const p of queue)for(const a of options(p.s)){
      if(!a.state)continue
      const key=JSON.stringify(a.state)
      if(visited.has(key))continue
      if(won(a.state))return p.first||a
      visited.add(key)
      queue.push({s:a.state,first:p.first||a})
    }
    throw Error('Missing route from '+JSON.stringify(s))
  }
  return {start,won,rooms,options,hint}
}
if(typeof module!=='undefined')module.exports=west
