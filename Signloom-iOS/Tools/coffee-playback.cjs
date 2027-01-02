// Real-time desktop playback through all words. This does not measure iPhone speed.
const {open,browserArgs}=require('./player-test.cjs');
const {chromium}=require('playwright'),fs=require('node:fs'),assert=require('node:assert/strict');
(async()=>{
 const b=await chromium.launch(browserArgs);
 const runs=[];
 try{
   const {run,page,errors}=await open(b,368,425);
   for(const [lang,camera] of [['asl','view'],['csl','pair'],['asl','face']]){
     const query="let's grab a coffee in the afternoon to talk about what happened recently.";
     const sample=await run('study',{lang,query,whole:true,camera,autoplay:false,speed:1});
     assert.ok(sample.available && sample.canPlayAll && sample.whole && !sample.loops.length);
     const trace=await page.evaluate(async()=>{
       const el=id=>document.getElementById(id),gl=el('hands').getContext('webgl2'),api=window.signloomNative;
       const frame=()=>new Promise(resolve=>requestAnimationFrame(resolve));
       const seen=[],stage=el('sequence'),total=parseFloat(el('total').textContent);
       await frame();
       const start=performance.now();
       api.perform('press',{id:'restart'});
       let elapsed=0;
       do {
         await frame();
         const i=api.snapshot().tokens.findIndex(t=>t.selected);
         if(i>=0&&seen.at(-1)!==i)seen.push(i);
         elapsed=parseFloat(el('at').textContent);
       } while(elapsed<total && performance.now()-start<total*1800+3000);
       return {seen,elapsed,total,glLost:gl.isContextLost(),glError:gl.getError(),count:stage.children.length};
     });
     const ids=sample.tokens.map(t=>t.id);
     runs.push({lang,camera,query,ids,...trace});
     console.log(lang,camera,trace.seen.join(','),trace.total,trace.glError);
     assert.equal(trace.glError,0);assert.ok(!trace.glLost);
     assert.deepEqual(trace.seen,ids.map((_,i)=>i));
     assert.equal(trace.total,trace.elapsed);
   }
   assert.deepEqual(errors,[]);
   fs.writeFileSync('.qa/coffee-playback.json',JSON.stringify({platform:'Offline desktop Chromium',runs},null,2)+'\n');
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1});

