const fs=require('node:fs'), path=require('node:path')
process.chdir(__dirname)
const source=require('../routes.json')
const names=`蛛洞 落根坡 封门 悬楼 旧轨 岔道 落砂井 风廊 吊索台 断梁 鸦巢 下站 装卸坑 泥隙 根底 绞盘间 空腔 盲沟 鲸骨谷 沉井 回音壁 帘后 东栈 东岸 风隙 螺梯 蛾巢 垂铃 屋脊 星窗 根桥 山外 旧巢
过秤桥 斜巷 高炉顶 漏斗 双轨 侧洞 苔井 车场 摘钩台 灰坑 弧廊 卸料崖
鲸口 舌桥 肋庭 空肺 风囊 折脊 斜帆 盐床 尾骨 白沙 末端矿脉 听风洞
纱廊 空茧 蛾窗 光井 灯室 旧库 叠台 侧烟道 蛾庭 回风井 蜕道 远烟囱`.split(/\s+/)
if(names.length!==source.rooms.length)throw Error(names.length)
const rooms=source.rooms.map(r=>({...r,name:names[r.id]}))
const paths=source.paths.map(({phase,...p})=>p)
for(const [from,to,controls] of [[10,35,[294,12,180,18]],[24,67,[1020,230,992,348]],[3,22,[640,240,672,226]],[44,45,[140,606,242,588]],[67,20,[1000,436,985,419]]])paths.push({from,to,controls,type:'link'})
const html=fs.readFileSync('template.html.in','utf8').replace('/*DATA*/',JSON.stringify({rooms,paths})).replace('/*MODEL*/',()=>fs.readFileSync('model.js','utf8'))
fs.writeFileSync('index.html',html)
module.exports={rooms,paths}
