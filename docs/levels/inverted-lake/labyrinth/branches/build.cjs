const fs=require('node:fs'),path=require('node:path')
const read=file=>fs.readFileSync(path.join(__dirname,file),'utf8')
// Read the approved layout without rebuilding the previous review.
const data=JSON.parse(read('../index.html').split('const data=')[1].split(';\n')[0])
data.rooms[2].name='升降机'
data.rooms[31].name='地面'
data.rooms[52].name='盐床核心'
data.rooms[57].name='纱廊'
data.paths.find(p=>p.from===7&&p.to===4).type='updraft'
data.paths.find(p=>p.from===8&&p.to===4).type='lift'
data.paths.find(p=>p.from===9&&p.to===5).type='drop'
if(require.main===module){
 const html=read('template.html.in').replace('/*DATA*/',JSON.stringify(data)).replace('/*MODEL*/',()=>read('story.js')+'\n'+read('recess.js'))
 fs.writeFileSync(path.join(__dirname,'index.html'),html)
}
module.exports=data
