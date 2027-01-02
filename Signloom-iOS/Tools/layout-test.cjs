const fs=require('node:fs');
const {open,browserArgs}=require('./player-test.cjs');
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
(async()=>{
 const browser=await chromium.launch(browserArgs);
 try{
   const results=[];
   const {page,errors,run}=await open(browser);
   await run('setup',{lang:'asl',english:false});
   for (const [width,height] of [[288,277],[343,320],[358,318],[378,330],[408,352],[692,260],[785,319],[376,590]]) {
     await page.setViewportSize({width,height});
     for (const mode of ['view','face','pair','expression','blind','beside']) {
       const expression=['expression','blind'].includes(mode);
       await run('beside',{enabled:mode==='beside'});
       await run('recognition',{blind:mode==='blind',expression});
       await run('study',{query:'你想喝水吗？',lang:'asl',english:false,autoplay:false,camera:expression?'face':mode==='beside'?'view':mode});
       await run('word',{index:1});await run('part',{index:1});
       const result=await page.evaluate(async()=> {
         await new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done)));
         const rect=id=>document.getElementById(id).getBoundingClientRect();
         const a=rect('hands'),b=rect('fcPortrait'),c=rect('fcArt');
         const canvas=document.getElementById('hands'),gl=canvas.getContext('webgl2');
         const pixels=new Uint8Array(canvas.width*canvas.height*4);
         gl.readPixels(0,0,canvas.width,canvas.height,gl.RGBA,gl.UNSIGNED_BYTE,pixels);
         let visible=0,top=0,bottom=0;
         for(let i=3;i<pixels.length;i+=4)if (pixels[i]>120){visible++; if(i>pixels.length/2)top++;else bottom++}
         const overlap=Math.max(0,Math.min(a.right,b.right)-Math.max(a.left,b.left))*Math.max(0,Math.min(a.bottom,b.bottom)-Math.max(a.top,b.top));
         return {overlap,faceWidth:b.width,faceHeight:b.height,handsWidth:a.width,handsHeight:a.height,bottom,top,visible,
           faceOnScreen: c.left>=-0.5&&c.top>=-0.5&&c.right<=innerWidth+0.5&&c.bottom<=innerHeight+0.5};
       });
       const row={width,height,mode,...result};
       results.push(row);
       if(result.overlap>0 || !result.faceOnScreen || result.visible<250 || (mode==='pair' && Math.min(result.bottom,result.top)<90))console.log('bad',row);
     }
   }
   fs.writeFileSync('.qa/layout.json',JSON.stringify(results,null,2));
   console.log(results.length,'stage samples,',errors.length,'errors,',results.filter(r=>r.overlap>0).length,'overlaps.');
   assert.equal(errors.length,0);
   assert.ok(results.every(r=>r.visible>250&&r.faceWidth>30&&r.faceOnScreen&&!r.overlap&&(r.mode!=='pair'||Math.min(r.top,r.bottom)>90)));
 }finally {await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
