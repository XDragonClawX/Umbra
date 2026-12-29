import {chromium} from 'playwright-core'
import fs from 'node:fs'
import {pathToFileURL} from 'node:url'
import assert from 'node:assert/strict'
const browser=await chromium.launch({channel:process.env.BROWSER||'msedge',args:['--enable-unsafe-swiftshader']})
try{
 const page=await browser.newPage({viewport:{width:540,height:960}})
 const errors=[]
 page.on('pageerror',e=>errors.push(e.message))
 page.on('console',m=>{if(m.type()==='error')errors.push(m.text().slice(0,1200))})
 await page.addInitScript(()=>{window.requestAnimationFrame=f=>{if(!window.advance)window.advance=f;return 1}})
 await page.goto(pathToFileURL('dist/index.html').href+'#silver',{waitUntil:'domcontentloaded'})
 assert.equal(await page.locator('#program').inputValue(),'silver')
 await page.evaluate(()=>{window.ms=100;document.querySelector('#optimize').checked=false})
 fs.mkdirSync('../silver',{recursive:true})
 for(let i=0;i<192;i++){
  const photo=await page.evaluate(i=>{
   advance(ms+=1000/24)
   return document.querySelector('canvas').toDataURL('image/jpeg',.97).split(',')[1]
  },i)
  assert.deepEqual(errors,[]);assert.ok(photo.length>8000)
  fs.writeFileSync('../silver/'+String(i).padStart(3,'0')+'.jpg',Buffer.from(photo,'base64'))
 }
}finally{await browser.close()}
