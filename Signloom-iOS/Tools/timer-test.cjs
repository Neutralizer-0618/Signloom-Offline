// Run real wall-clock drills. No accelerated timers, network or mocked WebGL.
const {open,browserArgs}=require('./player-test.cjs');
const fs = require('node:fs');
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
(async()=>{
 const browser=await chromium.launch(browserArgs);
 const results=[];
 try {
   const {page,errors,run}=await open(browser);
   await run('setup',{lang:'asl',english:true});
   for (const speed of [1,0.5,0.25]) {
     await run('study',{query:'Do you want to drink water?',lang:'asl',english:true,whole:true,speed,autoplay:false});
     const duration=await page.evaluate(()=>parseFloat(document.querySelector('#total').textContent));
     const start=Date.now();
     await run('press',{id:'practice'});
     await page.waitForFunction(()=>document.querySelector('#status').textContent.startsWith('Your turn'),null,{timeout:95000});
     const durationMS=Date.now()-start;
     const model=await run('read');
     const seconds=Number(model.status.match(/\d+/)?.[0]);
     const expected=Math.ceil(duration/speed);
     assert.equal(model.practice,true);
     assert.equal(model.speed,speed);
     assert.equal(seconds,Math.max(4,expected));
     assert.ok(durationMS>duration/speed*1000,'must show the full demonstration');
     await run('doneTurn');
     await page.waitForFunction(()=>document.querySelector('#status').textContent.includes('Round 2'),null,{timeout:2500});
     await run('pause');
     const after=await run('read');
     assert.equal(after.practice,false);
     assert.equal(after.status,'');
     results.push({speed,duration,seconds,durationMS});
     console.log(results.at(-1));
   }
   assert.deepEqual(errors,[]);
   fs.writeFileSync('.qa/timers.json',JSON.stringify(results,null,2));
 } finally {await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
