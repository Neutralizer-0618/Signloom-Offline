// Offline player integration. Test data are original practice prompts, not a frequency corpus.
const {open,browserArgs,read}=require('./player-test.cjs');
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const words=JSON.parse(read('Words.json'));
fs.mkdirSync('.qa',{recursive:true});
const evidence=name=>JSON.parse(fs.readFileSync('Docs/Evidence/'+name+'.json','utf8'));
(async()=>{
  const browser=await chromium.launch(browserArgs);
  try {
    const {run,page,errors}=await open(browser);
    const all=[];
    for(const name of ['DailyCases','BoundaryCases','NewCases','FreshCases']) {
      const prompts=evidence(name);
      for(const lang of ['asl','csl']) {
        const plans=await page.evaluate(async ([prompts,lang])=>{
          const api=window.signloomNative;
          const plans=[];
          for(let i=0;i<prompts.length;i++)for(let column=0;column<2;column++){
            const query=prompts[i][column];
            api.perform('study',{query,lang,english:!!column,whole:true,autoplay:false,serial:i+10});
            const s=api.snapshot(),ids=s.tokens.map(t=>t.id);
            if(s.query!==query||s.lang!==lang||s.english!==!!column||
              ids.some(id=>id&&id.startsWith('cn:')!==(lang==='csl')))throw Error(query);
            const type=!s.available||ids.some(x=>!x)||!ids.length?'gap':
              ids.some(k=>k.includes('@'))?'spelling':'signs';
            if(type!=='gap'&&ids.length>1&&!s.whole)throw Error('Cannot play '+query);
            plans.push({index:i,ui:column?'en':'zh',lang,query,type,ids,whole:s.whole,cue:s.cue?.kind});
          }
          return plans;
        },[prompts,lang]);
        for(const ui of ['zh','en']){
          const subset=plans.filter(x=>x.ui===ui);
          const count=type=>subset.filter(x=>x.type===type).length;
          console.log(name,lang,ui,subset.length,count('signs'),count('spelling'),count('gap'));
        }
        if(name==='BoundaryCases')for(const row of plans){
          const p=row.ids.map(k=>k.replace(/^cn:/,'')).join(' ');
          const golden=['me hope rain stop','me hope rain continue','me not hope tomorrow rain',
            'me hope tomorrow not rain','rain stop','rain continue'];
          if(row.index<golden.length)assert.equal(p,golden[row.index],row.query);
          if([6,7,8,9,10].includes(row.index))assert.ok(/not|dontUnderstand/.test(p),row.query);
          if(row.index===11)assert.ok(p.endsWith('@M @A @Y'),row.query);
          if(row.index===12)assert.ok(p.includes('@A @P @P @L @E'),row.query);
        }
        all.push(...plans.map(x=>({name,...x})));
      }
    }
    fs.writeFileSync('.qa/usage.json',JSON.stringify(all));
    assert.equal(all.length,892);
    assert.deepEqual(all.filter(r=>r.type==='gap').map(r=>r.query),[]);
    const baseline=evidence('LessonChecks');
    for(const [i,entry] of all.entries()){
      const prior=baseline.cases[i];
      assert.equal(entry.query,prior.query);
      assert.deepEqual(entry.ids,prior.ids,entry.query+' '+entry.lang);
    }
    const problems=[];
    let lookups=0;
    for(const item of words.filter(x=>x.plan||x.signID)){
      for(const lang of item.language?[item.language]:['asl','csl']){
        for(const query of [item.zh,item.en,...(item.plan?item.aliases:[])]){
          const s=await run('study',{query,lang,whole:true,autoplay:false});
          const ids=s.tokens.map(t=>t.id);
          const target=item.plan?.[lang]||[item.signID];
          if(!s.available||ids.join(' ')!==target.join(' '))problems.push({query,lang,target,ids});
          lookups++;
        }
      }
    }
    console.log('Free inputs',lookups,'mismatches',problems.length,problems.slice(0,3));
    fs.writeFileSync('.qa/smart-mismatch.json',JSON.stringify(problems));
    let checks=0;
    for (const lang of ['asl','csl']){
      const spellings=words.filter(x=>x.shelf==='vocabulary'&&(!x.language||x.language===lang));
      const fail=await page.evaluate(([list,lang])=>{
        const api=window.signloomNative,errors=[];
        for(const item of list) {
          api.perform('study',{entry:item.id,query:item.en,lang,whole:true,autoplay:false});
          const m=api.snapshot();
          if(!m.available || !m.spellingNote || !m.tokens.length ||
            !m.tokens.every(t=>t.id.startsWith(lang==='asl'?'@':'cn:@')) ||
            (m.tokens.length>1&&!m.whole))errors.push(item.id);
        }
        return errors;
      },[spellings,lang]);
      checks+=spellings.length;
      console.log('spelling',lang,spellings.length,fail.length,fail.slice(0,4));
      assert.equal(fail.length,0);
    }
    assert.deepEqual(errors,[]);
    assert.equal(problems.length,0);
    console.log('Passed',checks,'dictionary selections,',lookups,'direct and phrase lookups');
  } finally {await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
