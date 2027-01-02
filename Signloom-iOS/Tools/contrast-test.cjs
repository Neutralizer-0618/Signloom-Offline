// Validate the actual signs, not just the text or the number of candidates.
const {open,browserArgs,read}=require('./player-test.cjs');
const fs=require('node:fs');
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
(async()=>{
 const browser=await chromium.launch(browserArgs);
 try {
   const {page,errors,run}=await open(browser);
   const base=JSON.parse(read('Library.json')).filter(x=>['face.0','face.1'].includes(x.id));
   const cards=base.concat(JSON.parse(read('Contrasts.json')));
   const sets=[];
   for(let i=0;i<cards.length;i+=2) sets.push(cards.slice(i,i+2));
   let failed=0;
   const proof=[];
   for(const [a,b] of sets) {
     assert.equal(a.language,b.language);
     for(const lang of a.language?[a.language]:['asl','csl']) {
       const shots=[];
       for (const ui of ['zh','en']) {
         await run('setup',{lang,english:ui==='en'});
         for (const entry of [a,b]) {
           const initial=await run('study',{lang,english:ui==='en',whole:true,autoplay:false,camera:'face',query:entry[ui]});
           const ids=initial.tokens.map(t=>t.id);
           await run('word',{index:ids.length-1});
           const data=await run('part',{index:1});
           const fraction=await page.evaluate(()=>Number(document.getElementById('seek').value));
           shots.push({ui,signs:ids.join(' '),ok:data.available&&data.whole&&data.camera==='face'&&ids.every(id=>id&&!id.includes('@')&&(id.startsWith('cn:')===(lang==='csl')))&&ids.length>=2&&data.tokens.at(-1).selected,
             pose:data.cue?.pose,kind:data.cue?.kind,start:data.cue?.first,last:data.cue?.last,fraction});
         }
       }
       const {signs,fraction}=shots[0];
       const verified=shots.every((v,i)=>v.ok&&v.signs===signs&&v.fraction===fraction&&
         (i%2===0 ? v.pose==='still' : v.pose==='raise' && v.kind===(lang==='asl'?'raise':'cslYes') &&
         v.last===signs.split(' ').length-1 && v.start===(lang==='asl'?v.last:0)));
       proof.push({id:a.id,zh:a.zh,lang,verified,shots});
       if(!verified) {
         failed++; console.error(a.id,lang,shots.map(s=>s.signs+' / '+s.pose+' ['+s.start+','+s.last+'] '+s.ok).join(' | '));
       } else console.log(a.id,lang,signs,shots[1].start,shots[1].last);
     }
   }
   console.log({pairs:sets.length,comparisons:proof.length,variants:proof.length*4,failed});
   fs.writeFileSync('.qa/contrasts.json',JSON.stringify(proof,null,2));
   assert.deepEqual(errors,[]);
   assert.equal(failed,0);
 } finally {await browser.close()}
})().catch(e=>{ console.error(e);process.exitCode=1 });
