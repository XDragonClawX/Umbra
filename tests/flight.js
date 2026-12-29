import {chromium} from 'playwright-core'
import fs from 'node:fs'
import {pathToFileURL} from 'node:url'
import assert from 'node:assert/strict'
import {voyage,duration} from '../src/flight/track.js'
const b=await chromium.launch({channel:process.env.BROWSER||'msedge',args:['--enable-unsafe-swiftshader']})
try{
 const p=await b.newPage({viewport:{width:512,height:288}})
 const errors=[]
 p.on('pageerror',e=>{errors.push(e.message);console.error(e.stack)})
 p.on('console',m=>{if(m.type()==='error'){errors.push(m.text());console.error(m.text().slice(0,2300))}})
 await p.addInitScript(()=>{window.requestAnimationFrame=f=>{if(!window.advance)window.advance=f;return 1}})
 await p.goto(pathToFileURL('dist/index.html').href+'#flight',{waitUntil:'domcontentloaded'})
 await p.evaluate(()=>{window.ms=100;document.querySelector('#optimize').checked=false;advance(ms)})
 for(const t of [...voyage.chapters.flatMap(([t])=>[t,t+11,t+34]),duration-.02,.01]){
  const [chapter,pic]=await p.evaluate(t=>{
   const seek=document.querySelector('#seek')
   seek.value=t;seek.dispatchEvent(new Event('input'));advance(ms+=16)
   return [document.querySelector('#journeyPart').value,document.querySelector('canvas').toDataURL('image/jpeg',.94).split(',')[1]]
  },t)
  assert.equal(+chapter,Math.floor(t/60))
  assert.deepEqual(errors,[]);assert.ok(pic.length>1600)
  fs.writeFileSync('../space'+t+'.jpg',Buffer.from(pic,'base64'))
  console.log(t,pic.length)
 }
}finally{await b.close()}
