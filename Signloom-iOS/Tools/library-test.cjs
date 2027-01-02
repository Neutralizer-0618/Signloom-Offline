// End-to-end checks use the actual in-bundle player, including the site's planner.
const {open,browserArgs,read}=require('./player-test.cjs');
const fs = require('node:fs');
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
(async function(){
 const browser=await chromium.launch(browserArgs);
 const entries=JSON.parse(read('Library.json')).concat(JSON.parse(read('Contrasts.json')));
 const stats={plans:0,bySection:{},failures:[],spellingMismatch:[],translationMismatch:[],cueMismatch:[],
              repeatedSignChecks:{asl:0,csl:0},keptSeparate:[],mergedChecks:{asl:0,csl:0},errors:[]};
 const proof={asl:{},csl:{}};
 const aliases={asl:{},csl:{}};
 try {
   const {page,errors,run}=await open(browser);
   for(const lang of ['asl','csl']) {
     const list = entries.filter(x=>!x.language||x.language===lang);
     let first=[];
     for(const ui of ['zh','en']) {
        await run('setup',{lang,english:ui==='en'});
        const direct=new Map();
        for(let start=0;start<list.length;start+=45){
          const items=list.slice(start,start+45);
          const plans=await page.evaluate(({items,lang,ui})=>items.map(x=>{
            const bridge=window.signloomNative;
            const request={lang,query:x[ui],sign:x.signID,english:ui==='en',autoplay:false,whole:true};
            bridge.perform('study',request);
            const d=bridge.snapshot();
            const ids=d.tokens.map(t=>t.id);
            return {ok:d.available&&ids.length>0&&ids.every(Boolean)&&d.lang===lang&&d.english===(ui==='en')&&d.steps.length===3&&d.steps.every(a=>a.title&&a.note)&&d.word,
             ids,kind:[d.cue?.kind,d.cue?.first,d.cue?.last].join('/'),whole:d.whole,partial:ids.includes(''),spelling:ids.some(v=>v.includes('@')),
             onOtherTrack:ids.some(v=>v && (v.startsWith('cn:')!==(lang==='csl'))),step:document.querySelector('#seek').value,playing:document.querySelector('#play use').getAttribute('href')!=='#i-play'};
          }),{items,lang,ui});
          plans.forEach(({ids,ok,kind,whole,partial,spelling,onOtherTrack,step,playing},i)=>{
            const x=items[i],k=x.id+' / '+lang+' / '+ui;
            const spellExpected=['spelled','mixed','letter'].includes(x[lang]);
            // Search combines only these unambiguous one-sign lessons. Prove the
            // generated gesture and non-manual cue match the dictionary in both UIs.
            const key=JSON.stringify([x.zh,x.en.toLowerCase()]);
            if(x[lang]==='direct' && ['sign','sample','menu','daily'].includes(x.shelf)){
              const equivalent=direct.get(key);
              if(equivalent) {
                stats.repeatedSignChecks[lang]++;
                if(equivalent.ids.length===1&&ids.length===1&&equivalent.ids[0]===ids[0]&&equivalent.kind===kind
                    && equivalent.source.startsWith('sign.') && !x.signID){
                  (proof[lang][x.id]??=[]).push(equivalent.source);
                }else stats.keptSeparate.push({k,key,equivalent,ids,kind});
              }else direct.set(key,{ids,kind,source:x.id});
            }
            stats.plans++;
            stats.bySection[x.shelf]=(stats.bySection[x.shelf]||0)+1;
            if(!ok || onOtherTrack || partial || ids.length>1&&!whole || playing || Number(step)!==0 || (x.signID && (ids.length!==1||ids[0]!==x.signID)))stats.failures.push({k,ids,ok,kind,whole,partial,onOtherTrack,step,playing});
            if(spellExpected!==spelling)stats.spellingMismatch.push({k,ids,spellExpected});
            if(ui==='en'&&!x.signID&&first[start+i].kind!==kind) stats.cueMismatch.push({key:x.id,lang,zh:x.zh,en:x.en,zhCue:first[start+i].kind,enCue:kind,ids});
            if(ui==='zh')first[start+i]={ids,kind};
            else if(!x.signID&&first[start+i].ids.join('+')!==ids.join('+'))stats.translationMismatch.push({k,zh:x.zh,en:x.en,zhIds:first[start+i].ids,enIds:ids});
          });
        }
        console.log(lang,ui,list.length,'validated');
     }
   }
   for(const lang of Object.keys(proof)){
     for(const [id,targets] of Object.entries(proof[lang])){
       if(targets.length===2&&targets[0]===targets[1])aliases[lang][id]=targets[0];
     }
     stats.mergedChecks[lang]=2*Object.keys(aliases[lang]).length;
   }
   stats.errors=errors;
   fs.mkdirSync('.qa',{recursive:true});
   fs.writeFileSync('.qa/plans.json',JSON.stringify(stats,null,2));
   const {plans,bySection,failures,spellingMismatch,translationMismatch}=stats;
   console.log(JSON.stringify({plans,bySection,errors:errors.length,failures:failures.length,spellingMismatch:spellingMismatch.length,translationMismatch:translationMismatch.length}));
   console.log('Bilingual cue differences',stats.cueMismatch.length);
   if(failures.length)console.log('first',failures[0]);
   console.log('Repeated one-sign lessons',stats.repeatedSignChecks,'matched',stats.mergedChecks,'kept apart',stats.keptSeparate.length);
   assert.equal(failures.length+errors.length+spellingMismatch.length+translationMismatch.length+stats.cueMismatch.length,0);
   // Only emit a proposal in the test directory. Product data is never rewritten by this test.
   fs.writeFileSync('.qa/SearchMap.json',JSON.stringify(aliases,null,2)+'\n');
   assert.deepEqual(stats.mergedChecks,{asl:292,csl:142});
   if(!process.argv.includes('--propose')) assert.deepEqual(JSON.parse(read('SearchMap.json')),aliases);
 } finally {await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
