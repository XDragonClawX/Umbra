import {chromium} from 'playwright-core'
import {pathToFileURL} from 'node:url'
import assert from 'node:assert/strict'
const browser=await chromium.launch({channel:process.env.BROWSER||'msedge',headless:true,args:['--enable-unsafe-swiftshader','--mute-audio']})
try{
 const page=await browser.newPage({viewport:{width:360,height:202}})
 const errors=[]
 page.on('pageerror',e=>{errors.push(e.message);console.error(e.stack)})
 page.on('console',m=>{if(m.type()==='error'){errors.push(m.text());console.error(m.text().slice(0,1200))}})
 await page.addInitScript(()=>{
  window.bytes=0
  const Recorder=window.MediaRecorder
  window.MediaRecorder=class extends Recorder{
   constructor(stream,options){
    super(stream,options);window.tracks=stream.getTracks().map(t=>t.kind)
    this.addEventListener('dataavailable',e=>window.bytes+=e.data.size)
   }
  }
 })
 await page.goto(pathToFileURL('dist/index.html').href+'#journey',{waitUntil:'domcontentloaded'})
 const tracks=await page.evaluate(async()=>{
  const q=s=>document.querySelector(s)
  q('#sound').click()
  await new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)))
  await q('#movie').onclick()
  return window.tracks
 })
 console.log(tracks)
 assert.deepEqual(tracks.sort(),['audio','video'])
 await page.waitForFunction(()=>window.bytes>1000,null,{timeout:90000})
 console.log('Recorded bytes',await page.evaluate(()=>window.bytes))
 const download=page.waitForEvent('download',{timeout:30000})
 await page.evaluate(()=>document.querySelector('#movie').click())
 const file=await download
 console.log(file.suggestedFilename(),await file.failure())
 assert.equal(await file.failure(),null)
 assert.deepEqual(errors,[])
}finally{await browser.close()}
