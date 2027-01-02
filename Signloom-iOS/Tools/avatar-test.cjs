// Requires Playwright and local Chrome only for authoring checks, never inside the app.
const {chromium}=require('playwright');
const {open,browserArgs}=require('./player-test.cjs');
const assert=require('node:assert/strict');
async function verify() {
  const browser=await chromium.launch(browserArgs);
  try {
    const {page,run,errors}=await open(browser,390,357);
    const use=model=>page.evaluate(key=>window.signloomAvatar(key),model);
    const snap=()=>page.evaluate(()=>{
      const node=id=>document.getElementById(id);
      const art=node('fcArt');
      const box=art.getBoundingClientRect();
      return {
        visible:box.width>0&&box.height>0&&getComputedStyle(art).visibility!=='hidden',
        width:box.width,
        cue:window.signloomNative.snapshot().cue,
        at:node('seek').value,
        eyes:getComputedStyle(node('fcEyes')).transform,
        browL:node('fcBrowL').getAttribute('d'),
        browR:node('fcBrowR').getAttribute('d'),
        head:node('fcHead').getAttribute('transform'),
        features:node('fcFeatures').getAttribute('transform'),
        mouth:node('fcMouth').getAttribute('d'),
        arrows:['fcIn','fcUp','fcShake'].map(k=>getComputedStyle(node(k)).display)
      };
    });
    const verifyArtwork=async(model)=>{
      const v=await page.evaluate(()=>{
        const art=document.querySelector('#fcArt');
        const visible=query=> {
          const node=art.querySelector(query);
          return Boolean(node&&getComputedStyle(node).display!=='none');
        };
        return [visible('#fcHead > path'),visible('#fcHead > .fcWoman'),
          visible('g[clip-path] > path'),visible('g[clip-path] > .fcWoman'),
          visible('#fcFeatures'),visible('#fcEyes')];
      });
      assert.deepEqual(v,model==='man'?[true,false,true,false,true,true]:[false,true,false,true,true,true]);
    };
    const emit=async key=>{
      if (process.argv.slice(2).includes(key)) {
        const jpg=await page.screenshot({type:'jpeg',quality:94});
        console.log('image '+key+' '+jpg.toString('base64'));
      }
    };
    assert.equal(await use(),'man');
    await run('setup',{lang:'asl',english:false,speed:1,tone:0});
    await run('study',{lang:'asl',query:'我想喝水。',autoplay:false});
    await run('portrait',{style:'face'});
    const original=await page.screenshot();
    for (const model of ['woman','man']) {
      assert.equal(await use(model),model);
      await verifyArtwork(model);
      await emit(model);
    }
    assert.deepEqual(await page.screenshot(),original,'male portrait must revert pixel-for-pixel');
    await page.evaluate(require('./player-test.cjs').read('Avatar.js'));
    assert.equal(await use('unknown'),'man');
    const layouts=[];
    let n=0,shakes=0;
    const poses=new Set();
    for (const mode of ['mini','beside','face']) {
      await run('beside',{enabled:mode==='beside'});
      await run('portrait',{style:mode==='face'?'face':'normal'});
      for (const lang of ['asl','csl']) for (const query of ['你想喝水。','你想喝水吗？','洗手间在哪里？','我不想喝水。']) {
        const study=await run('study',{query,lang,english:lang==='asl',autoplay:false,whole:true});
        if (study.cue?.first>=0) await run('cue');
        if (study.cue?.kind==='no'&&study.cue?.first>=0) {
          await page.evaluate(()=>{
            for(let i=1;i<32;i+=1) {
              window.signloomNative.perform('seek',{value:i/32});
              const x=document.getElementById('fcFeatures').getAttribute('transform');
              if(x && Math.abs(parseFloat(x.slice(10)))>3) break;
            }
          });
        }
        const state=await snap();
        assert(state.visible && state.cue,JSON.stringify(state));
        if (state.head && !/translate\(-?0\.00 /.test(state.head)) shakes++;
        poses.add(state.cue.pose);
        if (!layouts.some(x=>x.mode===mode)) layouts.push({mode,width:state.width});
        for (const model of ['man','woman']) {
          assert.equal(await use(model),model);
          await verifyArtwork(model);
          assert.deepEqual(await snap(),state,'an avatar swap must not change the timeline or cue');
          n++;
        }
        if (lang==='asl') await emit(mode+'-'+state.cue.pose);
      }
    }
    assert.deepEqual([...poses].sort(),['no','raise','still','wh']);
    assert(shakes>0,'test actual animated head movement');
    assert.equal(await page.locator('#fcArt .fcWoman').count(),3);
    await run('portrait',{style:'off'});
    assert.equal((await snap()).visible,false);
    assert.equal(await use(),'woman');
    await run('portrait',{style:'normal'});
    await run('recognition',{blind:true,expression:true});
    assert((await snap()).visible);
    await run('study',{query:'我不想喝水。',lang:'asl',autoplay:false});
    const motion=await page.evaluate(()=>{
      const api=window.signloomNative;
      const frames=[];
      for(let i=0;i<=40;i++) {
        api.perform('seek',{value:i/40});
        frames.push(document.getElementById('fcFeatures').getAttribute('transform'));
      }
      return frames;
    });
    assert(new Set(motion).size>4,'head pose did not follow sign phase');
    await page.emulateMedia({reducedMotion:'reduce'});
    await run('study',{query:'我不想喝水。',lang:'asl',autoplay:false});
    await run('cue');
    assert.equal((await snap()).head,null);
    assert.equal((await snap()).features,null);
    assert.deepEqual(errors,[]);
    console.log(JSON.stringify({frames:n,layouts,poses:[...poses],shakes,errors}));
  } finally {await browser.close()}
}
verify().catch(e=>{console.error(e);process.exitCode=1});
