import {chromium} from 'playwright-core'
import {pathToFileURL} from 'node:url'
const browser=await chromium.launch({channel:process.env.BROWSER||'msedge',headless:true,args:['--enable-unsafe-swiftshader','--disable-gpu-sandbox']})
try{
const page=await browser.newPage({viewport:{width:800,height:450}})
const errors=[]
page.on('pageerror',e=>{errors.push(e.message);console.error(e.stack)})
page.on('console',m=>{if(m.type()==='error'){errors.push(m.text());console.error(m.text().slice(0,2000))}})
await page.goto(pathToFileURL('dist/index.html').href,{waitUntil:'domcontentloaded'})
await page.waitForTimeout(1400)
console.log(await page.evaluate(()=>[document.title,document.querySelectorAll('#worldCards button').length,document.querySelector('canvas').width]))
await page.screenshot({path:'../intro.png',timeout:60000})
if(errors.length)throw Error('Rendering failed')
}finally{await browser.close()}
