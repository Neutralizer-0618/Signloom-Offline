const {open,browserArgs}=require('./player-test.cjs');
const {chromium}=require('playwright');
const fs=require('node:fs');
const assert=require('node:assert/strict');
(async()=>{
  const b=await chromium.launch(browserArgs);
  try {
    const {page,run,errors}=await open(b,358,335);
    const signs=['textMessage','chat','white','teach','cola','hospital','gohome'];
    const report={solo:[],sentences:[],errors};
    for (const camera of ['view','face','pair']) {
      await page.setViewportSize({width:358,height:camera==='pair'?510:335});
      for(const step of [...signs.map(s=>({sign:'cn:'+s})),...['好，我们用手语聊。','我给你发短信','我想回家','你能教我手语吗？'].map(query=>({query}))]){
        const sample=await run('study',{lang:'csl',camera,autoplay:false,whole:true,...step});
        assert.ok(sample.tokens.some(t=>signs.map(s=>'cn:'+s).includes(t.id)),JSON.stringify([step,sample.tokens.map(t=>t.id)]));
        const data=await page.evaluate(async ({camera,sentence})=>{
          const u=window.signloomNative;
          const canvas=document.getElementById('hands');
          const settle=()=>new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done)));
          await settle();
          const gl=canvas.getContext('webgl2'), w=canvas.width, h=canvas.height;
          const bytes=new Uint8Array(w*h*4);
          const result=[];
          const n=sentence?60:24;
          for(let k=0;k<=n;k++) {
            u.perform('seek',{value:k/n});
            await settle();
            gl.readPixels(0,0,w,h,gl.RGBA,gl.UNSIGNED_BYTE,bytes);
            let top=0,bottom=0;
            for(let i=3;i<bytes.length;i+=4)if (bytes[i]>120) { if(i>bytes.length/2) top++; else bottom++; }
            const coverage=(camera==='pair'?2*Math.min(top,bottom):top+bottom)/(w*h);
            const snapshot=u.snapshot();
            result.push({t:k/n,coverage,valid:snapshot.available&&snapshot.camera===camera&&snapshot.lang==='csl'&&!gl.isContextLost()});
          }
          return result;
        },{camera,sentence:!!step.query});
        const minimum=Math.min(...data.map(x=>x.coverage)),maximum=Math.max(...data.map(x=>x.coverage));
        const stat={entry:step.query||step.sign,camera,count:data.length,minimum,maximum,valid:data.every(x=>x.valid)};
        console.log(stat.entry,camera,minimum.toFixed(3),maximum.toFixed(3),stat.valid);
        report[step.query?'sentences':'solo'].push(stat);
      }
    }
    fs.writeFileSync('.qa/motion.json',JSON.stringify(report,null,2));
    const rows=report.solo.concat(report.sentences);
    console.log(rows.reduce((n,x)=>n+x.count,0),'animation samples');
    assert.deepEqual(errors,[]);
    assert.ok(rows.every(x=>x.valid&&x.minimum>.02&&x.maximum<.9));
  } finally {await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
