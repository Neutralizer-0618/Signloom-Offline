// Local lesson planner. The two languages share text, never handshape IDs.
// Study sequences describe the concepts to practise, not certified translations.
window.installSignloomSearch = function (items, forms, phrases, catalog) {
  const norm = value => value.normalize('NFKC').toLowerCase().replace(/[’‘]/gu,"'").replace(/\s+/gu,' ').trim();
  const head = value => norm(value).replace(/[\s.!?,;、。]+$/gu,'');
  const edge = c => /[a-z0-9'_]/i.test(c||'');
  // Protect the built-in bilingual exercises and time-aligned facial cues.
  const lessons=new Set(catalog.filter(x=>!x.signID).flatMap(x=>[head(x.zh),head(x.en)]));
  const banks = {};
  const vocab = {asl:new Map(),csl:new Map()};
  const selected = new Map(items.map(x=>[x.id,x]));
  function index(bank,s,plan,priority) {
    const k=head(s);
    if (!k) return;
    const prior=bank.get(k);
    if(!prior || prior.priority<priority) bank.set(k,{plan,priority});
    else if(prior.priority===priority && String(prior.plan)!==String(plan)) bank.set(k,{plan:null,priority});
  }
  for (const row of items) if(row.shelf==='vocabulary') {
    for(const s of [row.zh,row.en,...row.aliases]) {
      const k=head(s);
      for(const [language,index] of Object.entries(vocab)) {
        if(!row.language || row.language===language)index.set(k,index.has(k)&&index.get(k)!==row?null:row);
      }
    }
  }
  for(const lang of ['asl','csl']){
    const prefix=lang==='asl'?'':'cn:';
    const dict=new Map(), examples=new Map();
    function register(text,ids,priority=3) {
      const plan=ids.split(' ').map(x=>prefix+x);
      for (const value of text.split('|')) index(dict,value,plan,priority);
    }
    for(const [key,values] of Object.entries(forms)) {
      if(key.startsWith('sign.cn:')!==(lang==='csl')) continue;
      for(const value of values) index(dict,value,[key.slice(5)],1);
    }
    for (const row of items) {
      if(row.plan) for (const v of [row.zh,row.en,...row.aliases]) index(examples,v,row.plan[lang],4);
      if(row.language===lang && row.signID) {
        for(const v of [row.zh,row.en]) index(dict,v,[row.signID],2);
      }
    }
    for(const [subject,action] of [['雨','rain'],['雪','snow']]) {
      const wet=action+'ing';
      for (const tail of ['继续下','继续下去','接着下','一直下','一直在下','下个不停','下個不停','持续下','持续不断','不停的下','不停地下','不停下','下不停','不停地在下','还在下','還在下','不要停','别停','一直下下去','不要停下来','下个没完']) {
        register(subject+tail,action+' continue');
      }
      for (const pre of ['不停地','不停的','不停','一直在','一直','一直不停地','继续','還在','持续','还在']) register(pre+'下'+subject,action+' continue');
      register('it keeps '+wet+'|it continues to '+action+'|it will keep '+wet+"|it doesn't stop "+wet+'|it never stops '+wet+'|the '+action+' keeps falling|the '+action+' never stops|it keeps on '+wet,action+' continue');
      register('it '+action+'s'+'|it will '+action+'|it is '+wet+"|it's "+wet+'|下'+subject,action);
      register('it does not '+action+"|it doesn't "+action+"|it won't "+action+'|不要下'+subject+'|别下'+subject+'|不下'+subject,'not '+action);
      register(subject+'不再下|'+subject+'不再下了|'+subject+'别再下了|'+subject+'不要再下了|'+subject+'停下了',action+' stop');
      register(subject+'不要下|'+subject+'别下','not '+action);
      register(subject+'停了|'+subject+'停下来|'+subject+'停下來|'+subject+'停|the '+action+' stops|it stops '+wet+'|it stopped '+wet, action+' stop');
    }
    register('我希望|我盼望|我盼着|我期盼'+"|i hope that|i hope|i'm hoping|i am hoping",'me hope');
    register('希望|但愿|盼望|期盼|盼着|hope|hope that|hoping','hope');
    register('不希望|并不希望|並不希望|不盼望','not hope');
    for (const [text,ids] of Object.entries(phrases[lang])) register(text,ids,2);
    register('希望能|希望可以','hope can');
    register('出太阳|出太陽|有太阳|有太陽|晴天|sunny|the sun comes out','sun',5);
    if(lang==='asl') register('不太能','not @R @E @A @L @L @Y can',4);
    if(lang==='asl') register('别放|不要放|别加|不要加|do not add',"not @A @D @D",5);
    register('想跟你聊聊|想跟你唠唠嗑|想和你聊天|想和你聊聊天|想跟你聊一聊|想和你唠嗑|want to chat with you|would like to chat with you','want you together chat');
    register('能帮个忙|能幫個忙|能帮忙|can you help|could you help','you can help');
    register('聊一会儿|聊一会|说说话|聊会天|聊聊天|唠嗑|唠唠嗑|聊两句|聊一聊','chat');
    register('喝点|喝點|喝一点|喝一點','drink little');
    register("我想要|i'd like to|i'd like|i would like to|i would like",'me want');
    register("let's|let us",'we');
    register("would you like to|would you like|do you want to|do you want",'you want');
    register('我想念','me miss',2);
    register('外套|外衣','coat',2);
    register('这儿|这里|這兒|這裡','here',2);
    register('在哪里|在哪裡|在哪儿|在哪边|在哪邊|在哪里呢|在哪儿呢|where is|where are','where',2);
    register('有空吗|free time','free',2);
    register('洗个手|洗一下手|wash our hands|wash my hands|wash your hands','washHands',2);
    register('我希望|i hope','me hope');
    register('还没停|還沒停','notyet stop',2);
    register('不要停|别停|do not stop|don\'t stop','not stop',2);
    register('见个面|见个面吧|碰个面|见一面|見個面|meet up',lang==='asl'?'meet':'meetOnce');
    register('多喝点|多喝點|多喝一点|多喝一點|多喝|drink more','drink more');
    register('已经到|已經到|已经到达|已經到達|到了|到达了','arrive',2);
    register('在外面|外面|外边|外邊|outside','out',2);
    register('看得见|看得見|can see','can see',2);
    register('想买点|想買點','want buy little',2);
    register('想试试|想試試',lang==='asl'?'want try':'want tryOn',2);
    register('让我们|讓我們|let us',"we",2);
    register('打慢点|打慢一點|慢点打|打慢一点|sign slowly|sign slower|sign more slowly','sign slow');
    register('有点儿|有一點點|有一点点|有點兒|稍微|a little bit|a little','little');
    register('放松一下|放鬆一下',lang==='asl'?'relax':'rest');
    register('take a rest|rest a bit|歇一会儿|歇一會兒|休息一会儿|歇一歇','rest');
    register('坐一会儿|坐一會兒|坐会儿','sit',2);
    register('能帮个忙吗|能幫個忙嗎|能帮我个忙吗','can help me',2);
    register('睡得好|sleep well|slept well','sleep good',2);
    // Use the surrounding verb or noun to disambiguate short informal fragments.
    if(lang==='asl'){
      // Explicit interval keeps RESERVE and a following unknown word (e.g. FLIGHT)
      // in separate practice loops. The library's BOOK sign is for a printed book.
      register('reserve','@R @E @S @E @R @V @E');
      register('这家店的面条|这家店的面|这家店里的面','this store noodles',5);
      register('店的面|店的面条|店里的面|店里的面条','store noodles');
      register('在看什么剧|看什么电视剧|在追什么剧','see @S @E @R @I @E @S what');
      register('替你|为你','@F @O @R you',2);
      register('也来|也过来','@A @L @S @O come');
      register('这趟车|这班车','this car');
      register('到机场|去机场','go @A @I @R @P @O @R @T');
      register('在下一站|下一站','next @S @T @O @P');
      register('怎么打你的名字|怎么打你的姓名','how sign your name');
      register('打得太快|打太快|打得太快了|打太快了','sign @T @O @O @F @A @S @T',5);
      register('自己试试|自己试一下','@M @Y @S @E @L @F try',2);
      register('把刚才那句|把刚才的话','@T @H @A @T @L @A @S @T @P @H @R @A @S @E');
      register('听说明早|听说明天早上','@H @E @A @R @D tomorrow morning');
      register('要是周日天晴|如果周日天晴','@I @F sunday sun');
      register('就去公园|去公园','go @P @A @R @K');
    }
    register("the rain's letting up|the rain is letting up|rain is letting up",'rain little');
    const byStart=new Map();
    for(const [s,{plan,priority}] of dict) if(plan) {
      if(!byStart.has(s[0])) byStart.set(s[0],[]);
      byStart.get(s[0]).push({s,plan,priority});
    }
    if(lang==='asl')for(const row of items)for(const s of row.chunks||[]){
      if(s.length<2 || dict.has(s)) continue;
      const plan=row.en.toUpperCase().match(/[A-Z]/g).map(x=>'@'+x);
      if(!byStart.has(s[0]))byStart.set(s[0],[]);
      byStart.get(s[0]).push({s,plan,priority:0,spelling:row.en});
    }
    if(lang==='asl')for(const [s,word] of Object.entries(phrases._spell||{})){
      if(s.length<2||dict.has(s))continue;
      const plan=word.toUpperCase().match(/[A-Z]/g)?.map(x=>'@'+x);
      if(!plan)continue;
      if(!byStart.has(s[0]))byStart.set(s[0],[]);
      byStart.get(s[0]).push({s,plan,priority:0,spelling:word});
    }
    for(const matches of byStart.values()) matches.sort((a,b)=>b.s.length-a.s.length);
    banks[lang]={byStart,examples};
  }
  function spell(item,lang,table) {
    const cn=lang==='csl';
    const letters=cn?item.pinyin.match(/ZH|CH|SH|NG|V|[A-Z]/g):item.en.toUpperCase().match(/[A-Z]/g);
    if(!letters?.length) return null;
    const ids=letters.map(l=>(cn?'cn:@':'@')+(l==='V'&&cn?'UE':l));
    if(!ids.every(k=>Object.hasOwn(table,k))) return null;
    const spelling=cn?item.pinyin.replaceAll('V','Ü'):item.en.toUpperCase();
    window.signloomSpelling=item.zh+' · '+item.en+' → '+spelling;
    return {ids,labels:ids.map(id=>table[id].label),groups:[],note:'',
      spans:[{zh:item.word,en:item.en,spelling,ids,start:0,end:ids.length}]};
  }
  const gaps=out=>out.ids.filter(x=>!x).length;
  const spelled=out=>out.ids.filter(x=>x?.includes('@')).length;
  const usable=out=>out.ids.length && !gaps(out) && !spelled(out);
  function aslReading(text){
    // Interpret 订 + table as a reservation. 张 is a counter here. Keep
    // the actual quantity and any outer negation in the original clause.
    text=text.replace(/(?:[预預]?[订訂]|[预預]定|\breserve\s*)(?:([一二两兩三四五六七八九十0-9]+)[张張])?(?:餐桌|桌子)/gu,
      (_,count)=>' reserve '+(count?count.replace('兩','两')+' ':'')+'桌子 ');
    // Keep "drinking water" as the noun by default (e.g. "I need drinking water").
    // Keep LIKE for preference. The copula distinguishes "I'm like you" from "I like you".
    const be=/\b(?:am|is|are|was|were|been|isn't|aren't|wasn't|weren't|i'm|you're|we're|they're|he's|she's) (?:i |you |we |they |he |she )?(?:not )?(?:still |now |just |exactly )?$/u;
    return text
      .replace(/\b(?:drinking water|(?:like|similar to)(?= (?:me|you|him|her|them|us|my|your|our|his|their)\b))\b/gu,
        (word,at)=>{
          const lead=text.slice(0,at);
          if(!be.test(lead))return word;
          if(word!=='drinking water')return 'same';
          if(/\b(?:this|that|there|it|here) (?:is|was|isn't|wasn't) (?:not )?$/u.test(lead))return word;
          return 'drink water';
        })
      .replace(/\b(?:glasses|cups) of (?=(?:(?:hot|cold|iced|red|white|orange|apple) )?(?:water|tea|coffee|milk|juice|beer|wine|lemonade)\b)/gu,'cups ')
      .replace(/\b(?:book|booked|booking|books) (?=(?:me |us )?(?:(?:a|an|the|our|my|your|two|three|\d+) )?(?:tables?|rooms?|flights?|hotels?|tickets?|seats?|appointments?|(?:train|plane|bus) tickets?)\b)/gu,'reserve ')
      .replace(/\b(?:gave|giving|gives) (me|you)\b/gu,'give $1')
      .replace(/\b(he|she)'s (?=(?:not )?(?:still |now |just |exactly )?(?:drink water|same|give (?:me|you))\b)/gu,'$1 is ')
      .replace(/\b(we|they)'re (?=(?:not )?(?:still |now |just |exactly )?(?:drink water|same|give (?:me|you))\b)/gu,'$1 are ');
  }
  window.signloomPlan=(raw,lang,base,parse,table,dialogue)=>{
    window.signloomChanges=[];
    const chosen=selected.get(window.signloomEntry);
    if(window.signloomLiteral || !banks[lang])return base;
    let normalized=norm(raw);
    const key=head(raw), {byStart,examples}=banks[lang];
    const valid=ids=>ids?.length && ids.every(id=>Object.hasOwn(table,id)&&id.startsWith('cn:')===(lang==='csl'));
    const direct=ids=>({ids,labels:ids.map(k=>table[k].label),spans:[],groups:[],note:''});
    const explain=(from,ids)=>({from,zh:ids.map(k=>table[k].label).join(' · '),en:ids.map(k=>table[k].en||table[k].label).join(' · ')});
    if(chosen?.shelf==='vocabulary')return spell(chosen,lang,table)||base;
    // Never feed spatial 'down' to the legacy substring matcher. 下 also appears in
    // 一下, 下班, 下一站, 下雨 and 写下来. Only the sentence planner sees these contexts.
    if(/^(?:下|朝下|往下|向下|下降|下方|down|downwards?|descend|descending)$/.test(key)) {
      const id=(lang==='csl'?'cn:':'')+'descend';
      if(valid([id]))return direct([id]);
    }
    const continuous=/^(?:(我)?(希望|盼望|期盼))?(能|可以)?(不停[的地]?|一直|继续|持续)(下)?$/.exec(key);
    if(continuous && (continuous[5]||!continuous[2]&&!continuous[3])){
      const ids=[continuous[1]&&'me',continuous[2]&&'hope',continuous[3]&&'can',continuous[5]&&'descend','continue']
        .filter(Boolean).map(id=>(lang==='csl'?'cn:':'')+id);
      if(valid(ids)){
        window.signloomChanges=[explain(raw,ids)];
        return direct(ids);
      }
    }
    const form=window.signloomSentence(normalized,lang);
    if(form && valid(form.ids) && form.ids.length>1){
      const curated=chosen?.plan?.[lang]||examples.get(key)?.plan||((dialogue||lessons.has(key))?base.ids:null);
      // Never overwrite a reviewed contrast, dictionary selection, or dialogue.
      if(!curated || form.ids.join(' ')===curated.join(' ') || form.choices?.includes(window.signloomSense)) {
        window.signloomGrammar={kind:form.kind,roles:form.roles};
        if(form.phrases)window.signloomGrammar.phrases=form.phrases;
        if(form.outing) Object.assign(window.signloomGrammar,{outing:form.outing,choices:form.choices});
        if(!curated||chosen?.plan||examples.has(key)){
          window.signloomChanges=[explain(raw,form.ids)];
          const row=direct(form.ids);
          for(const [zh,en,spelling,first] of form.spelling||[]){
            const start=row.ids.indexOf((lang==='csl'?'cn:':'')+first);
            const end=start+spelling.replaceAll(' ','').length;
            if(start>=0)row.spans.push({zh,en,spelling,ids:row.ids.slice(start,end),start,end});
          }
          return row;
        }
        return base;
      }
    }
    if(dialogue && !chosen?.plan)return base;
    const example=(chosen?.plan?.[lang] || examples.get(key)?.plan);
    if(valid(example)) {
      window.signloomChanges=[explain(raw,example)];
      return direct(example);
    }
    if(lessons.has(key))return base;
    // Explicit introductions take priority over words that can also be given names.
    const intro=/^(?:我的?名字(?:叫|是)|我叫|my name(?:'s| is)|call me)\s*([a-z]+(?:[ -][a-z]+)?)$/u.exec(key);
    if(intro && !/^(?:a |an |the )/.test(intro[1]))return parse('我叫 '+intro[1].toUpperCase(),lang);
    // Names, quoted material, disjunctions and unfamiliar words must remain visible.
    if(!key || normalized.length>400 || /(?:我叫|名字叫|名字是|姓名|my name(?:'s| is)|call me |named |[“”「」"])/u.test(normalized))return base;
    // Resolve context-sensitive word senses before the general lookup. A fully signed literal
    // reading can still be wrong (e.g. eyewear, affection, or a printed book).
    // Reparse the whole clause to keep negation, quantity and time in context.
    if(lang==='asl'){
      const reading=aslReading(normalized).trim();
      if(reading!==normalized){
        const parsed=parse(reading,lang);
        if(valid(parsed.ids)){
          base=parsed;
          normalized=reading;
          window.signloomChanges=[explain(raw,parsed.ids)];
        }
      }
    }
    // Only fold classifiers in context. Never remove a number, negation or a name.
    const original=normalized;
    // Keep proper nouns in store names and personal messages as letters.
    const store=/^(?:我想在([a-z]+)买手机|i want to buy a phone at ([a-z]+))$/.exec(key);
    const send=/^(?:可以给([a-z]+)发个(?:message|消息|短信)吗|can you send ([a-z]+) a message)$/.exec(key);
    if(store||send){
      const hit=store||send, name=(hit[1]||hit[2]).toUpperCase(), cn=lang==='csl', prefix=cn?'cn:':'';
      const spelled=[...name].map(c=>prefix+'@'+c);
      const start=store?['me','want']:['you','can'];
      const end=store?['buy',cn?'mobile':'phone']:['textMessage'];
      const list=[...start.map(k=>prefix+k),...spelled,...end.map(k=>prefix+k)];
      if(valid(list)&&name.length<=22){
        const out=direct(list);
        out.spans=[{zh:name,en:name,spelling:name,ids:spelled,start:start.length,end:start.length+spelled.length}];
        window.signloomChanges=[explain(name,spelled)];
        return out;
      }
    }
    const compact=normalized
      .replace(/(我|你|他|她)有点困(?=[，,。.!?]|$)/gu,'$1,一点,困')
      .replace(/(帮我|帮你|请|我|你)把(?=[你我他窗门书车水包钥饭衣鞋伞])/gu,'$1,')
      .replace(/(带伞|带雨伞|吃饭|喝水|到家|下班)了没(?=[?？。!]|$)/gu,'$1吗')
      .replace(/(还|還)在(等|看|学|吃|想|玩|走)/gu,'$1$2')
      .replace(/(想|要|来|在)看什么书/gu,'$1读书,什么')
      .replace(/(她|他|你|我|们|在)家[的]?([猫狗])/gu,'$1家,$2')
      .replace(/(狗|猫|你|他|她)叫什么名字/gu,'$1,名字,什么')
      .replace(/(买|買)点(?=[鱼肉蔬菜])/gu,'$1一点')
      .replace(/(再)(?:慢慢地|慢慢|慢一点|慢点)打(?:手语)?(?:一次|一遍)/gu,'手语,慢,重复')
      .replace(/(在)?(地铁站|公交站|学校|商场|公司|医院|图书馆)(门口|入口)/gu,'$2,$3')
      .replace(/(我|你|他|她|们)在(?=等|读|找|写)/gu,'$1')
      .replace(/(买|穿|要)(?:一)?双(?=[红黄绿蓝黑白新]色?的?鞋)/gu,'$1')
      .replace(/^(what)'s (?=your |my |his |her )/gu,'what is ')
      .replace(/(那)(?:顶|頂|条|條|个|個|件|双|雙)(?=[红蓝白黑帽衣裙裤衬鞋大外袜])/gu,'$1')
      .replace(/(?:睡得很好|睡得真好)/gu,lang==='asl'?'睡得好':'睡觉,很,好')
      .replace(/(放哪儿|放哪裡|放哪里)了/gu,'$1')
      .replace(/(在哪儿|哪儿)了/gu,'$1')
      .replace(/(?:改天|改日)(?=一起|我们|再)/gu,lang==='asl'?'another day,':'改天,')
      .replace(/(到(?:家|学校|公司|车站|医院|图书馆))了(?=。|,|$)/gu,'$1')
      .replace(/(吗|嗎|呢|吧|啊|啦|呀)(?=[。.!?，,]|$)/gu,'')
      .replace(/(买|買|穿|换|要|拿)(?:一)?(?:件|条|條|张|張|双|雙|顶|頂|个|個)(?=新?[衬襯衣桌票裤褲袜襪鞋帽裙大外颜顏包])/gu,'$1')
      .replace(/([一二三四五六七八九两兩0-9])(?:把|只|隻|顶|頂)(?=雨伞|雨傘|伞|傘|小?猫|小?狗|帽)/gu,'$1')
      .replace(/(买|買)点(?=苹果|水果|蔬菜|水|饮料|吃的)/gu,'$1一点')
      .replace(/(换|换一|换个|換個)颜色/gu,'换颜色')
      .replace(/(今天|昨天|明天)?(下雨|下雪|刮风|迟到|到了|贵|冷|热|大|小|累|饿|贵|渴|到家)了(?=[。.!?，,]|$)/gu,'$1$2')
      .replace(/(每天|每天早上|每天下午|每天晚上)(?:都)/gu,'$1')
      .replace(/每天(早上|晚上|下午)/gu,'每天,$1')
      .replace(/(等我|帮我|幫我)一下/gu,'$1')
      .replace(/吃饭前/gu,'吃饭之前')
      .replace(/(在)(房间|房間|家|学校|學校|图书馆|商场)(?:里|裡)/gu,'$2里面')
      .replace(/(猫咪|猫|狗|书|包)在(桌子|床|桌)上/gu,'$1,$2,上面')
      .replace(/(帮我|幫我)?点个餐/gu,'$1点菜')
      .replace(/(?:在这儿|在这里)(?=等)/gu,'这里')
      .replace(/\bi've been\b/gu,'i have been')
      .replace(/\bit(?:'s| was| is)(?= (?:really |so |very |a little )?(?:cold|hot|windy|sunny|warm|my ))/gu,'')
      .replace(/\b(?:will it be|is it|it will be) (?=sunny|windy|cold|hot|warm|cloudy)/gu,'')
      .replace(/\bit snowed\b/gu,'snow')
      .replace(/\bit rained\b/gu,'rain')
      .replace(/\b(mom|dad|mother|father|brother|sister)'s (?=birthday)/gu,'$1 ')
      .replace(/\b(?:did|do|does) (?=i |you |we |the )/gu,'')
      .replace(/\bon (?=(?:sun|mon|tues|wednes|thurs|fri|satur)day\b)/gu,'')
      .replace(/\b(to|and) (?=(?:meet|see|buy|wash|read|walk|drink|eat|learn|play|practice|wear|go|take)\b)/gu,'')
      .replace(/\b(?:new )?pair of (?=socks|pants|shoes|glasses|gloves)/gu,m=>m.startsWith('new')?'new ':'')
      .replace(/\b(?:cup|glass) of (?=(?:hot |cold |iced )?(?:tea|coffee|water|milk)\b)/gu,'cup ')
      .replace(/\b(come|walk|subway|go|ride|bus|train) to (?=work|the |school|my )/gu,'$1 ')
      .replace(/\bwhat (?:type of |kind of )?([a-z]+) would you like to /gu,'what $1 you want ')
      .replace(/\b(?:an|a) (?:piece of )?clothing\b/gu,'clothes')
      .replace(/\b(?:it|you) will (?:be )?(?=rain|snow)/gu,m=>m.startsWith('it')?'':m)
      .trim();
    const worth=(x,y)=>x.ids.length && (gaps(x)<gaps(y)||gaps(x)===gaps(y)&&spelled(x)<spelled(y));
    const simplified=compact!==original && !usable(base) ? parse(compact,lang) : null;
    if(simplified && worth(simplified,base)){
      base=simplified;
      normalized=compact;
      window.signloomChanges=[{from:raw,zh:compact,en:compact}];
    }
    const parts=[], changes=[];
    let start=0, force=false;
    function unchanged(end) {
      const value=normalized.slice(start,end).trim();
      if(/^(?:吗|嗎|呢|吧|啦|啊|呀|了)[?!.。]*$/.test(value))return;
      if(!/[\p{L}\p{N}@]/u.test(value)) return;
      const out=parse(value,lang);
      if(out.ids.length) parts.push(out);
      else if(!/^(?:吗|嗎|了|呢|呀|啊|啦|吧|的|地|to|it|is|on|a|the)[?!.。]*$/u.test(value))parts.push({ids:[null],labels:[value]});
    }
    for(let i=0;i<normalized.length;) {
      const hit=byStart.get(normalized[i])?.find(({s})=>normalized.startsWith(s,i) &&
        !(edge(s[0])&&edge(normalized[i-1])) && !(edge(s.at(-1))&&edge(normalized[i+s.length])));
      if(!hit||!valid(hit.plan)){i++;continue;}
      const {s,plan,priority,spelling}=hit;
      if(spelling && (!gaps(base)||usable(parse(s,lang)))) {i+=s.length;continue;}
      if(key!==s && /^(?:希望|我希望|我想念|不希望|我想要|下雨|下雪)$/.test(s) && /^[工市街路站村庄山区县]/.test(normalized.slice(i+s.length))) { i+=s.length; continue; }
      if(priority<3 && key!==s && usable(base)){i+=s.length;continue;}
      unchanged(i);
      let piece=direct(plan);
      const firstLetter=plan.findIndex(k=>k.includes('@'));
      if(firstLetter!==-1){
        const ids=plan.filter(k=>k.includes('@')), label=ids.map(k=>k.split('@').at(-1)).join('');
        piece.spans=[{zh:s,en:label.toLowerCase(),spelling:label,ids,start:firstLetter,end:firstLetter+ids.length}];
      }
      if(spelling){
        // Keep an available sign when a compound has just one unknown concept.
        const partial={
          'bring umbrella':['@BRING','umbrella'], 'take a bag':['@TAKE','bag'],
          'did not see clearly':['not','see','@CLEARLY'], 'see clearly':['see','@CLEARLY'],
          'cannot see clearly':['not','can','see','@CLEARLY'],
          'cannot find':['not','can','@FIND']
        }[spelling];
        if(partial){
          const ids=[],spans=[];
          for(const part of partial) {
            if(!part.startsWith('@')){ids.push(part);continue;}
            const letters=[...part.slice(1)].map(k=>'@'+k), start=ids.length;
            ids.push(...letters);
            spans.push({zh:s,en:part.slice(1).toLowerCase(),spelling:part.slice(1),ids:letters,start,end:ids.length});
          }
          piece={...direct(ids),spans};
        } else piece.spans=[{zh:s,en:spelling,spelling:spelling.toUpperCase(),ids:plan,start:0,end:plan.length}];
      }
      parts.push(piece); start=i+=s.length;
      if(priority>=2 || key===s)force=true;
      const letters=piece.spans.map(v=>v.spelling).join(' · ');
      changes.push(letters?{from:s,zh:'含指拼 '+letters,en:'Includes spelling '+letters}:explain(s,plan));
    }
    if(changes.length) {
      unchanged(normalized.length);
      const out={ids:[],labels:[],groups:[],spans:[],note:''}, notes=new Set();
      for(const part of parts) {
        const offset=out.ids.length;
        out.ids.push(...part.ids);out.labels.push(...part.labels);
        for(const field of ['groups','spans'])for(const item of part[field]||[])out[field].push({...item,start:item.start+offset,end:item.end+offset});
        if(part.note)notes.add(part.note);
      }
      out.note=[...notes].join('。');
      const lostNegation=base.ids.some(x=>/^(?:cn:)?(?:not|never|notyet)$/.test(x)) &&
        !out.ids.some(x=>/^(?:cn:)?(?:not|never|notyet)$/.test(x)) &&
        !changes.some(c=>/不停|不要停|never stops|doesn't stop/.test(c.from));
      if (!lostNegation && out.ids.length && out.ids.length<=100 &&
          (gaps(out)<gaps(base) || (!gaps(out) && (force||spelled(out)<spelled(base))))) {
        if(out.ids.join(' ')!==base.ids.join(' ')||changes.some(c=>head(c.zh)!==key&&head(c.en)!==key))window.signloomChanges=window.signloomChanges.concat(changes);
        if(!gaps(out))return out;
        base=out;
      }
    }
    const word=vocab[lang].get(key);
    // Fill only exact gaps with an explicit, auditable English spelling.
    // Nulls outside this small list remain visible. Do not guess by character.
    if (lang==='asl' && gaps(base)) {
      const fallback=new Map(Object.entries({'困':'sleepy','太':'too','清':'clearly','最后':'last','手势':'gesture','那个':'that','已经':'already','已經':'already','放':'put','外面':'outside','但是':'but','可是':'but','那':'that','改天':'another day','另一天':'another day','太':'too','很':'very','还是':'or','還是':'or','或者':'or','一些':'some','其他':'other','更多':'more','常常':'often','应该':'should','应该要':'should','仍然':'still','以后':'later','除了':'except','另外':'another','特别':'especially','最':'most','重要':'important','如果':'if','因为':'because','所以':'so','正在':'currently','手机':'phone','充电':'charge','电池':'battery','电梯':'elevator','钥匙':'key','洗衣机':'washing machine','下班':'after work','凉快':'cool','电车':'tram','消息':'message','顺便':'by the way','可惜':'unfortunately','没空':'busy','害羞':'shy','午睡':'nap','迟到':'late','见面':'meet','大概':'about','陪':'accompany'}));
      const out={...base,ids:[],labels:[],spans:[],groups:[]}, at=[];
      for(const [idx,id] of base.ids.entries()) {
        const zh=base.labels[idx],en=!id&&fallback.get(zh);
        at.push(out.ids.length);
        if(!en){out.ids.push(id);out.labels.push(zh);continue;}
        const spelling=en.toUpperCase(), ids=[...spelling.replaceAll(' ','')].map(c=>'@'+c);
        if(!valid(ids))return base;
        out.ids.push(...ids);out.labels.push(...ids.map(k=>table[k].label));
        out.spans.push({zh,en,spelling,ids,start:at[idx],end:out.ids.length});
      }
      at.push(out.ids.length);
      for(const field of ['spans','groups'])for(const part of base[field]||[])out[field].push({...part,start:at[part.start],end:at[part.end]});
      out.spans.sort((a,b)=>a.start-b.start);
      if(!gaps(out) && out.ids.length<90) { out.note='';return out; }
    }
    // A dictionary lookup can practise spelling. Never inject a guessed sense into a sentence.
    if(word && !usable(base) && (/^[a-z -]+$/.test(key)||gaps(base)))return spell(word,lang,table)||base;
    return base;
  };
};
void 0;
