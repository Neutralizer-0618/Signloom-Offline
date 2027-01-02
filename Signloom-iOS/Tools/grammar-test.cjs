// Combinatorial slot and scope tests. Counts are generated checks, not recorded utterances.
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const core=path.join(__dirname,'../Signloom/Engine');
global.window={};
require(path.join(core,'SentencePlan.js'));
const dictionary=new Set(['Library','Words'].flatMap(file=>JSON.parse(fs.readFileSync(path.join(core,file+'.json')))).map(x=>x.signID));
let tested=0;
for(const lang of ['asl','csl']){
  const check=(sentences,expected,kind,roles)=>{
    for(const text of sentences){
      const plan=window.signloomSentence(text,lang);
      assert.ok(plan,text);
      assert.equal(plan.kind,kind,text);
      assert.deepEqual(plan.ids,expected.map(v=>lang==='asl'?v:'cn:'+v),text);
      assert.equal(plan.roles.length,plan.ids.length);
      if(roles)assert.deepEqual(plan.roles,roles,text);
      for(const id of plan.ids)assert.ok(dictionary.has(id),text+' missing '+id);
      tested++;
    }
  };
  check(['真希望雨能一直下啊','真希望雨能一直下啊！','好希望雨能一直下呀～','希望雨能一直下',
    '真希望这场雨能一直下下去哇','真希望這場雨能繼續下啊'],['hope','can','rain','continue'],'wish');
  check(['我真希望雨能一直下啊','我真的很希望雨能一直下呀'],['me','hope','can','rain','continue'],'wish');
  check(['我真希望雨别停啊','I really hope it keeps raining.'],['me','hope','rain','continue'],'wish');
  check(['真希望雪能一直下啊'],['hope','can','snow','continue'],'wish');
  check(['我真不希望雨一直下啊'],['me','not','hope','rain','continue'],'negative');
  check(['我真希望雨停下来啊'],['me','hope','rain','stop'],'wish');
  check(['真希望雨能一直下吗？'],['hope','can','rain','continue'],'polar');
  assert.equal(window.signloomSentence('真希望雨能一直下啊明天见',lang),undefined);
  tested++;
  check(['我希望雨可以不停地下来','我希望雨可以不停的下来','我希望雨可以不停地下來'],['me','hope','can','rain','continue'],'wish');
  check(['我希望妳可以不停地下來','我希望你可以不停滴下来'],['me','hope','you','can','descend','come','continue'],'wish');
  check(['我希望你可以不停地说','I hope you can keep speaking.'],['me','hope','you','can','speak','continue'],'wish');
  check(['我希望你能一直陪我','我希望你可以一直陪着我'],['me','hope','you','can','me','together','continue'],'wish');
  for(const [zh,time] of [['明天','tomorrow'],['今天','today'],['周末','weekend'],['周一','monday'],['周二','tuesday'],['周六','saturday'],['周日','sunday']]){
    const en=time==='weekend'?'this weekend':time.endsWith('day')&&time!=='today'?'on '+time:time;
    for(const [cn,verb,items] of [
      ['吃','eat',[['鱼','fish'],['苹果','apple'],['面条','noodles'],['米饭','rice']]],
      ['喝','drink',[['水','water'],['牛奶','milk'],['果汁','juice'],['茶','tea'],['咖啡','coffee']]],
      ['买','buy',[['红帽子','red hat'],['白鞋','white shoes'],['新衣服','new clothes'],['雨伞','umbrella']]],
      ['练习','practice',[['手语','sign language','sign'],['篮球','basketball']]]]){
      check([zh+'你想'+cn+'什么？','你'+zh+'想'+cn+'什么？','What do you want to '+verb+' '+en+'?','What would you like to '+verb+' '+en+'?'],[time,'you','want',verb,'what'],'wh');
      for(const [noun,thing,id] of items){
        const obj=(id||thing).split(' ');
        check([zh+'我想'+cn+noun,'我'+zh+'想'+cn+noun,'I want to '+verb+' '+thing+' '+en+'.',"I'd like to "+verb+' '+thing+' '+en+'.'],[time,'me','want',verb,...obj],'time');
        check([zh+'我不想'+cn+noun,"I don't want to "+verb+' '+thing+' '+en+'.'],[time,'me','not','want',verb,...obj],'negative');
        check(['你'+zh+'想'+cn+noun+'吗？',zh+'你想不想'+cn+noun+'？','Would you like to '+verb+' '+thing+' '+en+'?'],[time,'you','want',verb,...obj],'polar');
      }
    }
  }
  check(['我希望雨不停的下','我盼着雨一直下','I hope it keeps raining.','I hope the rain never stops.'],['me','hope','rain','continue'],'wish');
  check(['我不希望明天下雨','I do not hope for rain tomorrow.'],['me','not','hope','tomorrow','rain'],'negative');
  check(['我希望明天不下雨',"I hope it doesn't rain tomorrow."],['me','hope','tomorrow','not','rain'],'negative');
  check(['我想你明天来','我希望你明天来'],['me','hope','tomorrow','you','come'],'wish');
  check(['我希望雨继续下','我希望雨一直下下去'],['me','hope','rain','continue'],'wish');
  for(const [cn,event] of [['雨','rain'],['雪','snow']]){
    const ing=event+'ing';
    for(const form of ['不停的','不停地','不停','一直在','持续','持續','一直不停地','继续','繼續','不断地','不斷地','一直在不停地','一直不断地']){
      check(['我希望'+cn+form+'下','我希望'+form+'下'+cn],['me','hope',event,'continue'],'wish');
      check(['我希望'+cn+'可以'+form+'下','我希望能'+form+'下'+cn],
        ['me','hope','can',event,'continue'],'wish',['person','wish','intent','event','aspect']);
    }
    check(['我希望'+cn+'能一直下去','我盼着'+cn+'能够下个不停','我希望'+cn+'能下不停',
      'I hope it can keep '+ing,'I hope the '+event+' can continue to fall','I hope it can keep on '+ing],
      ['me','hope','can',event,'continue'],'wish');
    check(['我希望'+cn+'明天还在下','我希望明天'+cn+'不要停下来',
      'I hope the '+event+' never stops tomorrow.',"I hope it doesn't stop "+ing+' tomorrow.'],
      ['me','hope','tomorrow',event,'continue'],'wish');
    check(['我不希望'+cn+'继续下','我不希望继续下'+cn,"I'm not hoping that it keeps "+ing],
      ['me','not','hope',event,'continue'],'negative');
    check(['我希望'+cn+'不要一直下','我希望不要一直下'+cn,'I hope it does not keep '+ing],
      ['me','hope','not',event,'continue'],'negative');
    check(['我希望'+cn+'停下来','我希望'+cn+'不再下了','我希望别再下'+cn+'了',
      'I hope it stops '+ing,'I hope the '+event+' stops.'],['me','hope',event,'stop'],'wish');
    check(['我希望明天不会下'+cn,'I hope it will not '+event+' tomorrow.',"I hope it isn't "+ing+' tomorrow.'],
      ['me','hope','tomorrow','not',event],'negative');
    check([cn+'停下了',cn+'停下來','It stopped '+ing],[event,'stop'],'weather');
    check([cn+'还没停','It has not stopped '+ing+' yet.'],[event,'continue'],'weather');
  }
  check(['我希望你可以继续练习手语','I hope you can keep practicing sign language'],
    ['me','hope','you','can','practice','sign','continue'],'wish',
    ['person','wish','person','intent','action','object','aspect']);
  check(['我希望你能一直等我','I hope you can keep waiting for me'],
    ['me','hope','you','can','wait','me','continue'],'wish');
  check(['我希望你不要停下来',"I hope you don't stop"],['me','hope','you','not','stop'],'negative');
  check(['我希望你明天可以回家','I hope you can go home tomorrow'],
    ['me','hope','tomorrow','you','can',...(lang==='csl'?['gohome']:['go','home'])],'wish');
  check(['我希望你可以一直喝热茶','I hope you can keep drinking hot tea'],
    ['me','hope','you','can','drink','hot','tea','continue'],'wish');
  check(['我希望你可以不停地下来','我希望你可以不停的下来','我希望您可以一直下来',
    '我希望你能夠持續地下來','我 希望 你 可以 不停 地 下来。','I hope you can keep coming down.',
    'I’m hoping that you can continue to come down.','I hope you can come down without stopping.'],
    ['me','hope','you','can','descend','come','continue'],'wish',
    ['person','wish','person','intent','action','action','aspect']);
  check(['我希望你可以不停地下去','I hope you can keep going down'],
    ['me','hope','you','can','descend','go','continue'],'wish');
  check(['下来','下來','come down'],['descend','come'],'plain');
  check(['下去','go down'],['descend','go'],'plain');
  check(['向下','往下','下降','descend'],['descend'],'plain');
  check(['我希望可以一直下来','我希望能不停地下来'],['me','hope','can','descend','come','continue'],'wish');
  check(['我希望你可以一直不断地下来','I hope you can come down continuously.'],
    ['me','hope','you','can','descend','come','continue'],'wish');
  check(['我希望你明天能不停地往下','我希望明天你能够一直向下','I hope you can keep descending tomorrow.'],
    ['me','hope','tomorrow','you','can','descend','continue'],'wish');
  check(['我不希望你一直下来',"I don't hope you keep coming down"],
    ['me','not','hope','you','descend','come','continue'],'negative');
  check(['我希望你不能下来',"I hope you can't come down"],['me','hope','you','not','can','descend','come'],'negative');
  check(['我希望你可以不下来','I hope you can not come down'],['me','hope','you','can','not','descend','come'],'negative');
  check(['人不停地下'],[...(lang==='csl'?['person']:['@P','@E','@R','@S','@O','@N']),'descend','continue'],'plain');
  check(['雨不停地下'],['rain','continue'],'weather');
  check(['我希望你可以不停地下来表示这个意思','我希望你可以不停的下来，表达这个意思。',
    '我想表达的是：我希望你可以不停地下来。','如何用手语表达：「我希望你可以不停地下来」',
    '“我希望你可以不停地下来”这句话怎么用手语表达？'],
    ['me','hope','you','can','descend','come','continue'],'wish');
  check(['我在等你下来','我正在等待你下來','I am waiting for you to come down.'],
    ['me','wait','you','descend','come'],'plain');
  check(['我不想等你下去',"I don't want to wait for you to go down"],
    ['me','not','want','wait','you','descend','go'],'negative');
  const exit=lang==='asl'?['go','out']:['@W','@A','@I','go'];
  check(['我希望雨可以不停地下，明天我想出去','我希望雨能一直下。明天我想出门。',
    'I hope it can keep raining. Tomorrow I want to go out.'],
    ['me','hope','can','rain','continue','tomorrow','me','want',...exit],'compound');
  check(['我希望你可以不停地下来；我不想喝咖啡。','I hope you can keep coming down, I do not want to drink coffee.'],
    ['me','hope','you','can','descend','come','continue','me','not','want','drink','coffee'],'compound');
  check(['我想喝茶，我希望雪不停地下。明天我想吃面条。','I want to drink tea. I hope it keeps snowing. Tomorrow I want to eat noodles.'],
    ['me','want','drink','tea','me','hope','snow','continue','tomorrow','me','want','eat','noodles'],'compound');
  const partial='我希望你可以不停地下来，明天小林要去深圳';
  const pieces=window.signloomSentence.clauses(partial,lang);
  assert.equal(window.signloomSentence(partial,lang),undefined);
  assert.deepEqual(pieces.map(c=>c.text),['我希望你可以不停地下来','明天小林要去深圳']);
  assert.deepEqual(pieces[0].plan,window.signloomSentence(pieces[0].text,lang));
  assert.equal(pieces[1].plan,undefined);
  assert.equal(window.signloomSentence.clauses('我希望雨不停地下',lang),undefined);
  tested+=5;
  for(const text of ['我希望你可以不停地下来表示这个意思之外的内容','我不希望你能表示这个意思',
    '“明天我想出去，我希望你不停地下来”','先别走，等我一下。','在下一站换车','我想出去买两杯咖啡']){
    assert.equal(window.signloomSentence(text,lang),undefined,text);
    tested++;
  }
  for(const text of ['我希望你可以不停地下雨','我希望你不停地下来帮我','我希望雨不停地下来买菜',
    '我希望你可以一直等我们家的人','我希望你能一直喝两杯热茶','我希望你能一直喝热茶和牛奶',
    'I hope you can keep coming down the hill.','I hope you can keep drinking two cups of tea.',
    'I hope it keeps raining and snowing.','我希望你继续','我希望你不停地','I hope the train stops.','不停地下']){
    assert.equal(window.signloomSentence(text,lang),undefined,text);
    tested++;
  }
  for(const input of ['我想你了','我希望你不要告诉他','I wonder whether it will rain','I want to buy two books','我希望工程顺利','My name is Hope','你要茶还是咖啡？','我不一定去','我想喝水但是我没带钱','I want to eat coffee']){
    assert.equal(window.signloomSentence(input.toLowerCase(),lang),undefined,input);
    tested++;
  }
}
console.log(tested,'checks passed');
