// Requires Playwright and local Chrome only for authoring checks, never inside the app.
const {chromium}=require('playwright');
const fs=require('node:fs');
const path=require('node:path');
const {pathToFileURL}=require('node:url');
const assert=require('node:assert/strict');
const root=path.resolve(__dirname,'../Signloom/Engine');
const file=name=>path.join(root,name);
const read=name=>fs.readFileSync(file(name),'utf8');
const browserArgs={channel:'chrome',headless:true,args:['--enable-unsafe-swiftshader']};
async function open(browser,width=360,height=304) {
  const page=await browser.newPage({viewport:{width,height},deviceScaleFactor:1});
  const errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  page.on('request',r=>{if(/^(http|https):/.test(r.url()))errors.push('Remote asset: '+r.url())});
  await page.addInitScript(()=>{window.events=[];window.webkit={messageHandlers:{signloom:{postMessage:m=>{window.events.push(m);if(events.length>12)events.shift()}}}}});
  const recipe=JSON.parse(read('PracticeAdjustments.json'));
  let html=read('Signloom-Hands.html');
  assert.equal(require('node:crypto').createHash('sha256').update(html).digest('hex'),recipe.source);
  for (const {before,after} of recipe.replacements) {
    assert.equal(html.split(before).length,2,'Camera recipe must match exactly once');
    html=html.replace(before,()=>after);
  }
  fs.mkdirSync('.qa',{recursive:true});
  const native=path.resolve('.qa/Signloom-Native.html');
  fs.writeFileSync(native+'.'+process.pid,html);
  fs.renameSync(native+'.'+process.pid,native);
  await page.context().setOffline(true);
  await page.goto(pathToFileURL(native).href);
  await page.addStyleTag({content:read('Mobile.css')});
  await page.evaluate(read('SentencePlan.js'));
  await page.evaluate(read('SmartSearch.js'));
  await page.evaluate(([words,forms,phrases,catalog])=>window.installSignloomSearch(words,forms,phrases,catalog),
    [JSON.parse(read('Words.json')),JSON.parse(read('WordForms.json')),JSON.parse(read('PhraseForms.json')),JSON.parse(read('Library.json'))]);
  await page.evaluate(read('Continuity.js'));
  await page.evaluate(args=>window.installWordSupport(...args),
    ['Lexicon','EverydayTerms','Library','Words'].map(k=>JSON.parse(read(k+'.json'))));
  await page.evaluate(read('Avatar.js'));
  await page.evaluate(read('Bridge.js'));
  const run=(name,option={})=>page.evaluate(([n,o])=>{
    if (!window.signloomNative) throw new Error(JSON.stringify(events));
    window.signloomNative.perform(n,o);
    return window.signloomNative.snapshot();
  },[name,option]);
  return {page,errors,run};
}
module.exports={open,browserArgs,read};
async function smoke(){
 const browser=await chromium.launch(browserArgs);
 try {
   const {page,errors,run}=await open(browser);
   const f=(v)=>[v.query,v.tokens.map(x=>x.id),v.word,v.whole,v.camera,v.cue?.kind,v.cue?.pose,v.cue?.active,v.cue?.first];
   let m=await run('setup',{lang:'asl',english:false,speed:1,tone:0});
   console.log(f(m));console.log(await page.evaluate(()=>['hands','stage','fcPortrait','fcArt'].map(id=>{let n=document.getElementById(id);return [id,n.clientWidth,n.clientHeight]})));
   await page.screenshot({path:'.qa/embedded.png'});
   for(const lang of ['asl','csl']){
     for(const query of ['你想喝水吗？','你想喝水。','洗手间在哪里？','我不想喝水。','咖喱猪排饭','Hello, my name is Alex.','你这麽用啦天荒地老','🪷']){
       m=await run('study',{query,lang,autoplay:false});
       if(m.cue?.first>=0)m=await run('cue');
       console.log(f(m));
     }
     for(const sign of ['water','@A','digit7']){
       m=await run('study',{sign:(lang==='csl'?'cn:':'')+sign,lang,autoplay:false});
       console.log(f(m))
     }
   }
   assert.deepEqual(errors,[]);
   console.log('Smoke complete');
 } finally {await browser.close()}
}
if(require.main===module)smoke().catch(e=>{console.error(e);process.exitCode=1});
