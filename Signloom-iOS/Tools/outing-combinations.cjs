// Independent expectations for generated prompts. Verify provenance, order
// and polarity. These are grammar checks, not a corpus or an accuracy score.
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const dir=path.join(__dirname,'../Signloom/Engine');
global.window={};require(path.join(dir,'SentencePlan.js'));
const shelf=new Set(['Library','Words'].flatMap(k=>JSON.parse(fs.readFileSync(path.join(dir,k+'.json')))).map(x=>x.signID));
let tried=0;const failures=[];
function test(input,lang,ids,kind,choice){
  window.signloomSense=choice;
  const plan=window.signloomSentence(input,lang);
  const want=lang==='csl'?ids.replace(/\bwhen\b/g,'what time').replace(/\bmeet\b/g,'meetOnce').replace(/\bfree\b/g,'have time').split(' ').map(id=>'cn:'+id):ids.split(' ');
  tried++;
  if(plan?.ids.join(' ')!==want.join(' ')||plan?.kind!==kind||!plan?.ids.every(id=>shelf.has(id))||plan?.roles.length!==want.length)
    failures.push({input,lang,choice,kind,want,actual:plan});
}
for(const lang of ['asl','csl']){
  for(const who of ['咱俩','咱们','我们','我們'])for(const time of ['什么时候','哪个时间','幾時','啥时候','哪天'])
    for(const action of ['玩','转转','转一转','兜一圈','逛一逛','晃一晃','溜达溜达','走一走']){
      const phrase=who+time+'能一块儿出去'+action+'？';
      test(phrase,lang,'we can together go when','wh');
      test(phrase,lang,'we can together go walk when','wh','walk');
    }
  for(const day of ['saturday','sunday','thursday','tuesday','monday','friday','wednesday']){
    for(const [q,w,k] of [
      ['When can we hang out on ','we can meet when','wh'],
      ['Can we go out together on ','we can together go','polar'],
      ['Are you free to meet up on ','you free meet','polar'],
      ['Do you want to hang out with me on ','you want me together meet','polar'],
      ['I cannot go out with friends on ','me not can friend together go','negative'],
      ["I don't want to hang out on ",'me not want meet','negative']
    ])test(q+day+(k==='negative'?'.':'?'),lang,day+' '+w,k);
  }
  for(const [q,who] of [['我','me'],['他','third'],['你','you'],['她','third']]){
    for(const [modal,expected] of [['不想','not want'],['没空','not free'],['不能','not can']]){
      for(const [v,signs] of [['出门走走','go walk'],['出来散步','go walk'],['见面','meet'],['跟朋友出去玩','friend together go']]){
        test(q+'明天'+modal+v+'。',lang,'tomorrow '+who+' '+expected+' '+signs,'negative');
      }
    }
  }
  for(const input of ['你把杯子转一转','出去上班','我不知道什么时候可以出去','我不确定要不要去','我在想要不要跟他出去','我什么时候可以出去买菜','这周末要不要出去看医生','可以出去拿个快递吗','出去玩具店买书','我们不是想出去玩','你要不要一起玩游戏','我想出去逛逛还是留在家里？','我不希望你出去玩','When can we hang out the laundry?','We need to go outside the building','Can I go out to work?','Do not hang out my clothes.','No sé cuándo podemos salir.']){
    tried++;
    if(window.signloomSentence(input,lang)?.outing)failures.push({input,lang,reason:'inappropriate social rewrite'});
  }
}
console.log(JSON.stringify({tried,failed:failures.length,examples:failures.slice(0,2)}));
assert.equal(failures.length,0);

