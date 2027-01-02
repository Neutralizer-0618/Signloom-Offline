// Capture local study poses for manual framing checks, never user photos.
const {open,browserArgs}=require('./player-test.cjs');
const {chromium}=require('playwright');
const fs=require('node:fs');
const assert=require('node:assert/strict');
(async()=>{
 const b=await chromium.launch(browserArgs);
 try {
   const {page,run,errors}=await open(b,358,335);
   const file=process.argv[2]||'edge';
   const args=process.argv.slice(3);
   const choices=args.length ? args : ['late.face.2','shower.view.1','bag.face.1','clothes.view.2','water.view.2'];
   for(let choice of choices) {
     let [sign,camera,i,zooms,width,height]=choice.split('.');
     await page.setViewportSize({width:parseInt(width)||358,height:parseInt(height)||335});
     const lang=sign.startsWith("cn:")?"csl":"asl";
     await run('study',{sign,lang,camera,autoplay:false});
     await run('press',{id:'reset'});
     await run('part',{index:Number(i)-1});
     for(let s=0;s<Number(zooms);s++)await run('press',{id:'out'});
     await page.evaluate(()=>new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done))));
     await page.screenshot({path:'.qa/'+file+'-'+choice.replace(':','-')+'.png'});
   }
   assert.deepEqual(errors,[]);
 } finally {await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
