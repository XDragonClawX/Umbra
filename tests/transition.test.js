import test from 'node:test'
import assert from 'node:assert/strict'
import {transition,eventTime} from '../src/journeys/transition.js'
import {programs} from '../src/journeys/programs.js'
test('Crossfades are monotone, symmetric and meet at rest',()=>{
 for(const seconds of [2.6,18,20]){
  assert.equal(transition(-1,seconds),0)
  assert.equal(transition(seconds+1,seconds),1)
  assert.ok(transition(seconds*.001,seconds)<1e-7)
  let previous=0
  for(let i=0;i<=1000;i++){
   const t=i*seconds/1000,w=transition(t,seconds)
   assert.ok(w>=previous&&w<=1)
   assert.ok(Math.abs(w+transition(seconds-t,seconds)-1)<1e-12)
   previous=w
  }
 }
})
test('Consecutive chapters keep the clock of their shared sky',()=>{
 const rows=programs.beyond.chapters
 assert.equal(eventTime(rows,1,125),125)
 assert.equal(eventTime(rows,2,245),5)
 assert.equal(eventTime(rows,8,965),125)
 assert.equal(eventTime(rows,10,1175),95)
})
