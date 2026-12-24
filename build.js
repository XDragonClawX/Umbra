import {build} from 'esbuild';
import fs from 'node:fs';
const read=p=>fs.readFileSync(p,'utf8'),b64=p=>fs.readFileSync(p).toString('base64');
const images=Array.from({length:5},(_,i)=>'data:image/jpeg;base64,'+b64('scenes/'+i+'.jpg'));
const js=(await build({entryPoints:['main6.js'],bundle:true,minify:true,write:false,define:{worldImages:JSON.stringify(images)},loader:{'.glsl':'text'}})).outputFiles[0].text;
let html=read('ui.html').replaceAll('3.0','6.0').replace('6.0 · Kerr','6.0 · Worlds Beyond').replace('Kerr • Schwarzes Loch','Worlds Beyond').replace('<select id="chapter"','<select id="flightName" aria-label="Kamerafahrt"></select><select id="journeyPart" aria-label="Journey-Kapitel" hidden></select><select id="chapter"').replace('</style>',read('art.css')+read('five.css')+read('worlds.css')+'</style>').replace('<audio id="asmr"',read('panel6.html')+'<audio id="asmr"').replace('THUMBS',b64('thumb.jpg'));
html=html.replace('SOFTDATA',b64('Umbra-ASMR.mp3')).replace('MUSICDATA',b64('Umbra-Soundtrack.mp3')).replace('SCRIPT',()=>js.replaceAll('</script','<\\/script'));
fs.writeFileSync('index.html',html+'<!--'+read('node_modules/three/LICENSE')+'-->');
