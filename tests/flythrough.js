import {chromium} from 'playwright-core'
import fs from 'node:fs'
import {pathToFileURL} from 'node:url'
import assert from 'node:assert/strict'
import {duration} from '../src/flight/track.js'
const browser=await chromium.launch({channel:process.env.BROWSER||'msedge',args:['--enable-unsafe-swiftshader']})
try{
 const page=await browser.newPage({viewport:{width:640,height:360}})
 const errors=[]
 page.on('pageerror',e=>errors.push(e.message))
 page.on('console',m=>{if(m.type()==='error')errors.push(m.text().slice(0,600))})
 await page.addInitScript(()=>{window.requestAnimationFrame=f=>{if(!window.advance)window.advance=f;return 1}})
 await page.goto(pathToFileURL('dist/index.html').href,{waitUntil:'domcontentloaded'})
 assert.equal(await page.locator('#selectTrip').inputValue(),'voyage')
 fs.mkdirSync('../flythrough',{recursive:true})
 await page.evaluate(()=>{
  document.querySelector('#begin').click()
  document.querySelector('#optimize').checked=false
  window.ms=100
 })
 for(let i=0;i<duration/1.25;i++){
  const [chapter,photo]=await page.evaluate(i=>{
   advance(i ? ms+=1250 : ms)
   const canvas=document.querySelector('canvas')
   if(canvas.style.opacity!=='1')throw Error('Invisible frame')
   return [document.querySelector('#journeyPart').value,canvas.toDataURL('image/jpeg',.95).split(',')[1]]
  },i)
  assert.deepEqual(errors,[])
  assert.equal(+chapter,Math.floor(i*1.25/60))
  assert.ok(photo.length>8000)
  fs.writeFileSync('../flythrough/'+String(i).padStart(4,'0')+'.jpg',Buffer.from(photo,'base64'))
  if(i%48===0)console.log(i*1.25,duration)
 }
 assert.equal(await page.evaluate(()=>{advance(ms+=1250);return document.querySelector('#journeyPart').value}),'0')
}finally{await browser.close()}
