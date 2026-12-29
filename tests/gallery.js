import {chromium} from 'playwright-core'
import {pathToFileURL} from 'node:url'
import fs from 'node:fs'
import {shownWorlds} from '../src/worlds/catalog.js'
import {phenomenonNames,hiddenFx} from '../src/phenomena/catalog.js'
const browser=await chromium.launch({channel:process.env.BROWSER||'msedge',headless:true,args:['--enable-unsafe-swiftshader']})
try{
const page=await browser.newPage({viewport:{width:480,height:270}})
const errors=[]
page.on('pageerror',e=>{errors.push(e.message);console.error(e.stack)})
page.on('console',m=>{if(m.type()==='error'){errors.push(m.text());console.error(m.text().slice(0,1700))}})
await page.addInitScript(()=>{window.requestAnimationFrame=f=>{if(f.name||!window.advance)window.advance=f;return 1}})
await page.goto(pathToFileURL('dist/index.html').href+'#journey',{waitUntil:'domcontentloaded'})
await page.evaluate(()=>{window.ms=100;advance(ms);document.querySelector('#optimize').checked=false})
const shownFx=phenomenonNames.map((_,i)=>i).filter(i=>!hiddenFx.includes(i))
for(const [dir,ids] of [['effects',shownFx],['scenes',shownWorlds]]){
 for(const [place,i] of ids.entries()){
 const img=await page.evaluate(({dir,place})=>{
 const q=s=>document.querySelector(s)
 q('#pairWorld').checked=true
 const el=dir==='effects'?'#fxcards':'#worldCards'
 document.querySelectorAll(el+' button')[place].click()
 advance(ms+=3100);advance(ms+=5100)
 return q('canvas').toDataURL('image/jpeg',.91).split(',')[1]
 },{dir,place})
 if(errors.length)throw Error('Shader error')
 console.log(dir,i,img.length)
 fs.writeFileSync((process.env.CARDS?'assets/':'../')+dir+(process.env.CARDS?'/':'')+i+'.jpg',Buffer.from(img,'base64'))
 }
}
}finally{await browser.close()}
