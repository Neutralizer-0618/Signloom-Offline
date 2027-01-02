// Offline rendering audit. A visible frame is not a linguistic review or a collision test.
const {open,browserArgs,read}=require('./player-test.cjs');
const {chromium}=require('playwright');
const fs=require('node:fs');
const assert=require('node:assert/strict');
const added=process.argv.includes('--added');
const all=JSON.parse(read('Words.json'));
const views=added?['view','face','pair']:['view','face'];
const signs=(added?all:JSON.parse(read('Library.json')).concat(all)).filter(e=>e.shelf==='sign'&&e.signID);
const dir='.qa';
fs.mkdirSync(dir,{recursive:true});
(async()=>{
  const browser=await chromium.launch(browserArgs);
  const limited=Number(process.argv[2]);
  const label=added?'added':limited?'spot':'sweep';
  const file=dir+'/'+label+'.ndjson';
  fs.writeFileSync(file,'');
  try{
    const {page,errors}=await open(browser,358,335);
    await page.context().setOffline(true);
    const report=[];
    for (let offset=0;offset<signs.length;offset+=8) {
      const slice=signs.slice(offset,Math.min(offset+8,limited||signs.length));
      if(!slice.length) break;
      const results=await page.evaluate(async ([rows,views])=>{
        const native=window.signloomNative;
        const canvas=document.getElementById('hands');
        const gl=canvas.getContext('webgl2');
        const settle=()=>new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done)));
        await settle();
        let pixels;
        let results=[];
        for(const {signID,language} of rows) {
          native.perform('study',{lang:language,english:false,sign:signID,camera:'view',autoplay:false});
          for (const camera of views) {
            native.perform('press',{id:camera});
            for(let i=0;i<3;i++) {
              native.perform('part',{index:i});
              await settle();
              const info=native.snapshot();
              if(pixels?.length !== canvas.width*canvas.height*4) pixels=new Uint8Array(canvas.width*canvas.height*4);
              gl.readPixels(0,0,canvas.width,canvas.height,gl.RGBA,gl.UNSIGNED_BYTE,pixels);
              let visible=0,left=0,right=0,top=0,bottom=0;
              const w=canvas.width,h=canvas.height;
              for(let n=3;n<pixels.length;n+=4) {
                if(pixels[n]<120) continue;
                visible++;const x=(n>>2)%w;
                if(x===0)left++;
                if(x===w-1)right++;
                if(n<4*w)bottom++;
                if(n>=4*w*(h-1))top++;
              }
              const ok=info.available && !gl.isContextLost() && visible>250 && info.camera===camera &&
                info.tokens.some(t=>t.id===signID) && info.steps[i]?.selected && info.lang===language;
              results.push({signID,language,camera,step:i+1,visible,left,right,top,bottom,ok:!!ok,
                ...(!ok ? {w,h,alpha:gl.getContextAttributes()?.preserveDrawingBuffer,errors:gl.getError(),id:info.tokens.map(t=>t.id),stage:info.steps.findIndex(r=>r.selected)}:{})});
            }
          }
        }
        return results;
      },[slice,views]);
      fs.appendFileSync(file,results.map(r=>JSON.stringify(r)+'\n').join(''));
      report.push(...results);
      if(offset%80===0) console.log('Signs',offset+slice.length, 'problem frames',report.filter(r=>!r.ok).length);
    }
    const trouble=report.filter(r=>!r.ok);
    const count=report.length;
    const result={signs:count/(3*views.length),frames:count,passed:count-trouble.length,issues:trouble.slice(0,5),
                  minOpaquePixels:Math.min(...report.map(r=>r.visible)),topEdge:report.filter(r=>r.top).length,
                  sideEdge:report.filter(r=>r.left||r.right).length,pageErrors:errors};
    fs.writeFileSync(dir+'/'+label+'.json',JSON.stringify(result,null,2));
    console.log(result);
    assert.equal(count,(limited||signs.length)*3*views.length);
    assert.equal(trouble.length,0);
    if(!limited&&!added) {
      const dynamic=['cn:textMessage','cn:chat','cn:white','cn:teach','cn:cola','cn:hospital','cn:gohome'];
      const focused=report.filter(r=>dynamic.includes(r.signID));
      assert.equal(focused.length,42);
      assert.ok(focused.every(r=>r.visible>3000),'The hidden hand must not pull the camera back');
    }
    assert.deepEqual(errors,[]);
  } finally {await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
