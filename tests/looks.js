import {chromium} from 'playwright-core'
import {pathToFileURL} from 'node:url'
import assert from 'node:assert/strict'
import fs from 'node:fs'
const browser=await chromium.launch({channel:process.env.BROWSER||'msedge',args:['--enable-unsafe-swiftshader']})
try{
 const page=await browser.newPage({viewport:{width:390,height:844}})
 const errors=[]
 page.on('pageerror',e=>errors.push(e.message))
 page.on('console',m=>{if(m.type()==='error')errors.push(m.text().slice(0,800))})
 await page.addInitScript(()=>{window.requestAnimationFrame=f=>{if(!window.advance)window.advance=f;return 1}})
 await page.goto(pathToFileURL('dist/index.html').href)
 assert.deepEqual(errors,[])
 assert.equal(await page.inputValue('#holeLook'),'classic')
 assert.ok(await page.isVisible('#holeLook'))
 await page.screenshot({path:'../look.png'})
 await page.selectOption('#selectTrip','silver')
 assert.equal(await page.isVisible('#holeLook'),false)
 await page.selectOption('#selectTrip','voyage')
 await page.selectOption('#holeLook','silver')
 await page.reload()
 assert.equal(await page.inputValue('#tripLook'),'silver')
 await page.setViewportSize({width:640,height:360})
 await page.evaluate(()=>{document.querySelector('#begin').click();for(let i=0;i<32;i++)advance(100+i*50)})
 for(const look of ['silver','classic']){
  const jpg=await page.evaluate(look=>{
   const style=document.querySelector('#tripLook')
   style.value=look;style.dispatchEvent(new Event('change'))
   const seek=document.querySelector('#seek')
   seek.value=791;seek.dispatchEvent(new Event('input'));advance(look==='silver'?1700:1750)
   return document.querySelector('canvas').toDataURL('image/jpeg',.95).split(',')[1]
  },look)
  assert.equal(await page.inputValue('#holeLook'),look)
  assert.deepEqual(errors,[])
  assert.ok(jpg.length>8000)
  fs.writeFileSync('../'+look+'-look.jpg',Buffer.from(jpg,'base64'))
 }
}finally{await browser.close()}
