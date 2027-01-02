// English contrasts in the offline ASL player. IDs check meaning selection,
// not the linguistic correctness of the individual sign animations.
const {open,browserArgs}=require('./player-test.cjs');
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
const letters=s=>[...s].map(c=>'@'+c).join(' ');
const reserve=letters('RESERVE'),flight=letters('FLIGHT');
const examples=[
  ['我想订一张桌子。','me want '+reserve+' digit1 table'],
  ['我想預訂一張餐桌','me want '+reserve+' digit1 table'],
  ['我不想订两张桌子。','me not want '+reserve+' digit2 table'],
  ['This is drinking water.','this water'],
  ['I am drinking water.','me drink water'],
  ["I'm drinking water now.",'now me drink water'],
  ["She's not drinking water.",'third not drink water'],
  ['Are you drinking water?','you drink water','raise'],
  ['I need drinking water.','me need water'],
  ['I am drinking tea.','me drink tea'],
  ['I want two glasses of water.','me want digit2 cup water'],
  ['I do not want two glasses of milk.','me not want digit2 cup milk'],
  ["I'd like three cups of coffee.",'me want digit3 cup coffee'],
  ['I wear glasses.','me wear glasses'],
  ['I want to book a table.','me want '+reserve+' table','partial'],
  ['I want to book a flight.','me want '+reserve+' '+flight,'partial'],
  ["Don't book a flight.",'not '+reserve+' '+flight,'partial'],
  ['Please book a room.','please '+reserve+' room'],
  ['I read a book.','me read book'],
  ['I like you.','me like you'],
  ['I am like you.','me same you'],
  ["I'm not like you.",'me not same you'],
  ['I am similar to you.','me same you'],
  ['Are you like me?','you same me','raise'],
  ['You gave me a book.','you giveMe book'],
  ['You give me a book.','you giveMe book'],
  ['I gave you a book.','me give book'],
  ['She gives me a book.','third giveMe book'],
  ['You gave me a hand.','you help me'],
];
(async()=>{
  const browser=await chromium.launch(browserArgs);
  try{
    const {page,run,errors}=await open(browser);
    let serial=0;
    const ids=state=>state.tokens.map(t=>t.id).join(' ');
    for(const [query,expected,cue] of examples){
      const state=await run('study',{query,lang:'asl',english:true,whole:true,autoplay:false,serial:++serial});
      assert.equal(state.query,query);
      assert.ok(state.available && state.whole,query);
      assert.equal(ids(state),expected,query);
      if(cue)assert.equal(state.cue?.kind,cue,query);
      if(expected.includes(flight)){
        assert.deepEqual(state.loops.map(l=>l.label),['RESERVE','FLIGHT'],query);
        for(const {label,start} of state.loops){
          assert.equal(state.tokens.slice(start,start+label.length).map(t=>t.id).join(' '),letters(label),query);
        }
      }
      if(query==='I am drinking water.'){
        assert.ok(state.changes.length);
        assert.equal(ids(await run('literal')),'me water');
        assert.equal(ids(await run('literal')),expected);
      }
    }
    for(const [query, expected] of [
      ['真希望雨能一直下啊','hope can rain continue'],
      ['真希望雨能一直下呀！','hope can rain continue'],
      ['我真希望这场雨能一直下啊','me hope can rain continue'],
      ['真希望雨能一直下啊！明天再见。','hope can rain continue tomorrow goodbye'],
      ['我真不希望雨一直下啊','me not hope rain continue'],
      ['我希望你可以不停地下来','me hope you can descend come continue']
    ]) {
      const m=await run('study',{query,lang:'asl',english:true,whole:true,autoplay:false,serial:++serial});
      assert.equal(ids(m),expected,query);
      assert.deepEqual(m.rescue,[]);
      assert.equal(m.loops.length,0);
    }
    const name=await run('study',{query:'小林想吃麻辣烫',lang:'asl',whole:true,autoplay:true,serial:++serial});
    assert.ok(name.rescue.some(item=>item.mode==='pinyin'&&item.source==='小林'));
    assert.equal(await page.evaluate(()=>[...window.events].reverse().find(e=>e.event==='time').data.playing),false);
    assert.deepEqual(errors,[]);
    console.log('Passed',examples.length,'ASL meaning checks, spelling intervals and original lookup');
  }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1});
