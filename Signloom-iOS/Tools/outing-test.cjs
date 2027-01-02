// End-to-end semantic distinctions. Use the packaged 3D player with networking disabled.
const {open,browserArgs,read}=require('./player-test.cjs');
const {chromium}=require('playwright'),fs=require('node:fs'),assert=require('node:assert/strict');
const prompts=JSON.parse(fs.readFileSync('Docs/Evidence/OutingPrompts.json'));
const pack=JSON.parse(read('Words.json')).filter(r=>r.id.startsWith('practice.outing-'));
const exact=[
 ['什么时候可以出去转一转','we can together go when','social','wh'],
 ['我想要说或者想打出来什么时候可以出去转一转','we can together go when','social','wh'],
 ['什么时候可以出去转一转','can go walk when','walk','wh','walk'],
 ['什么时候能跟朋友一起出去玩？','me can friend together go when','social','wh'],
 ['我想跟朋友出去一起 hang out','me want friend together go','social','plain'],
 ['我想跟朋友出去一起 hang out','me want friend together meet','meet','plain','meet'],
 ['When can we hang out?','we can meet when','meet','wh'],
 ['我们什么时候可以一起出去转一转？','we can together go walk when','walk','wh','walk'],
 ['什麼時候可以出去轉一轉呀？','we can together go when','social','wh'],
 ['¿Cuándo podemos salir juntos?','we can together go when','social','wh'],
 ['我不想跟你出去玩。','me not want you together go','social','negative'],
 ['我不能跟你出去转转','me not can you together go','social','negative'],
 ['我想出去散步','me want go walk','walk','plain'],
 ['我们能不能一起出去玩','we can together go','social','polar'],
 ['我希望你可以不停地下来','me hope you can descend come continue',null,'wish'],
 ['你啥时候有空一起出去玩','you free together go when','social','wh'],
 ['你哪天可以和朋友一起出去逛逛','you can friend together go when','social','wh'],
 ['咱俩周末出去走走吧','weekend we together go','social','time'],
 ['我想喝水','me want drink water',null,'plain']
];
(async()=>{
 const browser=await chromium.launch(browserArgs);
 try{
 const {page,errors}=await open(browser,376,384);
 const result=await page.evaluate(({prompts,pack,exact})=>{
   const api=window.signloomNative,issues=[],cases=[];
   let seq=0;
   function play(q,lang,outingSense='',entry=''){
     const serial=++seq;
     api.perform('study',{lang,serial,query:q,entry,outingSense,whole:true,autoplay:false});
     const f=api.snapshot(),raw=f.tokens.map(t=>t.id);
     const ids=raw.map(i=>i.replace(/^cn:/,''));
     const g=f.grammar;
     if(!f.available||f.serial!==seq||f.query!==q||raw.some(i=>!i||i.startsWith('cn:')!==(lang==='csl'))||ids.length>1&&!f.whole)
       issues.push({q,lang,ids,reason:'timeline'});
     const data={q,lang,ids,kind:g?.kind,meaning:g?.outing,choices:g?.choices,cue:f.cue?.kind,loops:f.loops.length};
     return data;
   }
   for(const lang of ['asl','csl']){
     const cn=lang==='csl',wh=cn?'cslWh':'wh';
     for(const {q,expected} of prompts){
       const f=play(q,lang),{ids,kind,meaning,cue}=f;
       const isWhen=expected.startsWith('when');
       if(isWhen&&!(kind==='wh'&&meaning&&ids.at(-1)===(cn?'time':'when')&&cue===wh&&!f.loops))issues.push({...f,reason:'when'});
       if(expected==='whenTogether'&&!ids.some(i=>['we','together','meet','meetOnce'].includes(i)))issues.push({...f,reason:'company'});
       if(expected==='invite'&&(!meaning||kind==='wh'||ids.some(i=>i==='not'||i==='party'||i==='playGame'||i==='digit1')))issues.push({...f,reason:'invitation'});
       if(expected==='other'&&meaning&&(kind==='polar'||kind==='wh'))issues.push({...f,reason:'false invitation'});
       if(expected==='other'&&/不想|没空|别约|can't|No puedo/.test(q)&&!ids.includes('not'))issues.push({...f,reason:'refusal lost'});
       if(/想不想/.test(q)&&(kind!=='polar'||ids.includes('not')))issues.push({...f,reason:'question read as refusal'});
       if(/转一转/.test(q)&&ids.includes('digit1'))issues.push({...f,reason:'number in reduplication'});
       cases.push({...f,expected});
     }
     for(const [q,words,meaning,kind,override] of exact){
       const f=play(q,lang,override);
       const target=cn?words.replace(/\bwhen$/,'what time').replace(/\bmeet\b/,'meetOnce').replace(/\bfree\b/,'have time'):words;
       if(f.ids.join(' ')!==target||f.kind!==kind||(f.meaning||null)!==meaning||f.loops||(kind==='wh'&&f.cue!==wh))issues.push({...f,target,reason:'meaning'});
     }
     for(const lesson of pack)for(const q of [lesson.zh,lesson.en]){
       for(const entry of ['',lesson.id]){
         const f=play(q,lang,'',entry);
         if(!f.meaning||f.ids.join()!==lesson.plan[lang].map(k=>k.replace(/^cn:/,'')).join()||f.loops)issues.push({...f,entry,reason:'library'});
       }
     }
   }
   return {requests:seq,cases,issues};
 },{prompts,pack,exact});
 result.errors=errors;
 fs.writeFileSync('.qa/outings.json',JSON.stringify(result,null,2)+'\n');
 console.log({requests:result.requests,issues:result.issues.length,errors:errors.length});
 for(const item of result.issues.slice(0,15))console.log(JSON.stringify(item).slice(0,250));
 assert.equal(errors.length+result.issues.length,0);
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})

