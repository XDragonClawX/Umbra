// The solar system as main menu: click, wheel, touch, keyboard and the way back.
import {chromium} from 'playwright-core'
import {pathToFileURL} from 'node:url'
import assert from 'node:assert/strict'
const browser=await chromium.launch({channel:process.env.BROWSER||'msedge',args:['--enable-unsafe-swiftshader']})
try{
 const page=await browser.newPage({viewport:{width:640,height:360}})
 const errors=[]
 page.on('pageerror',e=>errors.push(e.message))
 page.on('console',m=>{if(m.type()==='error')errors.push(m.text().slice(0,1200))})
 await page.addInitScript(()=>{delete window.requestIdleCallback;window.requestAnimationFrame=f=>{window.advance=f;return 1}})
 await page.goto(pathToFileURL('dist/index.html').href,{waitUntil:'domcontentloaded'})
 await page.evaluate(()=>{window.ms=100;document.querySelector('#optimize').checked=false;const q=document.querySelector('#quality');q.value=0;q.dispatchEvent(new Event('change'))
  window.run=n=>{for(let i=0;i<n;i++)advance(ms+=100)};run(32)})
 const run=n=>page.evaluate(n=>run(n),n),menu=()=>page.evaluate(()=>document.body.classList.contains('landing'))
 const now=()=>page.evaluate(()=>[document.querySelector('#worldNow').textContent,document.querySelector('#fxNow').textContent])
 // The middle of the sun lies outside the picture.
 const spot=key=>page.evaluate(k=>{const m=new DOMMatrix(document.querySelector(`[data-body=${k}]`).style.transform);return [Math.max(30,m.e),m.f]},key)
 assert.equal(await menu(),true)
 assert.equal(await page.locator('#bodies button').count(),10)
 await page.screenshot({path:'../system.png'})
 // The row is one stop for the tab key, and every body has room for a finger.
 assert.equal(await page.locator('#bodies button[tabindex="0"]').count(),1)
 assert.equal(await page.locator('#bodies button').evaluateAll(all=>all.every(b=>b.offsetWidth>=44&&b.offsetHeight>=44)),true)
 assert.match(await page.textContent('#hint'),/Himmelskörper/)
 // A click on the sun leads to the black hole, the button leads back.
 await page.mouse.move(...await spot('sun'));await run(1)
 assert.match(await page.locator('#bodies .hot').textContent(),/Schwarzes Loch/)
 await page.mouse.click(...await spot('sun'));await run(40)
 assert.equal(await menu(),false);assert.deepEqual(await now(),['Freier Weltraum','Original'])
 await page.mouse.move(5,150);await page.click('#toSystem');await run(32);assert.equal(await menu(),true)
 // Zooming with the wheel does the same for a planet, a short turn does not.
 await page.mouse.move(...await spot('saturn'));await page.mouse.wheel(0,-120);await run(8);assert.equal(await menu(),true)
 await page.mouse.wheel(0,120);await page.mouse.wheel(0,120);await run(20)
 for(let i=0;i<6;i++)await page.mouse.wheel(0,-120)
 await run(50);assert.equal(await menu(),false);assert.deepEqual(await now(),['Planetenringe','Original'])
 await page.keyboard.press('Escape');await run(32);assert.equal(await menu(),true)
 // Keyboard: the arrows walk along the row.
 for(let i=0;i<4;i++)await page.keyboard.press('ArrowRight')
 await page.keyboard.press('Enter');await run(40);assert.deepEqual(await now(),['Planetenrand','Aurora Veil'])
 await page.click('header section');await run(32);assert.equal(await menu(),true)
 // Names can be clicked too, even where another body is close. The hint has done its work by now.
 await page.click('[data-body=mercury] b');await run(40);assert.deepEqual(await now(),['Freier Weltraum','Solar Prominence'])
 await page.click('#toSystem');await run(32);assert.equal(await page.locator('#hint').isVisible(),false)
 // The small row in the scenes flies on without the menu and marks the place.
 await page.click('[data-body=uranus] b');await run(40);await page.mouse.move(5,150);await run(1)
 assert.equal(await page.getAttribute('[data-orbit=uranus]','aria-current'),'true')
 await page.click('[data-orbit=neptune]');await run(30);assert.equal(await menu(),false);assert.deepEqual(await now(),['Fernes Licht','Original'])
 assert.equal(await page.locator('#orbit [aria-current]').count(),1);assert.equal(await page.getAttribute('[data-orbit=neptune]','aria-current'),'true')
 await page.mouse.move(5,150);await page.click('#toSystem');await run(32)
 // The previews of the styles are part of the page.
 assert.match(await page.evaluate(()=>getComputedStyle(document.querySelector('#previews i')).backgroundImage),/^url\("data:image\/jpeg;base64,\/9j/)
 // The journey still starts from here.
 await page.selectOption('#selectTrip','voyage');await page.click('#begin');await run(3)
 assert.equal(await menu(),false);assert.match(await page.textContent('#stamp'),/06:00/)
 assert.deepEqual(errors,[]);console.log('ok')
}finally{await browser.close()}
