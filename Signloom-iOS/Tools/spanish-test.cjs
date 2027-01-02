// The English step track is the offline source for Spanish. Verify strings actually sent
// by the bundled player, not just the expected number of rows in the translation file.
const {open,browserArgs,read}=require('./player-test.cjs');
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
(async()=>{
  const rows=['Library','Contrasts','Words'].flatMap(k=>JSON.parse(read(k+'.json')));
  const es=JSON.parse(read('Spanish.json'));
  const lessons=rows.filter(r=>r.signID);
  assert.deepEqual(Object.keys(es.titles).sort(),rows.map(r=>r.id).sort());
  assert.ok(rows.every(r=>es.titles[r.id].trim()));
  const browser=await chromium.launch(browserArgs);
  try {
    const {page,errors}=await open(browser);
    const result=await page.evaluate(async({lessons,steps})=>{
      const api=window.signloomNative;
      const keys=new Set(),missed=[];
      let count=0;
      for (const row of lessons) {
        api.perform('study',{lang:row.language,sign:row.signID,english:true,autoplay:false});
        const state=api.snapshot();
        if(!state.available||state.steps.length!==3)missed.push({id:row.id,parts:state.steps.length});
        for(const part of state.steps)for(const value of [part.title,part.note]){
          count++; keys.add(value);
          if(!steps[value]?.trim())missed.push({id:row.id,value});
        }
      }
      return {unique:keys.size,count,missed};
    },{lessons,steps:es.steps});
    assert.deepEqual(result.missed,[]);
    assert.equal(result.count,lessons.length*6);
    assert.equal(result.unique,Object.keys(es.steps).length);
    assert.deepEqual(errors,[]);
    console.log(JSON.stringify({titles:rows.length,demonstrations:lessons.length,...result}));
  }finally{await browser.close()}
})().catch(error=>{console.error(error);process.exitCode=1});

