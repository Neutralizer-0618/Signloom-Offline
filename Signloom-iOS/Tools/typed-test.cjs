// Check the exact text submitted by the learner, separately from a preselected item.
const {open,browserArgs,read}=require('./player-test.cjs');
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
const fs=require('node:fs');
(async()=>{
 const browser=await chromium.launch(browserArgs);
 try{
  const {page,errors}=await open(browser);
  const pack=JSON.parse(read('Words.json')).filter(r=>r.id.startsWith('practice.daily-'));
  const fresh=Object.keys(JSON.parse(read('EverydayTerms.json')));
  const out=await page.evaluate(([pack,fresh])=>{
    const api=window.signloomNative, result={typed:0,selected:0,freeText:0,controls:0,errors:[]};
    let serial=1000;
    for(const lang of ['asl','csl']){
      const prefix=lang==='csl'?'cn:':'';
      function test(query,entry='',expected=null,english=false){
        api.perform('study',{query,entry,lang,english,serial:++serial,whole:true,autoplay:false});
        const m=api.snapshot();
        const ids=m.tokens.map(x=>x.id);
        if(m.serial!==serial||!m.available||m.lang!==lang||m.query!==query||!ids.length||
          ids.some(id=>!id||id.startsWith('cn:')!==!!prefix)||
          ids.length>1&&!m.whole||/暂无动作|No demo for/.test(m.notes)||
          expected&&expected.join(' ')!==ids.join(' '))result.errors.push({query,entry,lang,expected,ids});
      }
      for(const lesson of pack){
        for(const [english,query] of [[false,lesson.zh],[true,lesson.en]]){
          test(query,'',lesson.plan[lang],english); result.typed++;
          test(query,lesson.id,lesson.plan[lang],english); result.selected++;
        }
      }
      for(const [n,term] of fresh.entries()){
        const query=['请问，'+term+'呢？','我想知道'+term+'的意思。','明天，'+term+'可以吗？','你知道'+term+'吗？'][n%4];
        test(query);result.freeText++;
      }
      for(const [q,words] of [
        ['希望可以不停地下','hope can descend continue'],
        ['先别走，等我一下。','first not walk wait me'],
        ['我希望你可以不停地下来','me hope you can descend come continue'],
        ['我希望雨可以不停地下来','me hope can rain continue'],
        ['我希望雨不停的下','me hope rain continue'],
        ['我希望雨停下来','me hope rain stop'],
        ['不停地','continue'],['下','descend'],['明天15:30','tomorrow time digit1 digit5 digit3 digit0'],
        ['明天一点半','tomorrow time digit1 digit3 digit0'],
        ['我 希望 你 可以 不停 地 下来','me hope you can descend come continue']
      ]){
        test(q,'',words.split(' ').map(s=>prefix+s));result.controls++;
      }
      for(const q of ['龘齉𠮷','Café ¿qué tal?','Xiao_Lin','我想喝🧋','小林想吃麻辣烫','我在等你下来','我希望你可以不停地下来，给我带一盒杨梅','我想喝水']){
         test(q);result.freeText++;
      }
    }
    return result;
  },[pack,fresh]);
  out.pageErrors=errors;
  fs.writeFileSync('.qa/typed.json',JSON.stringify(out,null,2));
  console.log(JSON.stringify(out).slice(0,580));
  assert.deepEqual(errors,[]);assert.equal(out.errors.length,0);
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
