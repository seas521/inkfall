// Section drawings for the design review only. Time is compressed.
function section(svg, instrument, meter){
  const white='#edeff1', grey='#797e82', amber='#ebba8b'
  const line=(d,c=grey,w=1.5,extra='')=>'<path d="'+d+'" fill="none" stroke="'+c+'" stroke-width="'+w+'" '+extra+'/>'
  const dot=(x,y,r,c=white)=>'<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+c+'"/>'
  const label=(x,y,s,c='#c4c7c9')=>'<text x="'+x+'" y="'+y+'" fill="'+c+'" text-anchor="middle">'+s+'</text>'
  const group=(x,y,body,a=0)=>'<g transform="translate('+x+' '+y+') rotate('+a+')">'+body+'</g>'
  const stream=d=>line(d,'#999',1)+'<path class="flow" d="'+d+'" stroke-width="2" stroke-dasharray="6 11"><animate attributeName="stroke-dashoffset" from="17" to="0" dur=".5s" repeatCount="indefinite"/></path>'
  const clamp=v=>Math.min(1,Math.max(0,v))
  const ease=x=>x*x*(3-2*x)
  let task=0
  function paint(s,before,failed,preview){
    cancelAnimationFrame(task)
    const t0=performance.now(),p=before||s
    function tick(now){
      const t=(now-t0)/1000, f=ease(clamp(t/.5)), water=ease(clamp((t-.3)/1.3))
      const mix=(from,to,q=f)=>from+(to-from)*q
      const waterY=mix(p.water,s.water,water)
      const ball=a=>[0,-1,1][a.nut]
      const fill=(a,dir)=>a.feed&&a.nut===dir?(dir===1&&!a.patch ? .06:1):0
      const level=dir=>mix(fill(p,dir),fill(s,dir),water)
      let art='',heading='',info=''
      const panel=s.at
      if([9,10].includes(panel)){
        heading='浮力剖面　/　叶舟滩'
        const stuck=s.shell===2, dropped=failed&&s.shell===1
        info=stuck?'漏口封住':s.shell===1?'壳口朝上':'空壳还在岸上'
        const travel=stuck?mix(p.shell===2?1:0,1,water):dropped?Math.sin(Math.PI*clamp(t/2)) :0
        const x=205+travel*310,spin=stuck?mix(p.shell===2?180:0,180):0
        const sink=dropped?ease(clamp((t-.55)/.45))*ease(clamp((2-t)/.65)):0
        const y=113+42*sink-(stuck?travel*7:0)
        art=line('M20 43 Q90 42 126 101 T270 184 H780 M365 41Q468 51 756 36 M365 41Q399 75 506 80 M524 80Q672 84 756 65',grey,2)
        art+=line('M146 119 Q220 117 310 119 T520 119 T772 119','#888d91')+label(636,29,'西根横槽')+label(83,34,'石窝')
        if(!stuck||travel<.98)art+=stream('M515 78V118')
        if(s.water&&stuck)art+=stream('M375 44 Q465 60 742 52')
        art+=group(!s.shell?78:x,!s.shell?28:y,
          '<path d="M-58 -9 Q-22 7 53 -9 Q15 57 -58 -9Z" fill="#08090b" stroke="#dadada" stroke-width="2"/>'+line('M52 -9 Q69 -22 65 -10 Q62 -7 61 -10',white,2),spin)
        if(stuck)art+=dot(x,y-12,4)+dot(x+13,y-8,2)
        art+=label(353,175,dropped&&t<1.8?'灌水 · 下沉 · 回流':stuck?'空气托着壳顶':'浅潭',white)
      }else if(panel>=33){
        heading='受力剖面　/　承露叶与双瓢'
        const shift=preview??mix(ball(p),ball(s))
        const x=400+shift*181, L=level(1),R=level(2)
        const dl=(L-R)*26, y1=129+dl,y2=129-dl
        const leak=s.feed&&s.nut===1&&!s.patch
        info=s.water?'湖水已退':!s.feed?'上游未接水':!s.nut?'中缝泄水':leak?'左瓢漏水':s.nut===2?'右沉 · 左升':'左沉 · 提根'
        const curve=v=>42+v*shift*14-14*v*v
        const lx=curve(-1),rx=curve(1)
        art+=line('M390 201Q392 143 400 80L400 42','#66696a',5)
        art+=line('M400 93Q315 44 207 '+(y1-34)+' M400 93Q495 44 593 '+(y2-34),'#929292',4)
        art+=line('M207 '+(y1-34)+' l-45 34m45 -34l45 34 M593 '+(y2-34)+' l-45 34m45 -34l45 34')
        art+=line('M166 '+lx+' Q400 56 634 '+rx,white,2)
        art+=dot(x,curve(shift*181/234)-12,12,amber)+dot(x,curve(shift*181/234)-12,10,'#030405')
        art+=label(79,35,'石果')+line('M113 28 L'+(x-17)+' '+(curve(shift*181/234)-12),grey,1,'stroke-dasharray="2 6"')
        if(s.feed){
          const entry=curve(66/234)
          art+=stream('M466 0 V'+entry)
          const side=shift<-.45?166:shift>.45?634:400
          const target=side===166?y1+24-20*L:side===634?y2+24-20*R:188
          const v=(side-400)/234
          const c=(66/234+v)/2
          const cy=2*curve(c)-.5*(entry+curve(v))
          art+=stream('M466 '+entry+' Q'+((466+side)/2)+' '+cy+' '+side+' '+curve(v)+' Q'+side+' 77 '+(side===400?438:side===166?188:612)+' '+target)
        }
        function cup(x,y,q,crack){
          const path='M-55 -5 Q-30 52 55 -5 Q0 69 -55 -5Z'
          let body='<path d="'+path+'" fill="#83878b"/>'
          if(q>0){
            const span=8+37*Math.sqrt(q),h=24-20*q
            body+='<path d="M-'+span+' '+h+' h'+(span*2)+' Q0 '+(50-h)+' -'+span+' '+h+'" fill="#d8dce0" opacity=".65"/>'
            body+=line('M-'+span+' '+h+' h'+(span*2),white,1.8)
          }
          if(crack)body+=s.patch?line('M-23 11l18 14',amber,5):line('M-14 11l6 10 -5 6',white,2)
          return group(x,y,body)
        }
        art+=cup(207,y1,L,true)+cup(593,y2,R,false)
        if(leak)art+=stream('M196 '+(y1+24)+' V199')
        art+=line('M16 142L72 141Q118 123 144 120L138 158Q133 178 88 199',grey,2)
        art+=label(72,110,'石台')+label(718,122,'右瓢')
        
        art+=label(295,190,s.patch?'裂口已补':'左瓢有裂口')
        art+=label(683,187,dl>19?'拱下透气':'弧廊积水',dl>19?white:grey)
      }else{
        heading='水路剖面　/　湖岸与西根'
        const open=s.water&&s.shell===2
        info=open?'西根开花 · 其余两束封闭':s.water?'湖水已退 · 横槽漏水':'满湖 · 西根无水'
        const y=104+68*waterY
        art+=line('M14 77Q86 69 122 101T224 154T410 171Q488 155 560 179T780 183',grey,2)
        art+=line('M430 152Q500 53 674 77T782 68 M430 152Q482 105 639 116T782 110',grey,3)
        art+=label(485,55,'旧岸低洞')+label(78,54,'倒星湖')+label(692,45,'西根')
        art+='<path fill="#33373a" opacity=".57" d="M143 '+y+' H779V186H232Z"/>'
        art+=line('M140 '+y+' Q244 '+(y+2)+' 360 '+y+'T765 '+y,white,1)
        if(open)art+=stream('M438 142 Q535 75 710 94')
        else if(s.water)art+=stream('M495 115 V169')
        art+=label(319,134,s.water?'旧路露出':'湖面下',white)
        art+=group(710,92,open?[0,60,120,180,240,300].map(a=>group(0,0,'<path fill="white" d="M0 0Q-14 -13 0 -23Q14 -13 0 0Z"/>',a)).join(''):line('M0 19Q-22 -4 0 -19Q22 -4 0 19Z',white,1.6))
      }
      instrument.textContent=heading
      meter.textContent=info
      svg.innerHTML=art
      if(before && t<2.05)task=requestAnimationFrame(tick)
    }
    tick(before?t0:t0+2100)
  }
  return paint
}
