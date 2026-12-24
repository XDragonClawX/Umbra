import {build} from 'esbuild';
import fs from 'node:fs';
const read=p=>fs.readFileSync(p,'utf8'),b64=p=>fs.readFileSync(p).toString('base64');
const images=Array.from({length:5},(_,i)=>'data:image/jpeg;base64,'+b64('scenes/'+i+'.jpg'));
const effects=Array.from({length:6},(_,i)=>'data:image/jpeg;base64,'+b64('effects/'+i+'.jpg'));
const js=(await build({entryPoints:['main7.js'],bundle:true,minify:true,write:false,define:{effectImages:JSON.stringify(effects),worldImages:JSON.stringify(images)},loader:{'.glsl':'text'}})).outputFiles[0].text;
let html=read('ui.html').replaceAll('3.0','7.0').replace('7.0 · Kerr','7.0 · Cosmic Phenomena').replace('Kerr • Schwarzes Loch','Cosmic Phenomena').replace('<select id="chapter"','<select id="flightName" aria-label="Kamerafahrt"></select><select id="journeyPart" aria-label="Journey-Kapitel" hidden></select><select id="chapter"').replace('</style>',read('art.css')+read('five.css')+read('worlds.css')+read('seven.css')+'</style>').replace('<audio id="asmr"',read('panel7.html')+'<audio id="asmr"').replace('THUMBS',b64('thumb.jpg'));
html=html.replace('SOFTDATA',b64('Umbra-ASMR.mp3')).replace('MUSICDATA',b64('Umbra-Soundtrack.mp3')).replace('SCRIPT',()=>js.replaceAll('</script','<\\/script'));
fs.writeFileSync('index.html',html+'<!--'+read('node_modules/three/LICENSE')+'-->');
