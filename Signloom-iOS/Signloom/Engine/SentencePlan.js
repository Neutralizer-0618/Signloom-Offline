// A closed set of constructions. Match the entire utterance before committing.
// Source language only builds the meaning. Target language selects the rehearsal.
// Not a general translator. Each part carries its role and owns a span of signs.
window.signloomSentence = (() => {
  const times = {
    today:'今天|今日|today', tomorrow:'明天|明儿|明日|tomorrow', yesterday:'昨天|昨日|yesterday',
    morning:'早上|上午|早晨|in the morning',noon:'中午|正午|at noon',
    afternoon:'下午|in the afternoon',evening:'晚上|in the evening',
    'today evening':'今天晚上|今晚|tonight|this evening',
    'today morning':'今天早上|今早|this morning','today afternoon':'今天下午|this afternoon',
    'tomorrow morning':'明天早晨|明天早上|明早|tomorrow morning',
    'tomorrow noon':'明天中午|tomorrow at noon|at noon tomorrow',
    'tomorrow afternoon':'明天下午|tomorrow afternoon',
    'tomorrow evening':'明天晚上|明晚|tomorrow night|tomorrow evening',
    weekend:'周末|週末|这周末|这个周末|this weekend|on the weekend',
    now:'现在|現在|now|right now', everyday:'每天|天天|every day'
  };
  const days=['monday','tuesday','wednesday','thursday','friday','saturday','sunday'];
  days.forEach((k,i)=>{const n='一二三四五六日'[i];times[k]='周'+n+'|星期'+n+'|'+k+'|on '+k+(i===6?'|星期天|周天':'');});
  function lookup(groups) {
    return new Map(Object.entries(groups).flatMap(([id,forms])=>forms.split('|').map(s=>[s,id])));
  }
  const calendar=lookup(times), keys=[...calendar.keys()].sort((a,b)=>b.length-a.length);
  const person=lookup({me:'我|本人|i',you:'你|妳|您|you',we:'我们|我們|咱们|咱們|we',they:'他们|她们|他們|她們|they',third:'他|她|它|he|she',
    person:'人|a person|the person',
    mother:'妈妈|媽媽|我妈|mom|mum|mother',father:'爸爸|我爸|dad|father'});
  const nouns=lookup({
    water:'水|白开水|water',tea:'茶|茶水|tea',coffee:'咖啡|coffee',milk:'牛奶|milk',
    'milk tea':'奶茶|milk tea',juice:'果汁|juice',beer:'啤酒|beer',soda:'汽水|soda',
    rice:'米饭|米飯|rice',noodles:'面条|麵條|面|noodles',egg:'鸡蛋|雞蛋|egg|eggs',fish:'鱼|魚|fish',
    chicken:'鸡肉|雞肉|chicken',fruit:'水果|fruit',apple:'苹果|蘋果|apple|apples',
    dumpling:'饺子|水饺|餃子|dumplings',hamburger:'汉堡|汉堡包|hamburger|burger',
    bread:'面包|bread',meat:'肉|meat',vegetable:'蔬菜|vegetables',
    shirt:'衬衫|襯衫|shirt|shirts',shoes:'鞋子|鞋|shoes',hat:'帽子|帽|hat',
    skirt:'裙子|skirt',pants:'裤子|褲子|裤|pants|trousers',clothes:'衣服|clothes',
    coat:'大衣|外套|coat|jacket',socks:'袜子|襪子|socks',bag:'包|包包|bag',
    umbrella:'雨伞|伞|傘|umbrella',ticket:'车票|票|ticket|tickets',
    book:'书|书本|書|book|books',school:'学校|學校|school',library:'图书馆|圖書館|library',
    hospital:'医院|醫院|hospital',home:'家|家里|home',store:'商店|超市|store',
    toilet:'洗手间|卫生间|厕所|bathroom|restroom',sign:'手语|手語|sign language|signing',
    movie:'电影|電影|movie|movies',basketball:'篮球|籃球|basketball'
  });
  const mods=lookup({white:'白色的|白色|白|white',red:'红色的|红色|红|red',yellow:'黄色|黄|yellow',
    blue:'蓝色的|蓝色|蓝|blue',black:'黑色的|黑色|黑|black',green:'绿色|绿|green',
    new:'新的|新|new',hot:'热的|热|熱|hot',cold:'冷的|冰的|冰|cold|iced'});
  function eatTime(text) {
    for(const k of keys) {
      const space=/[a-z]/.test(k)?' ':'';
      if(text.startsWith(k+space)||text.startsWith(k+','))return [calendar.get(k),text.slice(k.length).replace(/^,\s*|^\s+/,'')];
      if(text.endsWith(space+k))return [calendar.get(k),text.slice(0,-k.length).trim()];
    }
    return ['',text];
  }
  function start(text,words) {
    return words.find(s=>text.startsWith(s)&&(!/[a-z]$/.test(s)||text[s.length]===' '||text.length===s.length));
  }
  const subjects=[...person.keys()].sort((a,b)=>b.length-a.length);
  const actions=lookup({drink:'喝|drink',eat:'吃|eat',buy:'买|买点|買|buy',wear:'穿|戴|wear|put on',
    go:'去|前往|go to|go',goOutside:'出去|外出|出门|出門|go out|go outside',
    learn:'学习|學習|学|學|learn|study',practice:'练习|練習|练|practise|practice',
    read:'读|阅读|read',sleep:'睡觉|睡覺|睡|sleep|go to bed',chat:'聊聊天|聊聊|聊天|唠唠嗑|chat|have a chat',
    meet:'见个面|見面|见面|碰个面|meet up|meet',rest:'歇一歇|休息一下|休息|歇会儿|rest|take a break',
    run:'跑步|run|go running',washHands:'洗手|wash my hands|wash your hands',come:'来|过来|come'});
  const verbs=[...actions.keys()].sort((a,b)=>b.length-a.length);
  const requests=lookup({want:'想要|想|要|want to|want|would like to|would like|wanna',
    need:'需要|need to|need',like:'喜欢|喜歡|like to|like',can:'能|可以|can'});
  const modalKeys=[...requests.keys()].sort((a,b)=>b.length-a.length);
  const types={drink:'water milk tea coffee beer juice soda', eat:'rice noodles egg fish chicken fruit apple dumpling hamburger bread meat vegetable',
    wear:'shirt shoes hat skirt pants clothes coat socks',go:'school library hospital home store toilet',read:'book',learn:'sign',practice:'sign basketball'};
  const standalone=new Set(['sleep','chat','meet','rest','run','washHands','come','goOutside']);
  // A wish may contain a second subject. Keep its capability and negation
  // distinct from the speaker's wish. Never treat a bare 下 as weather.
  const capacity=lookup({
    can:'能|能够|能夠|可以|can|could|is able to|are able to|am able to|will be able to',
    'not can':"不能|不能够|不能夠|不可以|无法|無法|can't|cannot|couldn't|could not|is unable to|are unable to",
  });
  const capacities=[...capacity.keys()].sort((a,b)=>b.length-a.length);
  function clauseHead(text,time) {
    if(!time)[time,text]=eatTime(text);
    const word=start(text,capacities);
    if(word)text=text.slice(word.length).trim();
    if(!time)[time,text]=eatTime(text);
    return {time,mood:capacity.get(word),text};
  }
  const ongoing=/^(?:一直在?|[继繼][续續]|[还還]在|接[着著]|(?:will )?(?:keeps? (?:on )?|continues? (?:to )?)|continuously )/;
  const nonstop=/^(?:不停|(?:持续|持續)(?:不[断斷])?|不[间間]?[断斷])[的地得滴]?在?/;
  function continuation(text) {
    // The 不 in 不停 or 不断 belongs to the aspect, not a separate negation.
    const first=ongoing.exec(text)?.[0]||'';
    const second=nonstop.exec(text.slice(first.length))?.[0]||'';
    return first+second;
  }
  const negated=/^(?:不要|[别別]|不[会會]|不(?!停|[断斷]|[间間][断斷])|[没沒]有?|(?:do|does|did|is|was|will) not |(?:do|does|did|is|was)n't |won't |not )/;
  const personal=lookup({
    descend:'往下|向下|朝下|下降|往下移动|向下移动|往下移動|向下移動|descend|descending|move down|moving down',
    'descend come':'下来|下來|come down|coming down|comes down',
    'descend go':'下去|go down|going down|goes down',
    goOutside:'出去|外出|出门|出門|go out|go outside|going out|going outside',
    'walk descend come':'走下来|走下來|往下走来|往下走來',
    'walk descend go':'往下走去',
    'walk descend':'往下走|向下走|walk down|walking down',
    come:'来|來|过来|過來|come|coming|come over|coming over',
    'go home':'回家|go home|going home',go:'去|go|going',
    stop:'停|停止|停下|停下来|停下來|stop|stopping',
    rest:'休息|rest|resting|take a break',sleep:'睡觉|睡覺|sleep|sleeping',
    run:'跑|跑步|run|running',walk:'走路|步行|walk|walking',
    speak:'说|說|说话|說話|speak|speaking|talk|talking',
    write:'写|寫|写字|寫字|write|writing',
    'me together':'陪我|陪着我|陪著我|stay with me|staying with me',
    chat:'聊天|聊聊|chat|chatting',sign:'打手语|打手語|sign|signing',
    practice:'练习|練習|practice|practicing|practise|practising',
    learn:'学习|學習|learn|learning|study|studying',
    wait:'等|等待|wait|waiting',help:'帮忙|幫忙|help|helping'
  });
  // Gerunds occur after keep/continue, not in the ordinary modal table.
  const participles=lookup({drink:'drinking',eat:'eating',buy:'buying',wear:'wearing',
    go:'going to|going',learn:'learning|studying',practice:'practicing|practising',read:'reading'});
  const complementVerbs=[...verbs,...participles.keys()].sort((a,b)=>b.length-a.length);
  const peopleObjects=lookup({me:'我|me',you:'你|妳|您|you',third:'他|她|him|her',we:'我们|我們|us',they:'他们|她们|他們|她們|them'});
  const recipients=[...peopleObjects.keys()].sort((a,b)=>b.length-a.length);
  const modifierKeys=[...mods.keys()].sort((a,b)=>b.length-a.length);
  function object(text) {
    text=text.replace(/^(a |an |the )/,'');
    if(nouns.has(text))return {thing:nouns.get(text)};
    const modifier=start(text,modifierKeys);
    if(!modifier)return;
    const thing=nouns.get(text.slice(modifier.length).trim());
    if(thing)return {thing,modifier:mods.get(modifier)};
  }
  function personClause(text,time,explicitSubject=true) {
    const head=clauseHead(text,time);
    text=head.text;
    const withoutStop=/^(?:never stops?|won't stop|doesn't stop|don't stop|do not stop|does not stop) (?=[a-z]+ing\b)/.exec(text);
    if(withoutStop)text=text.slice(withoutStop[0].length);
    const negative=negated.exec(text);
    if(negative)text=text.slice(negative[0].length);
    const keep=continuation(text);
    text=text.slice(keep.length);
    const trailing=/ (?:non-?stop|continuously|without stopping)$/.exec(text);
    if(trailing)text=text.slice(0,trailing.index);
    const base={time:head.time,mood:head.mood,denied:!!negative,aspect:keep||withoutStop||trailing?'continue':''};
    if(!text)return;
    if(text==='下'&&keep&&explicitSubject)return {...base,action:'descend'};
    if(personal.has(text))return {...base,action:personal.get(text)};
    const relation=/^(帮助|幫助|帮|幫|等待|等|help(?:ing)? |wait(?:ing)? for )(.+)$/.exec(text);
    if(relation && peopleObjects.has(relation[2])) {
      return {...base,action:/^(等|wait)/.test(text)?'wait':'help',thing:peopleObjects.get(relation[2])};
    }
    const verb=start(text,complementVerbs);
    const action=actions.get(verb)||participles.get(verb);
    if(!action || verb==='买点' || (!base.aspect && participles.has(verb)))return;
    const obj=object(text.slice(verb.length).trim());
    if(obj && (action==='buy'||types[action]?.split(' ').includes(obj.thing)))return {...base,action,...obj};
  }

  // An explicit weather noun is required. A movement such as 下来 or
  // 停下来 belongs to a person unless the sentence actually names the weather.
  const weatherNames=lookup({rain:'雨|the rain|rain',snow:'雪|the snow|snow',wind:'风|風|the wind|wind'});
  const weatherSubjects=[...weatherNames.keys()].sort((a,b)=>b.length-a.length);
  function weatherClause(text,time) {
    // Only a complete weather predicate may absorb a final speech particle.
    // Keep the original input for display and leave other predicates untouched.
    text=text.replace(/[啊呀哇啦哦喔吧嘛]+[~…]*$/u,'').trim();
    text=text.replace(/^(?:这个|這個|这场|這場)(?=[雨雪])/u,'');
    const subject=start(text,weatherSubjects), topic=weatherNames.get(subject);
    if(subject)text=text.slice(subject.length).trim();
    else text=text.replace(/^it's /,'it is ').replace(/^it /,'');
    const head=clauseHead(text,time);
    text=head.text;
    const result=(event,aspect='',denied=false)=>({time:head.time,mood:head.mood,event,aspect,denied});
    if(topic && topic !== 'wind'){
      // 雨下來 describes precipitation. Do not let 來 add a second human action.
      text=text.replace(/下[来來]([了着著]?)$/u,'下$1');
    }
    if(topic) {
      if(!text&&!head.mood)return result(topic);
      if(/^(?:不要|[别別]|不[会會]?|[还還]?[没沒]有?)停(?:下[来來]?|止)?$/.test(text))return result(topic,'continue');
      if(/^(?:(?:就|已经|已經|会|會)?停(?:下[来來]?|止)?了?|stops?|stopped|has stopped|will stop)$/.test(text))return result(topic,'stop');
      if(/^(?:一直不停|持续不断|持續不斷|continues?|will continue|never stops|doesn't stop|does not stop|won't stop|will not stop)$/.test(text))return result(topic,'continue');
      if(topic!=='wind' && /^(?:(?:will )?keeps? (?:on )?(?:falling|coming down)|(?:will )?continues? to fall|is still falling|(?:never stops|won't stop|doesn't stop|does not stop) falling)$/.test(text))return result(topic,'continue');
      if(topic==='wind' && /^(?:keeps? blowing|continues? to blow|is still blowing)$/.test(text))return result(topic,'continue');
    }
    // Whether the noun comes first (雨一直下) or last (一直下雨), the
    // same event is rehearsed. Do not consume extra clauses or unknown tails.
    const match=topic
      ? /^(.*?)(下|刮)(下去|去|[个個]?不停|[着著]|了)?$/.exec(text)
      : /^(.*?)(下雨|下雪|刮[风風])(下去|[个個]?不停|了)?$/.exec(text);
    if(match) {
      if(topic && match[2] !== (topic==='wind'?'刮':'下'))return;
      const event=topic||({'下雨':'rain','下雪':'snow','刮风':'wind','刮風':'wind'})[match[2]];
      const prefix=match[1].replace(/^[会會]/,'');
      const trailing=match[3]&&match[3]!=='了';
      if(!prefix)return result(event,trailing?'continue':'');
      if(continuation(prefix)===prefix)return result(event,'continue');
      if(/^(?:不要|[别別]|不)再$/.test(prefix)&&!trailing)return result(event,'stop');
      const deny=negated.exec(prefix);
      if(deny){
        const after=prefix.slice(deny[0].length);
        if(!after)return result(event,trailing?'continue':'',true);
        if(continuation(after)===after)return result(event,'continue',true);
      }
      return;
    }
    if(topic)return;
    const still=/^(?:hasn't|has not) stopped (rain|snow)ing(?: yet)?$/.exec(text);
    if(still)return result(still[1],'continue');
    const english=/^(.*?)(rain|snow)(s|ed|ing)?(?: (non-?stop|continuously|without stopping))?$/.exec(text);
    if(!english)return;
    const [,pre,event,,tail]=english;
    if(/^(?:stops? |stopped |has stopped |will stop )$/.test(pre)&&!tail)return result(event,'stop');
    if(/^(?:never stops |won't stop |will not stop |doesn't stop |does not stop |is still )$/.test(pre)
        ||(pre && continuation(pre)===pre))return result(event,'continue');
    const negative=negated.exec(pre);
    const before=negative?pre.slice(negative[0].length):pre;
    if(/^(?:will |is |was |will be )?$/.test(before))return result(event,tail?'continue':'',!!negative);
    if(continuation(before)===before)return result(event,'continue',!!negative);
  }
  function meaning(text) {
    let [time,rest]=eatTime(text), question=/[?？]\s*$/.test(rest);
    rest=rest.replace(/[.!?。！？，~…]+$/u,'').trim();
    if(!time)[time,rest]=eatTime(rest);
    if(/(?:吗|嗎|呢)$/.test(rest)){question=true;rest=rest.slice(0,-1);}
    if(!rest || /[?!;。]/.test(rest))return;
    const wh=/^(what|where) (?:would|do|can|did) /.exec(rest);
    if(wh){question=true;rest=rest.slice(wh[1].length+1);}
    const aux=/^(do|would|can) (you|we|i|they) /.exec(rest);
    if(aux){question=true;rest=rest.slice(aux[1].length+1);}
    rest=rest.replace(/^(i|you|we|they)'d like /,'$1 would like ').replace(/^i'm /,'i am ');
    const sub=start(rest,subjects);
    const who=person.get(sub);
    if(sub)rest=rest.slice(sub.length).trim();
    if(!time)[time,rest]=eatTime(rest);
    // 真希望 / 真的很希望 / 好希望 express emphasis on a wish. These
    // do not add a lexical TRUE sign or a name to fingerspell.
    const wish=/^(?:(?:(?:真(?:的)?(?:很)?|很|好|多[么麼]|特[别別])?(?:并不|並不|不)?(?:希望|期盼|期望|盼望[着著]?|盼[着著]|但愿|但願))|(?:really )?(?:hopes?|am hoping|are hoping|is hoping|do not hope|don't hope|am not hoping)(?: that| for)? )/.exec(rest);
    if(wish) {
      rest=rest.slice(wish[0].length).trim().replace(/^(i|you|we|they|he|she|it)'ll /,'$1 will ');
      if(!time)[time,rest]=eatTime(rest);
    }
    const desire={who,wish:!!wish,negative:!!wish&&/不|not |don't/.test(wish[0])};
    if(wish && !wh && !aux && !question) {
      const target=start(rest,subjects);
      if(target) {
        const predicate=personClause(rest.slice(target.length).trim(),time);
        if(predicate)return {...desire,target:person.get(target),...predicate};
        return;
      }
    }
    if(!wh&&!aux&&(wish||!who)){
      const weather=weatherClause(rest,time);
      if(weather)return {...desire,...weather,question};
    }
    if(!wh&&!aux) {
      const predicate=personClause(wish?rest.replace(/^to /,''):rest,time,!wish&&!!who);
      if(predicate && (predicate.action.includes('descend') || (!wish && who && predicate.aspect)))
        return {...desire,who:wish?who:undefined,target:wish?'':who||'',question,...predicate};
    }
    if(wish||!who)return;
    const negative=/^(?:不|并不|並不|don't |do not )/.exec(rest);
    if(negative)rest=rest.slice(negative[0].length);
    if(/^(?:想不想|要不要|喜不喜欢|能不能)/.test(rest)){
      rest=rest.replace(/^(想不想|要不要|喜不喜欢|能不能)/,s=>s.split('不')[1]);question=true;
    }
    if(aux?.[1]==='would'){
      if(!rest.startsWith('like '))return;
      rest='would '+rest;
    }
    const modalText=start(rest,modalKeys);
    const modal=aux?.[1]==='can'?'can':requests.get(modalText);
    if(modalText)rest=rest.slice(modalText.length).trim();
    // A person following WAIT may have a movement of their own.
    const waiting=/^(?:(?:正在|在)?(?:等待|等)|(?:am |is |are )?wait(?:ing)? for )/.exec(rest);
    if(waiting&&!wh){
      const complement=rest.slice(waiting[0].length);
      const personText=start(complement,recipients);
      if(personText){
        const tail=complement.slice(personText.length).trim().replace(/^to /,'');
        const follow=personal.get(tail);
        if(follow?.includes('descend'))
          return {who,modal,negative:!!negative,time,question,action:'wait',thing:peopleObjects.get(personText),follow};
      }
    }
    const together=/^(一起|一块儿)/.test(rest)||/ together$/.test(rest);
    rest=rest.replace(/^(一起|一块儿)| together$/g,'').trim();
    const verb=start(rest,verbs);
    let action=actions.get(verb);
    if(verb)rest=rest.slice(verb.length).trim();
    if(standalone.has(action)) {
      if(rest||wh)return;
      return {who,modal,negative:!!negative,time,question,together,action};
    }
    if(!action&&!modal)return;
    if(!rest&&!wh)return;
    if(wh&&rest)return;
    if(wh || /^(哪里|哪儿|哪裡|什么|什麼)$/.test(rest)){
      const target=wh?.[1]||(/^哪/.test(rest)?'where':'what');
      if((action==='go')!==(target==='where')||negative)return;
      return {who,time,question:true,wh:target,modal,action,together};
    }
    if(!rest)return;
    const {thing,modifier}=object(rest)||{};
    if(!thing||(!action&&modal==='can'))return;
    if(action && types[action]&&!types[action].split(' ').includes(thing))return;
    if(verb==='买点')return;
    return {who,modal,time,question,negative:!!negative,together,action,thing,modifier};
  }

  // Roles are aligned one-to-one with the manual timeline, including split concepts.
  function realize(m,language) {
    const ids=[], roles=[], cn=language==='csl';
    const add=(role,words)=>{
      if(!words)return;
      // This shelf has a CSL sign for 人. ASL can spell PERSON without
      // silently substituting he/she or changing a person into precipitation.
      if(!cn && role==='person' && words==='person')words='@P @E @R @S @O @N';
      for(const k of words.split(' ')){roles.push(role);ids.push((cn?'cn:':'')+k);}
    };
    if(m.wish){
      add('person',m.who);
      if(m.negative)add('denial','not');
      add('wish','hope');
    }
    add('time',m.time);
    if(m.target!==undefined||m.event) {
      add('person',m.target);
      for(const item of m.mood?.split(' ')||[])add(item==='not'?'denial':'intent',item);
      if(m.denied)add('denial','not');
    } else {
      add('person',m.who);
      if(m.negative)add('denial','not');
      add('intent',m.modal);
      if(m.together)add('company','together');
    }
    if(m.event)add('event',m.event);
    else {
      // Use a neutral SVO practice form. CSL has flexible constituent order.
      // A destination with 去 is rehearsed as a goal, not an additional verb.
      if(m.action==='goOutside'){
        // ASL has OUT. CSL currently spells 外 (WAI) as the goal before 去.
        if(cn)add('goal','@W @A @I');
        add('action',cn?'go':'go out');
      }
      else if(cn && (m.action==='go home'||(m.action==='go' && m.thing==='home'&&!m.modifier)))add('action','gohome');
      else if (cn && m.action==='go' && m.thing) {add('quality',m.modifier);add('goal',m.thing);add('action','go');}
      else {
        add('action',cn&&m.action==='meet'?'meetOnce':m.action);
        add('quality',m.modifier);
        add(m.action==='go'?'goal':'object',m.thing);
        add('action',m.follow);
      }
      add('question',m.wh);
    }
    add('aspect',m.aspect);
    const kind=m.wh?'wh':m.question?'polar':m.negative||m.denied||m.mood==='not can'?'negative':m.wish?'wish':m.event?'weather':m.time?'time':'plain';
    return {ids,roles,kind};
  }
  // A language learner may wrap a requested utterance in an instruction.
  // Only strip a complete wrapper. Never discard a free-form object or a
  // second clause after it, and never split the 来 from a preceding 下来.
  function lessonCore(raw) {
    const clean=raw.trim();
    const body=clean
      .replace(/^(?:(?:我想|我要)(?:表达|表達|表示|说|說)的是|(?:请问|請問)?(?:用手[语語])?(?:怎么|怎麼|如何)(?:用手[语語])?(?:表达|表達|表示|说|說)[:：])\s*[:：,，]?\s*/u,'')
      .replace(/[，,\s]*(?:(?:(?:用手[语語])?(?:表示|表达|表達)|就是)[这這](?:个|個|种|種)意思|(?:这句话|這句話)?(?:用手[语語])?(?:怎么|怎麼|如何)(?:用手[语語])?(?:表达|表達|打手[语語]))[。.!！?？]*$/u,'');
    if(!body||body===clean)return clean;
    const quoted=/^(?:「(.+)」|“(.+)”|"(.+)")$/u.exec(body);
    return quoted?(quoted[1]||quoted[2]||quoted[3]):body;
  }
  // Invitations and outings. Read complete predicates first, then account for
  // every participant, modal, question and time adjunct. A bare "turn", an
  // object like 把杯子转一转, or "hang out the laundry" never enters this path.
  const outingVerb=lookup({
    stroll:'转转|转一转|转悠|转悠转悠|转一圈|转了一圈|兜一圈|溜达|溜达溜达|溜达一下|溜达一圈|遛弯|遛弯儿|逛逛|逛一逛|逛一下|晃晃|晃一晃|晃悠|透透气|透口气|放放风|走走|走一走|玩|玩玩|玩一下|玩一玩|玩会|玩会儿|玩一会儿|耍|耍耍|玩耍|玩儿|玩一会',
    social:'hang out|hangout|hang-out|hang out一下|hangout一下|hang out一会儿|hang一下|hang out for a bit|hang out for a while|hang out sometime|chill together|出来玩|出去玩',
    meet:'见一见|聚聚|聚一聚|小聚|聚一下|碰个面|见一面|见个面|见面|约一下|约个时间见面|坐坐|坐一坐|坐会儿|坐一会儿|碰头|见见面|见见|meet up|get together|catch up|meet for a bit|meet|meet up sometime',
    walk:'散步|散散步|散个步|散一下步|散一会儿步|走一圈|步行|走走路|take a walk|go for a walk|go for a stroll|take a stroll|walk around|go on a walk|take a short walk|go for a little walk',
    relax:'散散心|散心|放松|放松一下|放松放松|relax|unwind',
    chat:'聊聊天|聊一聊|聊聊|聊天|聊会儿|聊一会儿|聊几句|聊会天|唠嗑|唠唠嗑|叙叙旧|have a chat|chat|talk for a bit|catch up and chat',
    coffee:'喝咖啡|喝杯咖啡|喝个咖啡|喝点咖啡|喝一杯咖啡|grab coffee|have coffee|get coffee|grab a coffee|meet for coffee',
    meal:'吃个饭|吃饭|吃顿饭|吃点东西|吃个便饭|grab a bite|get something to eat|grab some food|eat',
    movie:'看个电影|看电影|看场电影|看一场电影|see a movie|watch a movie|catch a movie',
    sport:'打篮球|打个篮球|打场篮球|打打篮球|play basketball|shoot hoops'
  });
  const outingTimes=lookup({...times,'today noon':'今天中午','tomorrow afternoon':'明天下午|明儿下午|tomorrow afternoon',
    'tomorrow evening':'明天晚上|明晚|明儿晚上|tomorrow evening|tomorrow night',
    weekend:'周末|这个周末|这周末|双休日|this weekend|on the weekend|over the weekend'});
  const outingDayKeys=[...outingTimes.keys()].sort((a,b)=>b.length-a.length);
  const outside=/^(?:出去|出门|外出|出来|到外面|去外面|在外面|去外头|去外边|去|到外边|到外头)/;
  const whenStart=/^(什么时候儿|什么时候|啥时候|啥时侯|什麽时候|什么时侯|何时|哪会儿|哪天|几时|哪一天|哪日|几点钟|几点|啥时间|什么时间|哪个时间|啥时|几時)/;
  const outingSubjects=lookup({we:'咱们|我们|咱俩|咱两|我俩|咱|我们俩|咱们俩|我们两个|咱们两个|we',
    me:'我|i',you:'你|妳|您|you',third:'他|她|he|she',they:'他们|她们|they',friend:'朋友|朋友们'});
  const outingSubjectKeys=[...outingSubjects.keys()].sort((a,b)=>b.length-a.length);
  const outingModals=lookup({can:'可以|能|能够|行不行|可不可以|能不能|能否|能不能够',
    want:'要|想|想要|想不想|要不要|愿不愿意|愿意|打算',
    free:'有时间|有空|得空|方便|有空儿|有空没|有没有时间|有没有空|空不空|有空吗|有时间吗',
    'not can':'不能|不可以|没法|不能够|没办法','not want':'不想|不想要|不愿意|不打算','not free':'没空|没有空|没时间|没有时间|不方便',
    not:'别|不要|不|先别'});
  const modalNames=[...outingModals.keys()].sort((a,b)=>b.length-a.length);
  const withPeople=lookup({friend:'朋友|朋友们|好朋友|朋友们一起|朋友们一块|好朋友们|几个朋友|我的朋友|我的好朋友|friends|my friends|our friends|a friend|my friend|some friends|a few friends',
    me:'我|me',you:'你|妳|you',third:'他|她|him|her',they:'他们|她们|them',we:'我们|咱们|us'});
  const partners=[...withPeople.keys()].sort((a,b)=>b.length-a.length);
  function outingChinese(text,m){
    // Simplification for the standalone studio, which has no Swift transform.
    const traditional={'轉':'转','時':'时','麼':'么','們':'们','來':'来','門':'门','兒':'儿','個':'个','氣':'气','見':'见','點':'点','過':'过','與':'与','塊':'块','會':'会','嗎':'吗','幾':'几','約':'约','鬆':'松','間':'间','週':'周','願':'愿','夠':'够','還':'还','頭':'头','後':'后','飯':'饭','電':'电','場':'场','沒':'没','裡':'里','請':'请','問':'问','單':'单','獨':'独','邊':'边','倆':'俩','籃':'篮','說':'说','達':'达','這':'这','學':'学','離':'离','開':'开'};
    let rest=[...text].map(x=>traditional[x]||x).join('').replace(/(\p{Script=Han}) +| +(?=\p{Script=Han})/gu,'$1')
      .replace(/^(?:请问|我想问一下|想问一下|我想问问|问一下|请问一下)[,，]?/u,'');
    if(rest.startsWith('要不')&&!rest.startsWith('要不要')){m.propose=true;m.question=true;rest=rest.slice(2);}
    if(/^下班(?:后|以后|之后)/.test(rest)){m.afterWork=true;rest=rest.replace(/^下班(?:后|以后|之后)/,'');}
    const particle=/(好不好|好吗|可以吗|行吗|怎么样|去吗|吗|呢|嘛|呗|啊|吧|呀|啦|不)$/.exec(rest);
    if(particle){
      rest=rest.slice(0,particle.index).replace(/,$/,'');
      if(!/^(?:吧|呀|啊|啦|呗)$/.test(particle[1]))m.question=true;
      if(/^(?:吧|呗|怎么样|好不好|行吗|好吗)$/.test(particle[1]))m.propose=true;
    }
    if(rest.endsWith('了')&&/^(?:我|你|他|她|今天|明天|别|不)/.test(rest))rest=rest.slice(0,-1);
    // Prefixes can be reordered in natural speech. Reject unresolved or
    // contradictory material rather than clipping a clause to the nearest match.
    for(let n=0;n<14&&rest;n++){
      let token;
      if(!m.when && (token=whenStart.exec(rest)?.[0])){
        m.when=true;
      }else if(!m.time && (token=start(rest,outingDayKeys))){
        m.time=outingTimes.get(token);
      }else if(!m.who && (token=start(rest,outingSubjectKeys))){
        m.who=outingSubjects.get(token);
      }else if(!m.with && /^(跟|和|与|陪|约|带)/.test(rest) && (token=start(rest.slice(1),partners))){
        m.with=withPeople.get(token);token=rest[0]+token;
      }else if(!m.together && (token=/^(一块儿|一块|一起|一道|结伴|一同)/.exec(rest)?.[0])){
        m.together=true;
      }else if(!m.again && (token=/^(再一次|再)/.exec(rest)?.[0])){
        m.again=true;
      }else if(!m.solo && (token=/^(自己一个人|一个人|独自|自己|单独)/.exec(rest)?.[0])){
        m.solo=true;
      }else if((token=start(rest,modalNames)) && (outingModals.get(token).endsWith('free') ? !m.free : !m.modal)){
        const modal=outingModals.get(token);
        if(modal.endsWith('free'))m.free=modal;
        else m.modal=modal;
        if(/吗|不.*[想能要可愿行空]|有没有|能否|有空没/.test(token)&&!modal.startsWith('not'))m.question=true;
      }else if(!m.go && (token=outside.exec(rest)?.[0])){
        m.go=token;
      }else if(m.go && !m.filler && rest.startsWith('去')){
        token='去';m.filler=true;
      }else break;
      rest=rest.slice(token.length).replace(/^,?/,'').replace(/^(?:才|就)(?=可以|能|去|出|有空)/,'');
    }

    m.activity=outingVerb.get(rest);
    if(!m.who&&m.with==='me'&&(m.question||m.when))m.who='you';
    if(!m.who&&m.with==='me'&&m.modal==='not')return;
    if(!m.who&&m.with==='you'&&m.when)m.who='me';
    if(m.go&&!m.who&&m.with==='friend'&&m.when)m.who='me';
    if(m.activity==='social'&&!m.go&&!m.who&&!m.with&&!m.together)m.together=true;
    if(!rest&&m.go&&m.go!=='去')m.activity='outing';
    if(!m.activity)return;
    if(m.go==='去'&&!m.together&&!m.with&&/^(?:转一转|转转|转一圈)$/.test(rest))return;
    // Without motion/context, 转一转 could mean rotating an object.
    if(m.activity==='stroll'&&!m.go&&!m.with&&!m.together&&m.who!=='we')return;
    if(!m.go&&!m.with&&!m.together&&!m.when&&!m.free&&!m.solo&&!m.propose&&m.who!=='we'&&
       !['social','meet','walk','relax','stroll'].includes(m.activity))return;
    if(m.activity==='meet' && !m.when && !m.with && !m.go && !m.together && !m.free && !m.who && rest==='见面')return;
    return m;
  }
  function outingEnglish(text,m){
    let rest=text.replace(/^hey,? /,'').replace(/^(we|i|you|they)'d like to /,'$1 want to ').replace(/^how about (?:we )?/,'shall we ')
      .replace(/^let's /,'let us ').replace(/^wanna /,'do you want to ')
      .replace(/^you wanna /,'do you want to ');
    if(!/hang[ -]?out|walk|stroll|outside|go out|meet|together|with |catch up|we |grab |chill|for coffee|shoot hoops/.test(rest))return;
    const time=()=>{for(const key of outingDayKeys)if(/^[a-z]/.test(key)){
      if(rest.startsWith(key+' ')||rest.startsWith(key+', ')){rest=rest.slice(key.length).replace(/^,? /,'');m.time=outingTimes.get(key);return;}
      if(rest.endsWith(' '+key)){rest=rest.slice(0,-key.length-1);m.time=outingTimes.get(key);return;}
    }};
    if(/^(?:after work,? )/.test(rest)||rest.endsWith(' after work')){m.afterWork=true;rest=rest.replace(/^after work,? | after work$/,'');}
    time();
    if(rest.endsWith(' again')){m.again=true;rest=rest.slice(0,-6);}
    const wh=/^(when|what time|what day|which day) /.exec(rest);
    if(wh){m.when=true;rest=rest.slice(wh[0].length);}
    const aux=/^(can|could|should|shall|are|is|do|does|would|will|did) (we|you|i|he|she|they) /.exec(rest);
    if(aux){
      m.question=true;m.who=outingSubjects.get(aux[2]);rest=rest.slice(aux[0].length);
      if(['can','could'].includes(aux[1]))m.modal='can';
      if(aux[1]==='would'&&rest.startsWith('like to ')){m.modal='want';rest=rest.slice(8);}
    }else if(rest.startsWith('let us ')){m.who='we';m.propose=true;rest=rest.slice(7);}
    else{
      const sub=start(rest,outingSubjectKeys);
      if(sub){m.who=outingSubjects.get(sub);rest=rest.slice(sub.length).trim();}
    }
    if(!m.time)time();
    const modal=/^(?:(?:am |are |is )?(?:not )?(?:free|available) (?:to |for )?|(?:(?:don't |do not |doesn't |does not )?(?:want to|wanna)|can|can't|cannot|can't really|would like to|will) )/.exec(rest);
    if(modal){
      const key=modal[0];
      if(/free|available/.test(key))m.free=key.includes('not ')?'not free':'free';
      else if(m.modal)return;
      else if(!key.startsWith('will '))m.modal=(/n't|not/.test(key)?'not ':'')+(/can/.test(key)?'can':'want');
      rest=rest.slice(key.length);
    }
    if(!m.time)time();
    if(/^(?:go out|come out) with (?:a friend|friends|my friends|you|me) (?:to|and) /.test(rest)){
      const pieces=rest.match(/^(go out|come out|hang out|meet up) with (.+?) (?:to|and) (.+)$/);
      if(!pieces)return;
      rest=pieces[1]+' '+pieces[3]+' with '+pieces[2];
    }
    const pair=/ (?:with (.+)|together|alone|by myself)$/.exec(rest);
    if(pair){
      if(pair[1]){if(!withPeople.has(pair[1]))return;m.with=withPeople.get(pair[1]);}
      else if(pair[0]===' together')m.together=true;
      else m.solo=true;
      rest=rest.slice(0,pair.index);
    }
    if(!m.time)time();
    if(/^(?:go out|go outside|head out|come out|go out together)(?: |$)/.test(rest)){
      if(rest.startsWith('go out together'))m.together=true;
      m.go='out';rest=rest.replace(/^(?:go outside|go out together|go out|head out|come out)(?: (?:and|to) )? ?/,'');
    }
    if(rest==='for a walk'||rest==='for a stroll')rest='go '+rest;
    if(rest==='for coffee')rest='grab coffee';
    rest=rest.replace(/^hang out (?:a bit|for a little while|for a while|for a bit)$/,'hang out');
    m.activity=rest?outingVerb.get(rest):m.go?'outing':null;
    if(!m.activity)return;
    if(m.activity==='social'&&!m.who&&!m.with&&!m.together)m.together=true;
    if(m.who!=='we'&&!m.with&&!m.go&&!m.together&&!m.when&&!m.free&&!m.propose&&!['social','meet','walk'].includes(m.activity))return;
    if(rest==='meet'&&!m.who&&!m.with&&!m.together)return;
    return m;
  }
  function outingSpanish(text,m){
    let rest=text.normalize('NFD').replace(/\p{Mark}/gu,'').replace(/^¿/,'');
    const wh=/^(cuando|a que hora|que dia) /.exec(rest);
    if(wh){m.when=true;rest=rest.slice(wh[0].length);}
    for(const [word,id] of [['este fin de semana','weekend'],['manana','tomorrow'],['hoy','today'],['esta noche','today evening']]){
      if(rest.endsWith(' '+word)){m.time=id;rest=rest.slice(0,-word.length-1);break;}
    }
    const head=/^(podemos|podriamos|vamos a|quieres|te gustaria|te apetece|tienes tiempo para|tienes tiempo de|estas libre para|quiero|no quiero|no puedo|puedo|nos vemos|salimos|quedamos|nos juntamos|vamos)($| )/.exec(rest);
    if(!head)return;
    rest=rest.slice(head[0].length);
    const word=head[1];
    m.who=/quiero|puedo/.test(word)?'me':/quieres|^te |tienes|estas/.test(word)?'you':'we';
    if(/pod|puedo/.test(word))m.modal='can';
    if(/quier|gustaria|apetece/.test(word))m.modal='want';
    if(word.startsWith('no '))m.modal='not '+m.modal;
    if(/tiempo|libre/.test(word))m.free='free';

    if(/^(?:junt[ao]s|conmigo|contigo|con (?:mis |los )?amigos)$/.test(rest))rest=' '+rest;
    if(/ (?:juntos|juntas|conmigo|contigo|con (?:mis |los )?amigos)$/.test(rest)){
      if(rest.includes('amigos'))m.with='friend';
      else if(rest.endsWith('conmigo'))m.with='me';
      else if(rest.endsWith('contigo'))m.with='you';
      else m.together=true;
      rest=rest.slice(0,rest.lastIndexOf(' con')>=0?rest.lastIndexOf(' con'):rest.lastIndexOf(' '));
    }
    if(!rest)rest=/quedamos|vemos|juntamos/.test(word)?'quedar':word==='salimos'?'salir':'';
    if(/^(?:quedamos|nos )/.test(word))rest=rest.replace(/^para /,'');
    if(!wh&&word==='salimos'&&m.question)m.propose=true;
    m.activity=({salir:'outing',quedar:'meet',vernos:'meet',juntarnos:'meet','pasar el rato':'meet','pasar un rato':'meet',
      'dar una vuelta':'stroll','salir a dar una vuelta':'stroll','salir un rato':'stroll','dar un paseo':'walk','salir a caminar':'walk',
      'ir a caminar':'walk','ir a pasear':'walk','salir a pasear':'walk','ir a tomar un cafe':'coffee','tomar un cafe':'coffee','tomar cafe':'coffee','ir al cine':'movie'})[rest];
    if(typeof m.activity!=='string')return;
    if(/salir|vuelta/.test(rest))m.go='out';
    return m;
  }

  function planOuting(input,lang){
    const s=input.replace(/^[¿¡]/,'').replace(/[?！!。．.~？]+$/u,'').trim();
    if(!s||/^(?:i|you|we) have (?:a )?coffee(?: with (?:me|us|you))?$/.test(s))return;
    // Preserve both the outing and the availability cue, in either order.
    const timing=/^(.+)[,，](哪天|什么时候|啥时候)(方便|有空|有时间|可以)$/.exec(s);
    const freeFirst=/^(今天|今晚|明天|周末|明晚|明天下午)?(你)?(有空|有时间|方便)吗[?？,，] *(要不要|想不想|能不能)?(一起|一块儿|咱们|我们)?(.+)$/.exec(s);
    if((timing||freeFirst)&&s.split(/[,，?？]/).length===2){
      const inner=planOuting(timing?timing[1]:freeFirst[6],lang);
      if(!inner||inner.kind==='wh'||inner.kind==='negative'||inner.roles.includes('denial')||inner.roles.includes('intent'))return;
      if(timing){
        const combined=planOuting(timing[2]+timing[3]+timing[1],lang);
        if(combined)return {...combined,choices:[]};
      }else{
        const availability=planOuting((freeFirst[1]||'')+(freeFirst[2]||'你')+freeFirst[3]+(freeFirst[4]||'')+(freeFirst[5]?'一起':'')+freeFirst[6]+'吗',lang);
        if(availability)return {...availability,choices:[]};
      }
      return;
    }
    if(/[;；。！？?!]/u.test(s))return;
    const bare={question:/[?？¿]/u.test(input)};
    const cn=lang==='csl';
    const m=/\p{Script=Han}/u.test(s)?outingChinese(s,bare):
      outingSpanish(s,{...bare})||outingEnglish(s,bare);
    if(!m||m.solo&&(m.together||m.with||m.who==='we'))return;
    if(m.activity==='outing'&&!m.when&&!m.together&&!m.with&&!m.free&&m.who!=='we'&&!m.solo&&!m.propose)return;
    if(m.free?.startsWith('not')&&m.modal)return;
    if(m.when&&m.who==='me'&&m.with==='me')return;
    // Do not change established time or role cues on ordinary meal/event
    // drills that do not include a new outing construction.
    if(!m.when&&!m.free&&!m.with&&!m.go&&!m.afterWork&&!m.again&&(!m.modal||!m.who)&&
       ['meal','movie','sport'].includes(m.activity))return;
    if(m.activity==='meet'&&!m.when&&!m.free&&!m.with&&!m.go&&!m.again&&!m.modal&&
       /见个面|見個面|meet up/.test(s))return;
    const group=m.together||m.with||m.who==='we'||m.who==='they';
    const implied=!m.who&&!m.solo&&(m.when||m.propose||m.question||m.together);
    // An unspecified "出去转一转" can mean a social outing or a walk.
    // "我一个人", a decline and a literal walk must never become an invitation.
    const negative=m.modal?.startsWith('not')||m.free?.startsWith('not');
    const gather=!m.solo&&(group||(!negative&&(implied||m.who==='you'&&m.question)));
    const options={
      stroll:gather?['social','walk']:m.solo?['walk']:['walk','social'],
      outing:gather?['social','walk']:['outing'],
      social:m.go?['social','meet']:['meet','social']
    }[m.activity]||[m.activity];
    if(m.solo&&['meet','social'].includes(m.activity))return;
    const reading=!negative&&options.includes(window.signloomSense)?window.signloomSense:options[0];
    const ids=[],roles=[];
    function add(role,words){
      if(words)for(const word of words.split(' ')){ids.push((cn?'cn:':'')+word);roles.push(role);}
    }
    const social=reading==='social'||reading==='meet';
    const together=!m.solo&&(group||reading==='social'||(implied&&reading!=='walk'&&reading!=='outing'));
    const who=m.who||(!negative&&together&&!m.with&&(m.activity!=='social'||m.when)?'we':'');
    add('time',cn?m.time:m.time?.replace('evening','night'));
    if(m.afterWork)add('time',cn?'work @H @O @U':'work after');
    add('person',who);
    for(const feature of [m.free,m.modal])for(const word of feature?.split(' ')||[]){
      add(word==='not'?'denial':'intent',word==='free'&&cn?'have time':word);
    }
    if(m.solo)add('company',cn?'@D @U @Z @I':'@A @L @O @N @E');
    if(m.with)add('person',m.with);
    if(m.again)add('aspect','again');
    if(together&&(reading!=='meet'||m.with||m.together))add('company','together');
    const action={
      social:'go',meet:cn?'meetOnce':'meet',walk:'go walk',outing:'go',
      chat: m.go?'go chat':'chat',relax:cn?'rest':'relax',coffee:'drink coffee',
      meal:'eat',movie:cn?'look movie':'see movie',sport:'basketball'
    }[reading];
    if(!action)return;
    if(m.go && !social && !['walk','outing','chat'].includes(reading))add('action','go');
    add('action',action);
    if(m.when)add('question',cn?'what time':'when');
    if(ids.length<2)return;
    const spelling=[];
    if(m.afterWork&&cn)spelling.push(['后','after','HOU','@H']);
    if(m.solo)spelling.push(['独自','alone',cn?'DU ZI':'ALONE',cn?'@D':'@A']);
    return {ids,roles,kind:m.when?'wh':m.question?'polar':negative?'negative':m.time?'time':'plain',
      spelling,outing:m.solo?'solo':reading,choices:options.length>1&&!m.solo&&!negative?options:[],
      // Context refers to the source. An implied companion is a suggestion.
      outingType:m.when?(group||m.activity==='social'||m.activity==='meet'?'whenTogether':'whenOut'):
        !negative&&(m.question||m.propose||!m.who&&m.together)?'invite':'other'};
  }
  // A meeting can carry its own time, an activity and a conversation. Keep
  // the activity bound to its object, and the embedded time bound to its
  // topic. A bare verb (grab, catch, get) is never a synonym for a sign.
  const dateForms=new Map([...outingTimes].filter(([key])=>!key.includes('每天')));
  for(const day of days)for(const lead of ['','on ','this '])for(const part of ['morning','afternoon','evening','night'])
    dateForms.set(lead+day+' '+part,day+' '+part.replace('night','evening'));
  for(const term of ['morning','afternoon','evening']){
    dateForms.set('tomorrow in the '+term,'tomorrow '+term);
    dateForms.set('in the '+term+' tomorrow','tomorrow '+term);
    dateForms.set('later this '+term,'today '+term);
  }
  for(const [forms,key] of [
    ['later today','today later'],['later','later'],['after work','work after'],
    ['after school','school after'],['after class','school after'],['next week','next week'],
    ['this weekend','weekend'],['sometime','future'],['one of these days','future'],['some day','future'],
    ['改天','future'],['找天','future'],['晚点','later'],['等会儿','later'],['等一下','later'],
    ['después de clase','school after'],['before the movie','movie before'],['before the train comes','train arrive before'],
    ['on the way home','go home'],['on the way to work','go work'],['at the coffee shop','coffee store'],
    ['at the cafe','coffee store'],['at the café','coffee store'],
    ['at lunchtime','noon'],['at lunch','noon'],['en la tarde','afternoon'],['por la tarde','afternoon'],
    ['esta tarde','today afternoon'],['mañana por la tarde','tomorrow afternoon'],['esta noche','today evening'],
    ['下班后','work after'],['下班後','work after'],['周五下午','friday afternoon']
  ])dateForms.set(forms,key);
  const numbers='one two three four five six seven eight nine ten eleven twelve'.split(' ');
  numbers.forEach((word,i)=>{
    for(const phrase of [word,String(i+1)])for(const rel of ['around','at','at about']){
      const digits=[...String(i+1)].map(n=>'digit'+n).join(' ');
      dateForms.set(rel+' '+phrase,(rel==='at'?'':'approx ')+'time '+digits);
    }
  });
  const dateKeys=[...dateForms.keys()].sort((a,b)=>b.length-a.length);
  const weekNames=['一','二','三','四','五','六','日'];
  const dateNames={
    'go home':['回家路上','On the way home','De camino a casa'],'go work':['上班路上','On the way to work','De camino al trabajo'],
    'movie before':['电影开始前','Before the movie','Antes de la película'],'train arrive before':['火车到站前','Before the train arrives','Antes de que llegue el tren'],
    'coffee store':['在咖啡店','At the coffee shop','En la cafetería'],future:['改天','Sometime','Algún día'],today:['今天','Today','Hoy'],tomorrow:['明天','Tomorrow','Mañana'],yesterday:['昨天','Yesterday','Ayer'],
    morning:['早上','Morning','Mañana'],afternoon:['下午','Afternoon','Tarde'],noon:['中午','Noon','Mediodía'],
    evening:['晚上','Evening','Noche'],weekend:['周末','Weekend','Fin de semana'],now:['现在','Now','Ahora'],
    later:['晚些时候','Later','Más tarde'],everyday:['每天','Every day','Cada día'],
    'work after':['下班后','After work','Después del trabajo'],'school after':['放学后','After school','Después de clase'],
    'next week':['下周','Next week','La semana que viene']};
  days.forEach((day,i)=>{dateNames[day]=['周'+weekNames[i],day[0].toUpperCase()+day.slice(1),['Lunes','Martes','Miércoles','Jueves','Viernes','Sábado','Domingo'][i]];});
  function dateLabel(key){
    if(key.includes('digit')){
      const h=key.replace(/[^\d]/g,''),around=key.startsWith('approx');
      return [(around?'大约':'')+h+'点',(around?'Around ':'At ')+h,(around?'Sobre las ':'A las ')+h];
    }
    return dateNames[key]||[0,1,2].map(i=>key.split(' ').map(k=>dateNames[k][i]).join(i?' · ':''));
  }
  function takeDate(s,m,tail=false){
    if(m.time)return s;
    for(const key of dateKeys){
      if(!(tail?s.endsWith(key):s.startsWith(key)))continue;
      const left=tail?s.slice(0,-key.length):s.slice(key.length);
      if(!left||(!/[\u3400-\u9fff]/.test(key)&&!/[ ,]/.test(tail?left.at(-1):left[0])))continue;
      m.time=dateForms.get(key);m.date=key;
      return left.replace(/^,?\s*|\s*,?$/g,'').trim();
    }
    return s;
  }
  // The head determines who is invited, whether this is a question, and
  // where negation belongs. Only allow a complete, bounded activity next.
  const heads=[
    [/^(?:got time|have time|do you have time|do you have a minute|you got time)(?: for| to)? /,'you','free','polar'],
    [/^(?:are )?(?:you|ya) (?:down|up) to /,'you','want','polar'],
    [/^i (?:could (?:really )?go for|would love|feel like) /,'me','want'],
    [/^(?:i'd|i would) (?:love|like) to /,'me','want'],
    [/^(?:nos tomamos|vamos a comer|qué tal si (?:tomamos|quedamos para)) /,'we','','polar'],
    [/^(?:let'?s|let us) not /,'we','not','negative'],
    [/^(?:i|we|you) (?:don'?t|do not) (?:want to|wanna) /,null,'not want','negative'],
    [/^(?:i|we|you) (?:cannot|can'?t|can not) /,null,'not can','negative'],
    [/^(?:let'?s|let us|we should|we could|we can always|why don't we|why not) /,'we',''],
    [/^(?:how about|what about)(?: we)? /,'we','','polar'],
    [/^(?:can|could) we /,'we','can','polar'],[/^(?:shall|should|will) we /,'we','','polar'],
    [/^(?:(?:do )?you )?(?:want to|wanna) |^would (?:you|ya) (?:like|love) to /,'you','want','polar'],
    [/^(?:are )?you (?:free|available)(?: to| for)? /,'you','free','polar'],
    [/^(?:are )?you (?:up|down) for /,'you','want','polar'],
    [/^(?:would you like|care for) /,'you','want','polar'],
    [/^(?:can|could) you /,'you','can','polar'],
    [/^(?:we|i|you) /,null,''],
    [/^(?:tomemos|quedemos para tomar|vamos a tomar|vamos por|vamos a por) /,'we',''],
    [/^(?:quieres|te apetece|te gustaría) (?:tomar|tomarte|ir a tomar) /,'you','want','polar'],
    [/^(?:podemos tomar|podríamos tomar) /,'we','can','polar']
  ];
  const activities=[
    ['coffee','drink cold coffee','喝冰咖啡','Have iced coffee','Tomar café frío',/^(?:(?:an? |some |a cup of )?(?:iced? coffee|cold brew)|(?:喝)?(?:一?杯|点)?冰咖啡)$/],
    ['coffee','drink milk coffee','喝奶咖','Have coffee with milk','Tomar café con leche',/^(?:(?:a |some |a couple of )?(?:lattes?|cappuccinos?|coffee with milk)|(?:喝)?(?:一?杯|点)?(?:拿铁|拿鐵|卡布奇诺))$/],
    ['coffee','drink coffee','喝咖啡','Have coffee','Tomar café',/^(?:(?:an? |a cup of |a couple of )?(?:americano|espresso|coffees)|(?:喝)?(?:一?杯|点)?(?:美式(?:咖啡)?|浓缩咖啡))$/],
    ['coffee','drink coffee','喝咖啡','Have coffee','Tomar café',/^(?:(?:a |some |a (?:quick |nice )?(?:cup|mug) of |a quick |a little )?(?:coffee|java)|a cuppa joe|a cup of joe|(?:un |una taza de )?café|(?:喝)?(?:点|一?杯|个)?咖啡)$/],
    ['tea','drink tea','喝茶','Have tea','Tomar té',/^(?:(?:a |some |a cup of )?tea|(?:un )?té|(?:喝)?(?:点|一?杯)?茶)$/],
    ['tea','drink milk tea','喝奶茶','Have milk tea','Tomar té con leche',/^(?:(?:a |some |a cup of )?(?:milk tea|boba|bubble tea)|(?:喝)?(?:点|一?杯)?奶茶)$/],
    ['drink','drink beer','喝啤酒','Have a beer','Tomar cerveza',/^(?:(?:a |some )?beer|(?:喝)?(?:点|一?杯)?啤酒)$/],
    ['drink','drink','喝点东西','Get a drink','Tomar algo',/^(?:a (?:quick )?drink|drinks|something to drink|喝点东西)$/],
    ['meal','eat','吃点东西','Get a bite','Comer algo',/^(?:a (?:quick |little )?bite(?: to eat)?|(?:some )?food|something to eat|a meal|吃点东西|吃(?:个|顿)?(?:便)?饭)$/],
    ['meal','noon eat','吃午饭','Have lunch','Almorzar',/^(?:(?:a )?(?:quick )?lunch|吃(?:个|顿)?午饭|吃中饭)$/],
    ['meal','morning eat','吃早饭','Have breakfast','Desayunar',/^(?:(?:a )?(?:quick )?breakfast|吃(?:个|顿)?早饭|吃早餐)$/],
    ['meal','evening eat','吃晚饭','Have dinner','Cenar',/^(?:(?:a )?(?:quick )?(?:dinner|supper)|吃(?:个|顿)?晚饭|吃晚餐)$/],
    ['meal','eat noodles','吃面','Have noodles','Comer fideos',/^(?:(?:some |a bowl of )?(?:ramen|noodles)|吃(?:碗|一碗)?面)$/]
  ];
  function activity(s,implicit){
    const verb=/^(?:(?:go|come|meet up and|meet and|go out and|meet up to|meet to) (?:and |to )?)?(grab(?:bing)?|get together for|get(?:ting)?|have|having|drink(?:ing)?|do|meet(?:ing)?(?: up)? for|go(?:ing)?(?: out)? for|go(?:ing)? out to get|join me for|go(?:ing)? out for|stop(?:ping)?(?: by)? for|head out for|share) /.exec(s);
    if(!verb&&!implicit)return;
    const noun=verb?s.slice(verb[0].length):s;
    if(/^(?:do |share )/.test(s)&&!/^do (?:coffee|lunch|dinner|brunch|breakfast)$/.test(s))return;
    // A known dish may have no stand-alone motion. Preserve its name as
    // a single visible spelling span while practising the meal invitation.
    const dish=/^(?:a |some )?(tacos?|burritos?|sushi|nachos|dumplings|bagels?|sandwiches|pancakes|waffles|croissants?|pho|dim sum|kimbap|bibimbap|gyros?|falafel|quesadillas?|pad thai|udon|gimbap|soba|bao|pasta|donuts?|doughnuts?|tamales?|empanadas?)$/.exec(noun);
    if(dish&&verb&&!verb[1].startsWith('drink')){
      const item=dish[1];
      const direct={pasta:'pasta',dumplings:'dumpling',sandwiches:'sandwich',bao:'baozi'}[item];
      return {type:'meal',words:'eat',source:s,item,direct,label:['吃 '+item,'Eat '+item,'Comer '+item]};
    }
    const row=activities.find(arr=>arr[5].test(noun));
    if(!row||verb?.[1].startsWith('drink')&&row[0]==='meal')return;
    return {type:row[0],words:row[1],label:row.slice(2,5),source:s};
  }
  const topics=[
    ['recent event','最近发生的事','Recent events','Lo que pasó hace poco',/^(?:(?:what(?:'s| has| had)? (?:happened|been (?:going on|happening)|going on)|what went (?:on|down)|what is going on|what's new|everything (?:(?:that )?(?:has |had )?|that's )happened)(?: with (?:us|you))? (?:recently|lately|in the last few days|these days)|what (?:recently|just) happened|(?:the )?(?:recent|latest) (?:events|news|happenings|updates|developments)|(?:life|things|how (?:things are|you've been|things have been)) (?:lately|recently)|最近(?:发生的?(?:事情|事|一切)|的?事情?|怎么样|的?情况)|近况|lo que (?:ha )?(?:pasado|pasó) (?:recientemente|últimamente)|las últimas noticias)$/],
    ['event','发生的事','What happened','Lo que pasó',/^(?:(?:what|everything that) (?:happened|went down)|发生的事(?:情)?|lo que pasó)$/],
    ['yesterday evening event','昨晚的事','What happened last night','Lo que pasó anoche',/^(?:what (?:happened|went down) last night|昨晚(?:发生)?的事)$/],
    ['today morning event','今天早上的事','What happened this morning','Lo que pasó esta mañana',/^(?:what (?:happened|went down) this morning|今早(?:发生)?的事)$/],
    ['new house','新住处','The new place','La nueva casa',/^(?:(?:the |our )?new (?:apartment|place|house)|新家)$/],
    ['yesterday event','昨天的事','What happened yesterday','Lo que pasó ayer',/^(?:what happened yesterday|yesterday|lo que pasó ayer|昨天(?:发生)?的事)$/],
    ['work','工作','Work','Trabajo',/^(?:work|工作|el trabajo)$/],
    ['school','学校','School','Escuela',/^(?:school|学校|la escuela)$/],
    ['weekend','周末','Weekend','Fin de semana',/^(?:(?:the |our )?weekend|周末|el fin de semana)$/],
    ['movie','电影','Movie','Película',/^(?:(?:the |a )?movie|电影|la película)$/],
    ['friend','朋友','Friends','Amigos',/^(?:(?:our )?friends|朋友)$/],
    ['sign','手语','Sign language','Lengua de señas',/^(?:sign language|手语)$/]
  ];
  function conversation(s){
    if(!s)return;
    if(/^(?:fill each other in|swap (?:life )?updates|catch (?:each other|me|you) up(?: on (?:the latest|life))?|catch(?:ing)? up on (?:life|the latest|things)|(?:a )?(?:little )?catch[- ]up|(?:hear|see) (?:how (?:things have been|you've been)|what you've been up to)|(?:nos )?ponemos al día|叙叙旧|敘敘舊|叙旧)$/.test(s))
      return {source:s,words:'chat recent',label:['聊近况','Catch up','Ponernos al día']};
    const match=/^(catch(?:ing)? up|(?:have )?a chat|chat(?:ting)?|talk(?:ing)?|discuss(?:ing)?|go over|聊聊天|聊一聊|聊一下|聊聊|聊天|说说|聊|tell me|ponernos al día|hablar|hablamos|charlar)(?=$| |[\u3400-\u9fff])/.exec(s);
    if(!match)return;
    const catchup=/^catch|al día/.test(match[1]);
    let topic=s.slice(match[0].length).trim().replace(/^(?:a little |for a (?:bit|while) |about |on |de |sobre )/,'').trim();
    if(!topic||/^(?:a bit|a little|for a (?:bit|while)|with each other|together)$/.test(topic))
      return {source:s,words:catchup?'chat recent':'chat',label:catchup?['聊近况','Catch up','Ponernos al día']:['聊聊天','Chat','Charlar']};
    if(catchup&&!/^(?:recent|the latest|what |everything )/.test(topic))return;
    const eventTime={};
    const core=takeDate(topic,eventTime,true);
    if(/^(?:what happened|what went down|what went on)$/.test(core)&&eventTime.time&&!/after|before|digit|week$|future|later|go |store|tomorrow/.test(eventTime.time)){
      const [zh,en,es]=dateLabel(eventTime.time);
      return {source:s,words:'chat '+eventTime.time+' event',label:['聊聊'+zh+'的事','Talk about what happened · '+en,'Hablar de lo ocurrido · '+es]};
    }
    if(/^(?:what's new|what's been going on|how you've been|how things are|life lately|近况)$/.test(topic))return {source:s,words:'chat recent',label:['聊近况','Catch up','Ponernos al día']};
    const row=topics.find(a=>a[4].test(topic));
    if(!row)return;
    return {source:s,words:'chat '+row[0],label:['聊聊'+row[1],'Talk about '+row[2].toLowerCase(),'Hablar de '+row[3].toLowerCase()]};
  }
  function socialEnglish(input,m){
    let s=takeDate(input.replace(/^(?:hey|hi|so|maybe)[,!]?\s+/,'').replace(/, /g,' '),m);
    if(/^(?:if you're (?:around|free|available)|if you have time) /.test(s)){
      m.free=true;s=s.replace(/^(?:if you're (?:around|free|available)|if you have time) /,'');
    }
    const front=/^over (.+?) ((?:can|could|should|shall) we (?:talk|chat|discuss|go over) .+)$/.exec(s);
    if(front)s=front[2]+' over '+front[1];
    const wh=/^(when|what time|what day) /.exec(s);
    if(wh){m.when=wh[1];s=s.slice(wh[0].length);}
    const head=heads.find(([re])=>re.test(s));
    if(head){
      const intro=s.match(head[0])[0];
      m.who=head[1]||({we:'we',i:'me',you:'you'}[intro.split(' ')[0]]);
      m.modal=head[2];m.question ||= head[3]==='polar';m.negative=head[3]==='negative';m.head=intro.trim();
      s=s.slice(intro.length);
    }
    if(/^(?:not |never |don't |do not |can't |cannot )/.test(s))return;
    if(!m.modal&&head&&/^(?:want to|wanna|would like to|can) /.test(s)){
      m.modal=s.startsWith('can ')?'can':'want';s=s.slice(s.indexOf(' ')+1).replace(/^(?:like )?to /,'');
    }
    if(!m.negative&&m.head==='we'&&s.startsWith('could '))s=s.slice(6);
    if(m.head&&s.startsWith('sit down with you over ')){m.with='you';s=s.slice('sit down with you over '.length);m.for=true;}
    if(s.endsWith(' instead')){s=s.slice(0,-8);m.alternative=true;}
    s=takeDate(s,m).replace(/^to (?=(?:grab|get|meet|have) )/,'');
    // Recover an outer final time only if the complete topic was not
    // already recognised, e.g. "about what happened yesterday".
    if(m.modal==='free'&&s.startsWith('for ')){s=s.slice(4);m.for=true;}
    const link=/ (?:and then |and |& |so (?:that )?we (?:can |could )?|in order to |to |para |y |so we can )(?=(?:(?:you could|just|also) )?(?:chat|talk|catch|catching|discuss|go over|have a chat|ponernos al día|nos ponemos al día|hablar|hablamos|charlar|fill each other in|swap|tell me|hear|a (?:little )?catch)\b)/;
    let purpose=s.match(link),toward=purpose&&s.slice(purpose.index+purpose[0].length).replace(/^(?:just|also|you could) /,'');
    if(purpose)s=s.slice(0,purpose.index);
    const over=/^(.+?) (?:over|while (?:we )?(?:have|grab|get|having|grabbing)|with) (.+)$/.exec(s);
    let implicit=m.for||!head&&(m.question||!!toward)||!!head&&/(?:tomar|por|tomemos|tomamos|quedamos|comer|free for|time for|up for|down for|would you like$|care for|go for|how about|what about)/.test(m.head);
    if(!purpose&&over&&conversation(over[1])){
      toward=over[1];s=over[2];implicit=true;
    }
    if(toward){
      if(m.negative)return;
      m.talk=conversation(toward);
      if(!m.talk&&!/\b(?:happened|went down|events|recently|lately|what|yesterday)\b/.test(toward))
        m.talk=conversation(takeDate(toward,m,true));
      if(!m.talk)return;
    } else if(conversation(s)){
      m.talk=conversation(s);
      return m;
    }
    s=takeDate(s,m,true);

    if(!head&&!implicit&&!toward&&!/^(?:grab|meet|go|get|do|have|stop) /.test(s))return;
    if(!head&&!m.question&&!toward&&/^(?:have|do) /.test(s))return;
    const company=/ (together|with me|with you|with friends|with a friend|with my friends|with our friends|with a couple of friends)$/.exec(s);
    if(company){
      m.company=true;
      m.with=company[1].includes('friend')?'friend':company[1]==='with me'?'me':company[1]==='with you'?'you':'';
      s=takeDate(s.slice(0,company.index),m,true);
    }
    // Leave plain 'drink X' drills with the established subject planner.
    if(!toward&&!company&&/^drink /.test(s))return;
    if(m.with&&m.with===m.who||!toward&&/^(?:i|we|you)$/.test(m.head)&&!m.modal&&/^have /.test(s))return;
    if(s==='algo'&&implicit&&m.head)s=m.head.includes('comer')?'something to eat':'something to drink';
    if(!toward&&!company&&/^(?:can|could) you$/.test(m.head)&&/^(?:grab|get) /.test(s))return;
    m.food=activity(s,implicit);
    if(!m.food)return;

    return m;
  }
  function socialChinese(input,m){
    let s=takeDate(input.replace(/^(?:要不(?!要)|不如)/,'').replace(/[，, ]/g,'').replaceAll('發生','发生').replaceAll('近況','近况').replaceAll('飯','饭').replaceAll('我們','我们').replaceAll('點','点').replaceAll('個','个').replaceAll('嗎','吗').replaceAll('麵','面'),m);
    const who=/^(咱们|我们|你|我)/.exec(s)?.[0]||'';
    if(who)s=who+takeDate(s.slice(who.length),m);
    const intro=/^(咱们|我们|你|我)?(要不要|想不想|可以|能不能)?/.exec(s);
    m.question ||= /要不要|想不想|能不能/.test(intro[0])||/(?:吗|好吗|好不好)$/.test(s);
    m.who=({你:'you',我:'me',我们:'we',咱们:'we'})[intro[1]];
    m.modal=({要不要:'want',想不想:'want',能不能:'can',可以:'can'})[intro[2]];
    s=takeDate(s.slice(intro[0].length),m).replace(/(?:好吗|吗|吧|呗|好不好)$/,'').replace(/^找个地方/,'');
    const together=/^(?:一起|一块儿?)?去?/.exec(s)[0];
    m.company=together.startsWith('一');
    s=s.slice(together.length);
    const ix=s.search(/聊|说说|敘敘舊|叙叙旧|叙旧/);
    if(ix<0){
      if(s==='吃饭'&&!['later','future'].includes(m.time)||s==='喝茶'&&!intro[0])return;
      if(!/^(?:喝|吃)/.test(s)||!together&&!/杯|顿|个|便饭|拿铁|拿鐵|美式/.test(s))return;
      m.food=activity(s,true);
      if(!m.food||!m.time&&!m.question&&!together)return;
      if(!m.who&&m.company)m.who='we';
      return m;
    }
    m.talk=conversation(s.slice(ix));if(!m.talk)return;
    if(ix){m.food=activity(s.slice(0,ix),true);if(!m.food)return;}
    if(!m.food&&!m.talk.words.includes(' '))return;
    if(!m.who&&(m.company||m.food))m.who='we';
    return m;
  }
  function socialPlan(input,lang){
    const body=input.replace(/^[¿¡]/,'').replace(/[?.!。！？]+$/,'').trim();
    if(!body||/[;；。！？?]/.test(body)||!/grab|get |hear (?:how|what)|coffee|latte|americano|espresso|cappuccino|cup|java|joe|tea|boba|beer|drink|lunch|dinner|supper|breakfast|bite|food|something to eat|meal|noodles|ramen|chat|talk|discuss|catch(?:ing)? up|café|tomar|tomamos|charlar|hablar|comer|聊|说说|喝|吃|敘敘舊/.test(body))return;
    const bare={question:/[?？¿]/.test(input)};
    const m=/\p{Script=Han}/u.test(body)?socialChinese(body,bare):socialEnglish(body,bare);
    if(!m)return;
    const cn=lang==='csl', ids=[],roles=[],phrases=[],spelling=[];
    if(m.alternative||m.negative&&m.talk)return;
    const normalize=words=>cn?words.replace(/\bstore\b/g,'@D @I @A @N').replace(/\bhouse\b/g,'home').replace(/\bevent\b/g,'').replace(/\bapprox /g,'').replace(/\bbefore\b/g,'@Q @I @A @N').replace(/\bcold coffee\b/,'ice coffee').replace(/\blater\b/g,'@H @O @U').replace(/\bafter\b/g,'@H @O @U').replace(/\bnext week\b/g,'@X @I @A @ZH @O @U').replace(/\bfree\b/g,'have time'):
      words.replace(/\bevent\b/g,'happen').replace(/\bapprox /g,'').replace(/\bevening\b/g,'night');
    function add(role,words){
      if(!words)return;
      for(const word of normalize(words).trim().split(/\s+/))if(word){ids.push((cn?'cn:':'')+word);roles.push(role);}
    }
    function segment(start,source,[zh,en,es]){
      if(ids.length>start)phrases.push({start,end:ids.length,source,zh,en,es});
    }
    if(m.free){
      add('person','you');add('intent','free');
      segment(0,'if you’re free',['你有空的话','If you’re free','Si tienes tiempo']);
    }
    if(m.time){
      const begin=ids.length;
      add('time',m.time);
      segment(begin,m.date,dateLabel(m.time));
      if(cn&&ids.includes('cn:@D'))spelling.push(['店','shop','DIAN','@D']);
      if(cn&&ids.includes('cn:@Q'))spelling.push(['前','before','QIAN','@Q']);
      if(cn&&ids.includes('cn:@H'))spelling.push(['后','after','HOU','@H']);
      if(cn&&ids.includes('cn:@X'))spelling.push(['下周','next week','XIA ZHOU','@X']);
    }
    const start=ids.length;
    const group=!m.negative&&(m.who==='we'||!!m.with||m.company||m.who!=='me'&&(m.question||!!m.when));
    add('person',m.who||(!m.head&&group?'we':''));
    if(m.negative)add('denial','not');
    add('intent',m.modal?.replace(/^not ?/,''));
    if(m.with&&m.with!==m.who)add('person',m.with);
    if(group)add('company','together');
    if(m.food){
      const words=m.food.words.split(' ');
      if(words.length===2&&m.time?.split(' ').includes(words[0]))words.shift();
      add('action',words.shift());add('object',words.join(' '));
      if(m.food.item){
        const {item,direct}=m.food;
        if(direct&&(cn?['dumpling','baozi']:['pasta','sandwich']).includes(direct))add('object',direct);
        else{
          const name=item.toUpperCase();
          const letters=[...name.replaceAll(' ','')].map(x=>'@'+x);
          add('object',letters.join(' '));
          spelling.push([item,item,name,letters[0]]);
        }
      }
      const [z,e,es]=m.food.label;
      segment(start,m.food.source,group?['一起'+z,e+' together',es+' juntos']:m.food.label);
    }
    if(m.talk){
      const begin=m.food?ids.length:start;
      add('action','chat');add('topic',m.talk.words.slice(5));
      const gloss=cn&&m.talk.words.includes('recent event')?['聊近况','Catch up on recent news','Hablar de las novedades']:m.talk.label;
      segment(begin,m.talk.source,gloss);
    }
    if(m.when){
      const first=ids.length;add('question',cn?'what time':'when');
      segment(first,m.when,['什么时候','When','Cuándo']);
    }
    if(ids.length<2||cn&&m.talk?.words==='chat event')return;
    if(m.negative)return {ids,roles,spelling,kind:'negative'};
    return {ids,roles,phrases,spelling,kind:m.when?'wh':m.question?'polar':m.time?'time':'plain',
      outing:m.food?.type||'chat',choices:[]};
  }

  // Keep the native camera and the separate 3D studio on the same facial cue.
  // A cue must belong to the exact newly planned sequence, not the previous query.
  window.signloomOutingCue=(ids,lang)=>{
    const grammar=window.signloomGrammar;
    if(!grammar?.outing||grammar.roles.length!==ids.length)return;
    if(ids.some(id=>id.includes('@')))return;
    if(grammar.kind==='wh'&&ids.includes(lang==='csl'?'what':'when'))return {example:'什么时候？'};
    if(grammar.kind==='polar'&&!ids.includes('not'))return {example:'可以吗？'};
    if(grammar.phrases&&!ids.includes('not'))return {example:'我们一起聊聊。'};
  };
  window.signloomCueForm=(_,ids,lang)=>window.signloomOutingCue(ids,lang);

  function single(raw,lang){
    if(raw.length>300)return;
    const input=raw.normalize('NFKC').toLowerCase().trim().replace(/[’‘]/g,"'").replace(/\s+/g,' ').replace(/([\p{Script=Han}]) (?=\p{Script=Han})/gu,'$1');
    const request=input.replace(/^(?:(?:我)?想(?:要)?(?:说|說|打出[来來]|打出|[输輸]入|表达|表達)(?:的是)?(?:或者想打出[来來])?|(?:请问|請問)?(?:怎么|怎麼|如何)(?:用手[语語])?(?:说|說|表达|表達))[:：,， ]*(?=(?:我们|我們|咱们|[你我]|什[么麼]|啥[时時]|哪天|几时|何时|出去|周末|明天))/u,'');
    if(/^(?:i'm starving|i am starving|i'm hungry|我饿了)$/.test(request))return {ids:lang==='asl'?['me','hungry']:['cn:me','cn:hungry'],roles:['person','action'],kind:'plain'};
    if(lang==='asl'&&/^(?:what (?:has )?happened|what's happened)(?: (?:recently|lately|yesterday|last night))?[?.!]*$/.test(request)){
      const time=request.includes('yesterday')?'yesterday':request.includes('last night')?'yesterday night':/recently|lately/.test(request)?'recent':'';
      const ids=[...time.split(' ').filter(Boolean),'happen','what'];
      return {ids,roles:ids.map(i=>i==='what'?'question':i==='happen'?'action':'time'),kind:'wh'};
    }
    const offer=/^(?:would you like|do you want) (?:a |an |some )?(iced |hot )?(coffee|tea)\??$/.exec(request);
    if(offer){
      const ids=['you','want',offer[1]&&(offer[1]==='iced '?(lang==='asl'?'cold':'ice'):'hot'),offer[2]].filter(Boolean);
      return {ids:ids.map(id=>lang==='asl'?id:'cn:'+id),roles:ids.map((id,i)=>i===0?'person':i===1?'intent':'object'),kind:'polar'};
    }
    const social=socialPlan(request,lang);
    if(social)return social;
    if(request.length>100)return;
    const outing=planOuting(request,lang);
    if(outing)return outing;
    const frame=meaning(input.replace(/^我想(?=[你他她](?:今天|明天|下午|晚上|周.|现在|能|可以|来|去|早点|帮|陪|等|休息|回家))/,'我希望'));
    if(frame)return realize(frame,lang);
  }
  // Expose the original text of unparsed clauses to the caller's normal
  // lookup/spelling pipeline. Never return a truncated timeline.
  function splitMeeting(body,lang){
    if(/^(?:would you like|do you want) (?!to )/i.test(body))return;
    if(body.length>300||!/\b(?:grab|coffee|latte|bite|dinner|breakfast|lunch|tea|meet|cappuccino|drinks|boba|meal)\b/i.test(body)||
        /\b(?:not|no|never|without|don['’]?t|can['’]?t|cannot|wouldn['’]?t|instead of|neither|nor|or|unless|skip)\b/i.test(body))return;
    const safe=/\s+(?=(?:and\b|to (?:talk|discuss|chat|meet|see|plan|work|study|catch)\b|about\b|before\b|after\b|at\b|near\b|instead\b|on the way\b|with\b|for (?:lunch|breakfast|dinner)\b|in (?:the|a)\b))/gi;
    for(const sep of [...body.matchAll(safe)].reverse().slice(0,12)){
      const first=body.slice(0,sep.index),tail=body.slice(sep.index+sep[0].length);
      const plan=single(first,lang);
      if(!plan?.phrases||!plan.ids.some(k=>/(?:^|:)(?:drink|eat)$/.test(k)))continue;
      return [{text:first,plan},{text:tail}];
    }
  }
  function clauses(raw,lang){
    if(raw.length>400)return;
    const body=lessonCore(raw);
    if(/[“”「」"]/.test(body))return;
    const fields=body.split(/([,，;；。！？!?]+|\.(?=\s|$))/u);
    const chunks=[];
    for(let i=0;i<fields.length;i+=2){
      let text=fields[i].trim();
      if(!text)continue;
      if(/^[,，]$/.test(fields[i+1])&&calendar.has(text.toLowerCase())&&fields[i+2]?.trim()){
        text+=', '+fields[i+2].trim();
        i+=2;
      }
      const sep=fields[i+1]||'';
      if(/[?？]/.test(sep))text+='?';
      chunks.push({text,plan:single(text,lang)});
    }
    if(chunks.length>1&&chunks.some(c=>c.plan))return chunks;
    if(chunks.length===1&&!chunks[0].plan)return splitMeeting(chunks[0].text,lang);
  }
  function sentence(raw,lang){
    if(raw.length>400)return;
    const full=single(lessonCore(raw),lang);
    if(full)return full;
    const chunks=clauses(raw,lang);
    if(!chunks?.every(c=>c.plan))return;
    const ids=chunks.flatMap(c=>c.plan.ids);
    if(ids.length>100)return;
    return {ids,roles:chunks.flatMap(c=>c.plan.roles),kind:'compound'};
  }
  sentence.clauses=clauses;
  return sentence;
})();
void 0;
