import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'node:fs'
import {programs,pose,generate} from '../src/journeys/programs.js'
import {worldNames,worldLabels,hiddenWorlds,shownWorlds} from '../src/worlds/catalog.js'
import {phenomenonNames,hiddenFx,homes} from '../src/phenomena/catalog.js'
import {resolution,adapt} from '../src/core/Quality.js'
import {tourAt,abyssPose} from '../src/core/Camera.js'
import {MathUtils} from 'three'
test('Every world and visible phenomenon has a preview and a destination',()=>{
 assert.equal(worldNames.length,15);assert.equal(worldLabels.length,15)
 assert.equal(phenomenonNames.length-hiddenFx.length,18)
 assert.equal(homes.length,phenomenonNames.length)
 for(const [dir,items] of [['scenes',worldNames],['effects',phenomenonNames]]){
  assert.equal(new Set(items).size,items.length)
  items.forEach((_,i)=>assert.ok(fs.statSync('assets/'+dir+'/'+i+'.jpg').size>1000))
 }
 assert.equal(shownWorlds.length,6)
 homes.forEach(i=>assert.ok(shownWorlds.includes(i)))
})
for(const [id,p] of Object.entries({...programs,random:generate(930)}))test(id+' timeline and camera',()=>{
 let last=-1
 assert.equal(p.chapters[0][0],0)
 for(const [t,w,name,f] of p.chapters){
  assert.ok(last<t&&t<p.duration&&name&&worldNames[w]&&!hiddenWorlds.includes(w)&&phenomenonNames[f]&&!hiddenFx.includes(f))
  last=t
 }
 if(id==='classic')return
 for(let t=0;t<p.duration;t+=.25){
  const values=pose(p,t,0)
  assert.ok(values.every(Number.isFinite)&&values[1]>0)
  if(t>0)assert.ok(values.every((v,i)=>Math.abs(v-pose(p,t-.25,0)[i])<.08))
 }
})
test('Legacy flight paths remain finite',()=>{
 for(let t=0;t<300;t++){
  assert.ok(tourAt(t%120,0).every(Number.isFinite))
  assert.ok(abyssPose(t,0,MathUtils.smoothstep,()=>0).every(Number.isFinite))
 }
})
test('Infinity reproducibility and no consecutive duplicate worlds',()=>{
 for(let i=0;i<100;i++){
  const p=generate(i)
  assert.deepEqual(p,generate(i))
  p.chapters.slice(1).forEach((row,k)=>assert.notEqual(row[1],p.chapters[k][1]))
 }
})
test('Resolution follows budget and hysteresis',()=>{
 for(let tier=0;tier<3;tier++){
  const [x,y]=resolution(3840,2160,tier,2,1)
  assert.equal(x%2+y%2,0)
  assert.ok(x*y<[1150000,2450000,5900000][tier]*1.01)
 }
 assert.equal(adapt(.55,8),.55);assert.equal(adapt(.7,37),.7);assert.equal(adapt(1,60),1)
})
