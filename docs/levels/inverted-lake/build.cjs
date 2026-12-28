// Regenerate both offline views after edits: node build.cjs
const fs = require('node:fs')
const data = require('./routes.json')
const {rooms,paths} = data
const puzzles = new Set([2,9,10,12,15,18,21,26,29,30,36,37,40,47,49,50,51,59,60,61,62,63,65,66,67,68])
function strand(e,i) {
  const a=rooms[e.from], b=rooms[e.to], [u,v,w,h]=e.controls
  const x=(a.x+3*u+3*w+b.x)/8, y=(a.y+3*v+3*h+b.y)/8
  const angle=Math.atan2(h+b.y-a.y-v,w+b.x-a.x-u)*180/Math.PI
  let arrow=''
  if(e.type==='drop'||e.type==='lift')arrow=`<path d="M-6 -5L6 0L-6 5Z" transform="translate(${x} ${y}) rotate(${angle})" fill="currentColor" stroke="none"/>`
  if(e.type==='gate')arrow=`<path d="M-4 -7V7M0 -7V7M4 -7V7" transform="translate(${x} ${y}) rotate(${angle})" stroke="currentColor"/>`
  return `<g id="p${i}" class="path ${e.type}" fill="none" stroke-width="1.9"><path d="M${a.x} ${a.y}C${e.controls.join(' ')} ${b.x} ${b.y}" stroke="currentColor"/>${arrow}</g>`
}
function node(r) {
  let x=0,y=27
  if([0,2,3,5,7,8,9,16,20,25,26,27,29,30,32,34,35,41,46,50,52,54,58,59,60,64].includes(r.id))y=-15
  if([1,22,39,48,55,56,49,53].includes(r.id))y=25
  if(r.id===2){x=-46;y=3}
  if(r.id===39){x=-4;y=23}
  if(r.id===1){x=46;y=4}
  if(r.id===41){x=33;y=0}
  if(r.id===36){x=36;y=4}
  if(r.id===0){x=35;y=5}
  if(r.id===31){x=26;y=6}
  const mark=puzzles.has(r.id)?'<path d="M0 -7L7 0L0 7L-7 0Z"/>':'<circle r="5"/>'
  return `<g class="node" id="n${r.id}" transform="translate(${r.x} ${r.y})"><circle class="ring" r="12" fill="none"/>${mark}<text y="${y}" x="${x}">${r.name}</text></g>`
}
const svg=`<svg id="map" xmlns="http://www.w3.org/2000/svg" viewBox="-10 -15 1380 765" role="img" aria-label="倒星湖连续剖面路线">
<style>
#map{background:#111214;font-family:PingFang SC,Microsoft YaHei,sans-serif}
#map .path{color:#73767a}
#map .crouch path{stroke-dasharray:5 5}
#map .lift{color:#f5f5f5;stroke-width:4}
#map .gate{color:#ffa95f}
#map .gate.open{color:#fff}
#map .gate.open path+path{display:none}
#map .node{fill:#d2d3d4}
#map .node text{font-size:16px;paint-order:stroke;stroke:#111214;stroke-width:5px;text-anchor:middle}
#map .ring{display:none}
#map #n2,#map #n31{fill:#ffb87e}
#map .node.seen{fill:white}
#map .path.seen{color:#eeefef;stroke-width:2.5}
#map .path.shut{color:#383a3e}
#map .node.next{cursor:pointer;fill:white}
#map .node.next .ring{display:block;stroke:#ccc;stroke-width:1}
#map .node.next:hover,#map .node.now{fill:#ffb16a}
#map .node.now .ring{display:block;stroke:#ffab61;stroke-width:3}
#map .node.now text{font-weight:bold}
</style>
${paths.map(strand).join('\n')}
${rooms.map(node).join('\n')}
<g font-size="15" fill="#bbb" transform="translate(24 608)">
<text>◇　可改变环境的位置</text>
<text y="28">┄　低姿穿行　　▸　单向</text>
<text y="56">━　舟花上浮　　Ⅲ　根门</text>
</g></svg>`
fs.writeFileSync(__dirname+'/routes.svg',svg+'\n')
const read=f=>fs.readFileSync(__dirname+'/'+f,'utf8')
fs.writeFileSync(__dirname+'/review.html',read('layout.html.in')
  .replace('<!--map-->',()=>svg)
  .replace('<!--code-->',()=>'<script>\n'+read('logic.js')+'\nconst data='+JSON.stringify(data)+'\n'+read('review.js')+'\n</script>'))
