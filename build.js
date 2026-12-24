import {build} from 'esbuild';
import fs from 'node:fs';
const read=p=>fs.readFileSync(p,'utf8'),write=(p,x)=>fs.writeFileSync(p,x);
let js=(await build({entryPoints:['main5.js'],bundle:true,minify:true,write:false,loader:{'.glsl':'text'}})).outputFiles[0].text;
let html=read('ui.html').replaceAll('3.0','5.0').replace('5.0 · Kerr','5.0 · Cosmic Art Studio').replace('Kerr • Schwarzes Loch','Cosmic Art Studio').replace('<select id="chapter"','<select id="flightName" aria-label="Kamerafahrt"></select><select id="chapter"').replace('</style>',read('art.css')+read('five.css')+'</style>').replace('<audio id="asmr"',read('panel5.html')+'<audio id="asmr"').replace('THUMBS',fs.readFileSync('thumb.jpg').toString('base64'));
write('index.html',html.replace('SOFTDATA',fs.readFileSync('Umbra-ASMR.mp3').toString('base64')).replace('MUSICDATA',fs.readFileSync('Umbra-Soundtrack.mp3').toString('base64')).replace('SCRIPT',()=>js.replaceAll('</script','<\\/script'))+'<!--'+read('node_modules/three/LICENSE')+'-->');


