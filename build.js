import {build} from 'esbuild'
import fs from 'node:fs'
import {worldNames,hiddenWorlds} from './src/worlds/catalog.js'
const read=p=>fs.readFileSync(p,'utf8').replaceAll('\r\n','\n')
const media=p=>fs.readFileSync('assets/'+p).toString('base64')
const cards=(dir,n,hidden=[])=>Array.from({length:n},(_,i)=>{
 const p=dir+'/'+i+'.jpg'
 return !hidden.includes(i)&&fs.existsSync('assets/'+p)?'data:image/jpeg;base64,'+media(p):''
})
const dev=process.argv.includes('--dev')
const bundle=await build({entryPoints:['src/core/Renderer.js'],bundle:true,minify:!dev,write:false,
 sourcemap:dev?'inline':false,loader:{'.glsl':'text'},
 define:{effectImages:JSON.stringify(cards('effects',20)),worldImages:JSON.stringify(cards('scenes',worldNames.length,hiddenWorlds))}})
const slots={styles:(read('src/ui/base.css')+'\n'+read('src/ui/theme.css')).replace('THUMBS',media('thumb.jpg')),studio:read('src/ui/studio.html'),home:read('src/ui/home.html'),
 SOFTDATA:media('Umbra-ASMR.mp3'),MUSICDATA:media('Umbra-Soundtrack.mp3'),
 SCRIPT:bundle.outputFiles[0].text.replaceAll('</script','<\\/script')}
const html=read('src/ui/index.html').replace(/\{\{(\w+)\}\}|SOFTDATA|MUSICDATA|SCRIPT/g,(match,key)=>slots[key||match])
fs.mkdirSync('dist',{recursive:true})
fs.writeFileSync(dev?'dist/dev.html':'dist/index.html',html+'<!--'+read('node_modules/three/LICENSE')+'-->')

