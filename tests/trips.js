import {chromium} from 'playwright-core'
import {pathToFileURL} from 'node:url'
import assert from 'node:assert/strict'
import fs from 'node:fs'
const browser=await chromium.launch({channel:process.env.BROWSER||'msedge',headless:true,args:['--enable-unsafe-swiftshader']})
try{
 const page=await browser.newPage({viewport:{width:390,height:844}})
 const errors=[]
 page.on('pageerror',e=>{errors.push(e.message);console.error(e.stack)})
 page.on('console',m=>{if(m.type()==='error'){errors.push(m.text());console.error(m.text().slice(0,1000))}})
 await page.addInitScript(()=>{window.requestAnimationFrame=f=>{if(!window.advance)window.advance=f;return 1}})
 await page.goto(pathToFileURL('dist/index.html').href,{waitUntil:'domcontentloaded'})
 await page.evaluate(()=>{window.ms=100;advance(ms);document.querySelector('#optimize').checked=false})
 await page.screenshot({path:'../mobile.png',timeout:90000})
 await page.evaluate(()=>{document.querySelector('#selectTrip').value='beyond';document.querySelector('#begin').click();advance(ms+=3000)})
 await page.screenshot({path:'../flight.png',timeout:90000})
 await page.setViewportSize({width:400,height:225})
 for(const t of [32,150,272,394,517,613,755,766,791,867,995,1105,1193]){
 const state=await page.evaluate(t=>{
 const q=s=>document.querySelector(s),seek=q('#seek')
 seek.value=t;seek.dispatchEvent(new Event('input'));advance(ms+=16)
 return [q('#worldNow').textContent,q('#fxNow').textContent,q('#stamp').textContent,q('canvas').toDataURL('image/jpeg',.91).split(',')[1]]
 },t)
 const jpeg=state.pop()
 console.log(t,...state)
 if(t===791)assert.equal(state[0],'Eislandschaft');assert.match(state[2],/20:00/);assert.ok(jpeg.length>1500);assert.deepEqual(errors,[])
 fs.writeFileSync('../frame'+t+'.jpg',Buffer.from(jpeg,'base64'))
 }
 for(const id of ['classic','calm','star','end','infinity']){
 const result=await page.evaluate(id=>{
 const p=document.querySelector('#program');p.value=id;p.dispatchEvent(new Event('change'))
 advance(ms+=3000)
 return [p.value,document.querySelector('#journeyPart').length,document.querySelector('#stamp').textContent]
 },id)
 assert.equal(result[0],id);assert.ok(result[1]>=5);console.log(result)
 }
 await page.setViewportSize({width:390,height:844})
 await page.evaluate(()=>{document.querySelector('#dream').click();advance(ms+=1000);document.querySelector('#worldButton').click()})
 await page.screenshot({path:'../studio.png',timeout:90000})
 assert.equal(await page.locator('#dream').getAttribute('aria-pressed'),'true')
 assert.deepEqual(errors,[])
}finally{await browser.close()}
