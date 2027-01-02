// Topic, scope, polarity, and bounded unknown words in the shipping offline player.
const {open,browserArgs,read}=require('./player-test.cjs');
const {chromium}=require('playwright'), fs=require('node:fs'),assert=require('node:assert/strict');
const challenge=JSON.parse(fs.readFileSync('Docs/Evidence/CoffeePrompts.json'));
const lessons=JSON.parse(read('Words.json')).filter(r=>r.id.startsWith('practice.coffee-'));
const prompt="let's grab a coffee in the afternoon to talk about what happened recently.";
(async()=>{
 const browser=await chromium.launch(browserArgs);
 try {
  const {page,errors}=await open(browser,364,360);
  const summary=await page.evaluate(({challenge,lessons,prompt})=>{
    const api=window.signloomNative, problems=[],cases=[],extra=[],exact=[];
    let serial=0;
    function play(query,lang,entry=''){
      api.perform('study',{query,serial:++serial,lang,entry,whole:true,autoplay:false});
      const data=api.snapshot(),tokens=data.tokens.map(t=>t.id),ids=tokens.map(id=>id.replace(/^cn:/,''));
      const spelling=ids.some(id=>id.includes('@'));
      const row={query,lang,ids,spelling,cue:data.cue?.kind,kind:data.grammar?.kind,meaning:data.grammar?.outing};
      if(data.query!==query||!data.available||data.serial!==serial||!ids.length||tokens.some(id=>!id||id.startsWith('cn:')!==(lang==='csl'))||
        ids.length>1&&!data.whole)problems.push({reason:'timeline',...row});
      return row;
    }
    for(const lang of ['asl','csl']){
      const cn=lang==='csl';
      for(const {q,expected} of challenge){
        const row=play(q,lang);
        const {ids,spelling,meaning}=row;
        const drinks=ids.includes('coffee')&&ids.includes('drink');
        const topic=ids.includes('recent')||ids.includes('yesterday')||ids.includes('today')&&ids.includes('morning');
        const matches=expected==='other'?(!meaning||row.kind==='negative')&&!ids.includes('together'):
          expected==='meal'?ids.includes('eat'):drinks&&(expected==='coffee'||ids.includes('chat')&&topic);
        cases.push({...row,expected,matches});
        if(expected==='other'&&!matches)problems.push({reason:'false invitation',...row});
      }
      for(const [q,words,kind] of [
        [prompt,'afternoon we together drink coffee chat recent event','time'],
        ["In the afternoon, let’s talk about what happened recently over coffee.",'afternoon we together drink coffee chat recent event','time'],
        ["Let's grab some coffee tomorrow and chat about what happened yesterday.",'tomorrow we together drink coffee chat yesterday event','time'],
        ["Let's get a coffee on Friday and talk about what happened on Monday.",'friday we together drink coffee chat monday event','time'],
        ["When can we grab a coffee and catch up?",'we can together drink coffee chat recent when','wh'],
        ["Wanna grab lunch and talk about work?",'you want together noon eat chat work','polar'],
        ["Let's not get coffee today.",'today we not drink coffee','negative'],
        ["I can't grab a coffee tomorrow.",'tomorrow me not can drink coffee','negative'],
        ["¿Quieres tomar un café y hablar de lo que pasó recientemente?",'you want together drink coffee chat recent event','polar'],
        ["要不要喝杯咖啡聊聊近况？",'we want together drink coffee chat recent','polar'],
        ["下午一起喝杯咖啡，聊聊最近發生的事吧。",'afternoon we together drink coffee chat recent event','time']
      ]){
        const row=play(q,lang);
        const expected=words.replace('event',cn?'':'happen').replace('when',cn?'what time':'when').trim();
        const cue=row.cue||'';
        if(row.ids.join(' ')!==expected||row.kind!==kind||((kind==='wh')!==['wh','cslWh'].includes(cue))||
          kind==='polar'&&cue!==(cn?'checkCSL':'raise'))problems.push({reason:'intent or face',expected,...row});
        if(q===prompt) {
          const m=api.snapshot(),phrases=m.grammar?.phrases||[];
          if(phrases.map(p=>p.start).join()!=='0,1,5'||phrases.map(p=>p.end).join()!=='1,5,'+row.ids.length||m.loops.length||m.rescue.length)
            problems.push({reason:'spans',...row});
          for(const p of phrases) {
            api.perform('word',{index:p.start});
            if(!api.snapshot().tokens[p.start]?.selected)problems.push({reason:'jump',p});
          }
          row.phrases=phrases;
        }
        exact.push(row);
      }
      for(const q of ["Let's grab Joe and talk about what happened recently.","How about Joe?","Grab my keys.","Grab the coffee mug.","Could you grab me some coffee?","We have coffee.","Let's catch up on work.","I have coffee with me.","Algo y hablar sobre el trabajo","Can you grab my phone?","Let's grab coffee beans tomorrow.","Let's get a coffee machine.","Don't grab coffee.","Catch up with the bus."]){
        const row=play(q,lang);
        if(row.meaning||row.ids.includes('together'))problems.push({reason:'overreach',...row});
        extra.push(row);
      }
      for(const q of ["Let's grab coffee and plan the trip to Kyoto.","Let's grab a bite and meet Zephyr.","Let's meet for coffee and talk about astrophysics."]){
        const row=play(q,lang);
        if(!row.spelling||!row.ids.some(k=>k==='eat'||k==='drink')||row.ids.join(' ').includes('@G @R @A @B'))problems.push({reason:'partial',...row});
        extra.push(row);
      }
      for(const entry of lessons)for(const q of [entry.zh,entry.en,...entry.aliases]){
        const row=play(q,lang);
        if(row.ids.join()!==entry.plan[lang].map(w=>w.replace(/^cn:/,'')).join()||row.spelling||!api.snapshot().grammar?.phrases?.length)
          problems.push({reason:'lesson',...row});
        extra.push(row);
      }
    }
    const direct=play("What happened recently?",'asl');
    if(direct.ids.join(' ')!=='recent happen what'||direct.cue!=='wh')problems.push({reason:'wh',...direct});
    exact.push(direct);
    return {problems,cases,exact,extra};
  },{challenge,lessons,prompt});
  fs.writeFileSync('.qa/coffee.json',JSON.stringify(summary,null,2));
  const {problems,cases,exact,extra}=summary;
  console.log({challenge:cases.length,matched:cases.filter(c=>c.matches).length,exact:exact.length,extra:extra.length,problems:problems.length,errors:errors.length});
  console.log(JSON.stringify(problems.slice(0,4)));
  assert.equal(cases.length,104);
  assert.deepEqual(cases.filter(c=>!c.matches),[]);
  assert.deepEqual(errors,[]);
  assert.equal(problems.length,0);
 } finally {await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});

