// Generate cross-products independently of the grammar tables. These are
// bounded regression checks, not a language-proficiency or translation score.
const assert=require('node:assert/strict'), fs=require('node:fs'), path=require('node:path');
const root=path.join(__dirname,'../Signloom/Engine');
global.window={};require(path.join(root,'SentencePlan.js'));
const library=new Set(['Words','Library'].flatMap(k=>JSON.parse(fs.readFileSync(path.join(root,k+'.json')))).map(r=>r.signID));
let tried=0;const errors=[];
const heads=[["Let's",'we','plain'],['Would you like to','you want','polar'],['Wanna','you want','polar'],['When could we','we can','wh'],['How about we','we','polar']];
const meals=[['grab a coffee','drink coffee'],['go for coffee','drink coffee'],['get a cup of coffee','drink coffee'],['meet for coffee','drink coffee'],['grab a bite to eat','eat'],['have tea','drink tea'],['grab a latte','drink milk coffee'],['do lunch','noon eat'],['get some noodles','eat noodles']];
const topics=[['to talk about what happened recently','chat recent event'],["and talk about what's been going on lately",'chat recent event'],['and catch up','chat recent'],['so we can talk about what happened yesterday','chat yesterday event'],['to discuss work','chat work'],['and chat about what happened on Monday','chat monday event']];
const dates=[['in the afternoon','afternoon'],['this afternoon','today afternoon'],['tomorrow afternoon','tomorrow afternoon'],['on Friday','friday'],['on Saturday evening','saturday evening']];
for(const lang of ['asl','csl']) {
  const cn=lang==='csl';
  function verify(q,plan,kind) {
    const f=window.signloomSentence(q,lang);
    const ids=(cn?plan.replace('event','').replace('when','what time'):plan.replace('event','happen').replace('evening','night'))
      .trim().split(/\s+/).map(i=>(cn?'cn:':'')+i);
    tried++;
    if(f?.ids.join()!==ids.join()||f.kind!==kind||f.roles.length!==ids.length||
      !ids.every(i=>library.has(i))||!f.phrases?.length||f.phrases.at(-1).end!==ids.length||
      !f.phrases.every((p,i)=>p.start===(f.phrases[i-1]?.end??0)&&p.start<p.end&&p.zh&&p.en&&p.es&&p.source)) {
      errors.push({q,lang,ids,got:f?.ids,kind:f?.kind});
    }
  }
  for(const [head,who,type] of heads)for(const [item,object] of meals)for(const [conclusion,topic] of topics){
    const wh=type==='wh';
    for(const [time,key] of wh?[['','']]:dates)for(const front of wh?[false]:[true,false]){
      const q=[front?time+',':'',head,item,front?'':time,conclusion].filter(Boolean).join(' ')+(type==='plain'?'.':'?');
      const plan=[key,who,'together',object,topic,wh?'when':''].filter(Boolean).join(' ');
      verify(q,plan,type==='plain'?'time':type);
    }
  }
  for(const noun of ['mug','beans','machine','pot','table','filter','maker','grinder','grounds','shop','cup','order','stain','break','plant','sleeve','bag','lid']){
    for(const lead of ["Let's grab a",'Can you grab my','Grab the','Could you get the']){
      const q=lead+' coffee '+noun+' this afternoon.';
      tried++;
      if(window.signloomSentence(q,lang)?.phrases)errors.push({q,lang,reason:'compound noun'});
    }
  }
}
console.log(JSON.stringify({tried,failed:errors.length,examples:errors.slice(0,2)}));
assert.equal(errors.length,0);
