// One graph for the route rehearsal and the exhaustive check. No visit counters.
function lakeModel(data) {
  const rooms = data.rooms, paths = data.paths
  const adj = rooms.map(() => [])
  for (const [i, e] of paths.entries()) {
    adj[e.from].push([e.to,i])
    adj[e.to].push([e.from,i])
  }
  const initial = {at:0, shell:0, water:0, feed:0, nut:0, patch:0, draft:0, vent:0, duct:0,
    sail:0, bone:0, jet:0, rope:0, sun:0, lens:0, mirror:0, moth:0, dew:0, end:0}
  const lifted = s => s.feed && s.nut===1 && s.patch
  const wind = s => s.draft && s.vent && s.duct && s.sail
  const beam = s => s.sun && s.lens && s.mirror
  // The three roots need running sap, air through the spine, and an unobstructed shaft of light.
  const petals = s => [!!s.water && s.shell===2, !!s.bone, !!s.end]
  const open = s => petals(s).every(Boolean)
  function block(s,i,at=s.at) {
    const e=paths[i], a=e.from,b=e.to,k=a+'-'+b
    if (s.at===31) return '已出谷。'
    if (e.type==='gate' && !open(s)) return '黑根横封洞口。未展开的花萼仍缠在根上。'
    if (k==='28-2' && at===28 && !s.end) return '浓密的吊根堵住了下方。它们连着根桥的另一端。'
    if (e.type==='drop' && at===b) return '上沿内凹，无法从底部攀回。'
    if (e.type==='lift') {
      if(at===22) return '舟花浮在湖面，湖床已淹没。'
      return '花托仍在湖床。先试一试让水回来。'
    }
    if (e.phase===2 && s.water!==1) return '水下的窄缝没有空气。'
    if (e.phase===3 && s.water!==2) return '隔着湖，还没有落脚点。'
    if (!s.water && (k==='36-37'||k==='36-39')) {
      if (!s.feed) return '干瘪的卷叶垂在高处。上方有一条干水痕。'
    }
    if (k==='37-40' && !s.water && s.feed && s.nut===2 && at===40) return '右瓢下垂，滑道变成陡壁。苔井旁的卷叶已展开。'
    if (k==='47-50' && !s.bone && at===47) return '折脊高悬在头顶，能跳下来，攀不上去。'
    if (k==='40-41' && !s.water) return '根闸上方的断槽够不着。下方有一条被水拍打的弧廊。'
    if (k==='43-41' && !s.water && !lifted(s)) return '拱顶泡在水里。左瓢连着上方的提根。'
    if (k==='41-6' && !s.water && !lifted(s)) return '闸根压着泄水道。'
    if (k==='14-15' && s.rope===0) return '绷紧的花根把两块岩板压合。'
    if (k==='50-49' && !s.bone) return '肋骨堵着井口，翅果从缝里钻出来。'
    if (k==='52-19' && !s.bone) return '沉井的骨梯悬在半空，另一端伸向折脊。'
    if ((k==='60-61'||k==='60-64') && !s.sun) return '湿帘贴在石壁上。水来自上面的蛾窗。'
    if ((k==='65-66'||k==='65-68') && !s.moth) return '巨大的蛾翅垂到地面，挡住蛾庭下口。'
    if (k==='27-28' && s.moth!==3 && s.moth!==7) return '对岸的花枝翘得太高。它的下方有细小的爪痕。'
    return ''
  }
  function walk(s,i) {
    let e=paths[i]
    if(!e || (e.from!==s.at && e.to!==s.at) || block(s,i)) return null
    let n={...s,at:e.from===s.at?e.to:e.from}
    if(s.at===41 && n.at===6 && !s.water) {
      n.water=1
      n.feed=n.nut=n.patch=0
    }
    if(n.at===28 && s.moth===3)n.moth=7
    if(n.at===31 && !open(s)) throw Error('exit bypass')
    return n
  }
  function actions(s) {
    const out=[]
    function act(label,change,effect,edge=-1){
      out.push({label,state:{...s,...change},effect,edge})
    }
    switch(s.at) {
    case 2:
      if(!open(s))act('贴近根缝，听另一侧的声音',{},[
        !petals(s)[0] && (s.water?'西根在滴水，水声断在一处空槽。':'左边的根又干又脆，根须伸向西岸。'),
        !s.bone && '脚下的空根里，传来断断续续的低鸣。',
        !s.end && '头顶吊根挡住了花蕊，缝里散落着蛾粉。'
      ].filter(Boolean).join(''))
      break
    case 10:
      if(!s.shell)act('把中空的蜕壳松下石台',{shell:1},'蜕壳顺坡滑到叶舟滩，停在破槽下面的回水潭。')
      break
    case 9:
      if(s.shell===1) {
        act('壳口朝上，放进水沟',{},'水一灌满，壳就沉到底。岸边的回流把它送了回来。')
        act('把空壳倒扣在水面上',{shell:2},'一团空气托住空壳。它浮到槽底，堵住漏口。' + (s.water?'水沿横槽淌进门根。':'横槽还干着，远处只有泄水喉在响。'))
      }
      break
    case 36:
      if(!s.feed&&!s.water) act('翻下干枯的伞叶',{feed:1},'泉水顺叶脉改道。下方两片卷叶吸水舒展，露出落点。')
      break
    case 37:
      if(s.water) break
      for(const [nut,label] of [[1,'把石果滚到左叶缘'],[0,'把石果退回叶心'],[2,'把石果滚到右叶缘']]) {
        if(nut===s.nut || (nut && s.nut))continue
        act(label,{nut},!s.feed?'叶盘压弯了，水却没有来。':!nut?'水顺中缝流走，两瓢回平。':nut===2?
          '右瓢积水下坠，左瓢的裂口被抬到石台旁。':s.patch?'树皮被水压紧。左瓢下沉，水声从弧廊退去。':'水从左瓢底部漏光，白沫沿着拱顶流走。')
      }
      break
    case 40:
      if(!s.water && !s.patch) {
        if(s.feed&&s.nut===2) act('将弧形树皮塞入裂口',{patch:1},'树皮嵌进高处的缺口，左瓢仍然空着。')
        else act('把弧形树皮伸向左瓢',{},'石台太高。裂口在台沿下方，手还差半臂。')
      }
      break
    case 18:
      if(!s.draft)act('掀开压住进风口的薄骨片',{draft:1},'一股风钻入脊腔，翅果沿着骨缝飞走。')
      break
    case 49:
      if(!s.bone)act(s.duct?'让风吹回鲸口':'转动中空的关节，让风过鳍帆',{duct:1-s.duct},s.duct?'风从低处吹回去。':!s.draft||!s.vent?'管道里没有足够的风，翅果还在往下掉。':'白色翅果从东侧的孔洞飞了出去。')
      break
    case 47:
      if(!s.bone)act(s.vent?'松开肋间的皮膜':'把皮膜绷在漏风的肋间',{vent:1-s.vent},
        !s.draft?'皮膜没有鼓起。下方的风声被什么闷住了。':s.vent?'翅果又从近处漏出。':'近处的翅果消失，远端的空骨开始发声。')
      break
    case 51:
      if(!s.bone)act(s.sail?'让鳍帆顺风':'将鳍帆横转迎风',{sail:1-s.sail},
        !s.draft||!s.vent||!s.duct?'帆只颤了一下。风在到达这里之前就散尽了。':s.sail?'骨架落回槽里。':'帆鼓起，拉动折脊。骨节底下出现了一道亮缝。')
      break
    case 50:
      if(!s.bone)act('推入脱落的椎骨',wind(s)?{bone:1}:{},wind(s)?
        '椎骨卡进承重凹槽，骨梁卸载，沉井骨梯落下。':'两块骨面咬得太紧。槽底压着连向鳍帆的长筋。')
      break
    case 21:
      if(!s.rope)act(s.jet?'把剖开的竹节转回外瀑':'把竹节搭进内侧的沟',{jet:1-s.jet},s.jet?'水又落向深井，绳根失去了托力。':'水沿沟泻入石鞍下的瘪囊，鼓起的囊把贴地的长根托高。')
      break
    case 15:
      if(!s.rope)act('将短根从石缝抽出来',s.bone&&s.jet?{rope:1}:{},s.bone&&!s.jet?'骨梁已撑开，根却还贴着地。根底的水囊空了，沟里有瀑布的回声。':s.bone?
        '花根松了。旁边偏东的石鞍上留着一道弧形磨痕。':'短根被一整条脊骨压着。往下看，翅果卡在骨缝里。')
      else act(s.rope===1?'绕过东侧石鞍':'从石鞍松开长根',{rope:3-s.rope},
        s.rope===1?'花托轻轻转向东岸，长根还有一段余量。':'水流把松开的花瓣推向西岸。')
      break
    case 12:
      if(s.water!==1)break
      if(s.rope===2)act('登上花托，拔开空心根的气塞',{at:22,water:2},'空气进入虹吸管，水重新蓄起。根在石鞍上绷紧，花托沿弧线靠向东岸。',paths.findIndex(e=>e.type==='lift'))
      else act('登上花托，试拔气塞',{},s.rope?
        '水才回升半尺，花就往西漂。空心根被拉脱，气塞回落，水又排走。':'花托刚抬头就被拽住。气塞回落，露出压在花底的根须。')
      break
    case 59:
      if(!s.sun)act('折转上游的接水叶',{sun:1},'水帘退到一侧。天光透过空茧，照到了灯蕊。')
      break
    case 60:
      if(s.sun && !s.lens)act('把流下的水接入空茧',{lens:1},'水撑起透明茧膜，一点散光聚成了灯蕊上的光斑。')
      break
    case 61:
      if(s.moth===0)act(s.mirror?'将贝壳翻扣':'把贝壳的亮面朝向蚀月',{mirror:1-s.mirror},
        !s.lens?'贝壳上散着一层淡光，照不到蛾庭。':s.mirror?'蚀月的亮斑消失了。':'一道反光从高处打进蛾庭，照亮了蛾翅上的绒毛。')
      break
    case 65:
      if(!s.moth)act('拉下遮住近花的黑纱',beam(s)?{moth:1}:{},beam(s)?
        '白蛾离开暗花，追着反光穿过蚀月。鳞池的倒影截住了它。':'白蛾抖了一下，又停回原处。远处的花没有光。')
      break
    case 68:
      if(s.moth===1)act('移开压住回风孔的空翅',{moth:6},'风沿绒井向上吹。叠翅上的鳞粉飘向鳞池。')
      break
    case 63:
      if(s.moth===6)act('把迎风的翅尖压向水面',{moth:2},'翅尖把风导向水面，细浪揉碎花影。白蛾追着唯一清晰的亮花飞回蛾巢。')
      break
    case 66:
      if(s.moth===1||s.moth===6)act('拉松黑色的蜕壳',{moth:4},'干壳顺着坡道滑到蜕道口。下面有一池平静的水。')
      break
    case 67:
      if(s.moth===4)act('把蜕壳翻到光滑的一面',{moth:5},'壳顺斜槽滑到鳞池边，轻得能浮在水上。')
      break
    case 62:
      if(s.moth===5)act('推蜕壳离岸',{moth:2},'黑壳盖住了假花倒影。白蛾沿纱廊飞进蛾巢。')
      break
    case 26:
      if(s.moth===2)act('压低巢边的遮光叶',{moth:3},'巢里暗下来，白蛾转向垂铃。它一落下，远端的花枝就弯到了脚边。')
      break
    case 29:
      if(!s.end)act(s.dew?'把叶槽转向桥面':'把叶槽转向桥尾',{dew:1-s.dew},s.dew?
        '水滴落回桥面，尾叶慢慢翘起。':'水积在桥尾。桥面抬起，桥下亮花映出直立的人影。')
      break
    case 30:
      if(!s.end) {
        act('直起身试走',{},s.dew?'影子遮住桥下的花，白蛾飞起。桥身失衡，你退回岸边，白蛾重新落下。':'一踩就沉，桥尾的空叶盘向上翘起。')
        act('压低身体穿过花光',s.dew?{end:1}:{},s.dew?
          '影子从花光下掠过。白蛾仍在桥尾，根尖落入石槽，吊根升起，天光落入三萼门。':'白蛾没有飞走，桥尾还是太轻。')
      }
    }
    return out
  }
  return {rooms,paths,adj,initial,petals,open,block,walk,actions,lifted,wind,beam}
}
if(typeof module!=='undefined')module.exports=lakeModel
