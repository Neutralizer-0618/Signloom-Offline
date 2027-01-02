// Concrete conversation checks. This is a hand-picked scenario set, not a frequency ranking.
const fs=require('node:fs');
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
const {open,read,browserArgs}=require('./player-test.cjs');
const rows=JSON.parse(read('Library.json'));
const ids=[0,1,2,4,8,16,19,21,24,27].map(x=>'sample.'+x).concat(
  [16,18,22,23,24,30,54,68,74,80,88,90,102,110,116,128,136,152,168,178].map(x=>'turn.'+x));
const scenarios=ids.map(id=>rows.find(x=>x.id===id));
const extra=['我中午想吃汉堡','明天中午我想吃汉堡，晚上我想吃咖喱猪排饭','咖喱猪排饭','Hello, my name is Alex.','Gate B12 at 4:30?'];
(async()=>{
 const browser=await chromium.launch(browserArgs);
 try {
   assert.ok(scenarios.length===30&&scenarios.every(Boolean));
   const {run,errors}=await open(browser);
   const checks=[],extras=[];
   const examine=async(lang,query,english)=>{
     const m=await run('study',{query,lang,english,whole:true,autoplay:false,camera:'view'});
     const parts=m.tokens.map(t=>t.id);
     assert.equal(m.lang,lang);
     assert.equal(m.english,english);
     assert.ok(parts.filter(Boolean).every(id=>id.startsWith('cn:')===(lang==='csl')));
     const result={lang,query,ids:parts,unknown:m.tokens.filter(t=>!t.id).map(t=>t.label),spelling:parts.some(id=>id.includes('@')),
       whole:m.whole,available:m.available,cue:m.cue?.kind??'unavailable'};
     if (result.unknown.length) assert.ok(!m.whole && !m.canPlayAll);
     if(m.available) {
       assert.ok(m.steps.length===3);
       const target=parts.findLastIndex(Boolean);
       await run('word',{index:target});
       const end=await run('part',{index:2});
       assert.ok(end.tokens[target].selected && end.steps[2].selected);
       for(const id of ['face','pair']) assert.equal((await run('press',{id})).camera,id);
       if(m.canPlayAll){
         const first=await run('press',{id:'single'});
         assert.ok(!first.whole);
         const back=await run('press',{id:'sentence'});
         assert.ok(back.whole);
       }
       await run('pause');
     }
     return result;
   };
   for(const lang of ['asl','csl']) {
     for(const item of scenarios) {
       const zh=await examine(lang,item.zh,false),en=await examine(lang,item.en,true);
       assert.ok(zh.available && !zh.unknown.length && en.available && !en.unknown.length,item.id);
       assert.deepEqual(zh.ids,en.ids,item.id);
       assert.equal(zh.cue,en.cue,item.id);
       checks.push({id:item.id,lang,zh:item.zh,en:item.en,spelling:zh.spelling,signs:zh.ids,zhCue:zh.cue,enCue:en.cue});
     }
     for(const phrase of extra) extras.push(await examine(lang,phrase,/[A-Z]/u.test(phrase)));
     console.log(lang,'30 in both languages, direct or composed without fingerspelling',checks.filter(r=>r.lang===lang&&!r.spelling).length);
   }
   assert.deepEqual(errors,[]);
   fs.writeFileSync('.qa/everyday.json',JSON.stringify({checks,extras},null,2));
   console.log('OK',checks.length*2,'course lookups and',extras.length,'open text cases');
 } finally {await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
