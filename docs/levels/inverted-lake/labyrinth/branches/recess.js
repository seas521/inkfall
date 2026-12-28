// Route-review sketches, not game textures. Only the actual opening is interactive.
const recesses=[
 [33,38,16,178,128,'秤盘下的铁网掀起，里面能蹲着穿过去。'],
 [57,62,3,242,138,'掀开帆布，身后是一条滑进旧库的斜槽。'],
 [20,21,null,85,135,'帘布后面有桌椅，窗外能看见钢索经过沉井。'],
 [48,56,null,202,126,'沿着浮尘钻过骨缝，头顶的弧梁逐渐连成整具胸腔。'],
 [28,32,null,107,88,'跟着白蛾爬进残墙，另一侧是旧巢。']
]
function recessAt(s,seen,found){
 return recesses.find(([at,to,lost])=>s.at===at&&!seen.has(to)&&!found.has(to)&&(lost===null||!yes(s,lost)))
}
function sketch(r){
 const [at,to,lost,x,y]=r
 const cloth=at===57||at===20
 let scene=''
 if(at===33){
  scene='<path d="M0 56L146 62 142 81 0 76ZM194 69L320 40V60L196 87Z"/><path fill="none" stroke="#111" stroke-width="3" d="M5 72Q132 193 287 68M12 75Q148 168 294 64"/>'
  for(let j=0;j<15;j++)scene+='<path stroke="#141414" stroke-width="2" d="M'+(j*18+22)+' '+(80+44*Math.sin(j/14*Math.PI))+'l18 13"/>'
 }else if(cloth){
  scene='<path d="M0 17H320V27H0ZM20 22H48V151H20ZM286 22H301V153H286Z"/>'
  for(const a of [x-112,x+10])scene+='<path class="veil" d="M'+a+' 22h105q-9 66 2 114l-16 -6 -4 11 -39 -6 -19 8 -35 -2Z"/>'
 }else if(at===48){
  for(let j=-1;j<6;j++)scene+='<path d="M'+(j*68)+' -7q-62 95 14 165h14q-50 -62 16 -165Z"/>'
 }else{
  scene='<path d="M0 0H191L167 28 140 38 112 66 107 90 126 126 104 156 0 178ZM142 142L235 43 242 52 165 154Z"/>'
 }
 let flecks=''
 for(let j=0;j<8;j++)flecks+='<circle class="dust" style="animation-delay:-'+j*.47+'s" cx="'+(x+Math.sin(j*7)*21)+'" cy="'+(y-4-j*3)+'" r="'+(at===28?1.7:1)+'" fill="#fff"/>'
 return '<svg viewBox="0 0 320 177" aria-label="局部剪影推演"><defs><radialGradient id="mistlight"><stop stop-color="#c5c5c5"/><stop offset="1" stop-color="#373737"/></radialGradient></defs><rect width="320" height="177" fill="url(#mistlight)"/><path fill="#242424" opacity=".5" d="M59 0H88V177H59ZM260 0H271V177H260Z"/><g fill="#090909">'+scene+'<path d="M0 142Q52 150 103 145T210 146L320 131V177H0Z"/></g><g transform="translate('+x+' '+y+')"><path fill="#111" d="M-28 15Q-20 -20 -10 -11L-1 -16Q19 -16 29 15Z"/><path fill="#999" d="M-14 5Q0 -8 11 -5L18 5Z"/></g>'+flecks+'<circle id="inspect" role="button" aria-label="查看缝隙" tabindex="0" cx="'+x+'" cy="'+y+'" r="27" fill="transparent"/></svg>'
}
