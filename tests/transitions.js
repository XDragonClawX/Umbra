import {chromium} from 'playwright-core'
import fs from 'node:fs'
import {pathToFileURL} from 'node:url'
const live=process.argv.includes('--live'),name=live?'before':'after'
const browser=await chromium.launch({channel:'msedge',args:['--enable-unsafe-swiftshader']})
try{
const p=await browser.newPage({viewport:{width:512,height:288}})
const errors=[]
p.on('pageerror',e=>{errors.push(e.message);console.error(e.message)})
p.on('console',m=>{if(m.type()==='error'&&!m.location().url.endsWith('favicon.ico')){errors.push(m.text());console.error(m.text().slice(0,1200))}})
await p.route('**/favicon.ico',r=>r.fulfill({status:204}))
await p.addInitScript(()=>{window.requestAnimationFrame=f=>{if(!window.advance)window.advance=f;return 1}})
await p.goto((live?'https://xdragonclawx.github.io/Umbra-Demo/':pathToFileURL('dist/index.html').href)+'#journey',{waitUntil:'domcontentloaded',timeout:90000})
console.log(await p.title())
await p.evaluate(()=>{window.ms=100;advance(ms);document.querySelector('#optimize').checked=false})
for(const t of [32,119,124,130,136,145,244,250,275,300,355,365,370,375,380,484,510,604,720,765.9,766.1,790,844,850,860,1085,1179,1199.96,0.02]){
 const data=await p.evaluate(t=>{
 const seek=document.querySelector('#seek')
 seek.value=t;seek.dispatchEvent(new Event('input'))
 advance(ms+=16)
 const canvas=document.querySelector('canvas'),probe=document.createElement('canvas')
 probe.width=64;probe.height=36
 const ctx=probe.getContext('2d');ctx.drawImage(canvas,0,0,64,36)
 const rgb=ctx.getImageData(0,0,64,36).data
 let delta=0,avg=0
 for(let i=0;i<rgb.length;i+=4){avg+=rgb[i+1];delta+=Math.abs(rgb[i+1]-(window.prev?.[i+1]??rgb[i+1]))}
 window.prev=rgb
 return [canvas.toDataURL('image/jpeg',.94).split(',')[1],Math.round(avg/2304),Math.round(delta/2304)]
 },t)
 console.log(t,data[1],data[2])
 if(errors.length)throw Error('WebGL failed')
 fs.writeFileSync('../'+name+t+'.jpg',Buffer.from(data[0],'base64'))
}
}finally{await browser.close()}
