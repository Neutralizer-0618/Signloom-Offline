// Free text repair runs after the language-specific planner. A written form is
// *never* an additional sign. All spelling spans own their actual timeline indices.
window.installWordSupport = function(data,common,entries,additions) {
  'use strict';
  const plan=window.signloomPlan, cache=new Map(), prefix=lang=>lang==='csl'?'cn:':'';
  const han=/^\p{Script=Han}+$/u;
  const form=s=>s.normalize('NFKC').toLowerCase().trim();
  const simple=s=>[...s].map(ch=>data.traditional[ch]||ch).join('');
  const known={asl:new Map(),csl:new Map()}, vocabulary=new Map();
  function add(bank,term,value){
    const key=form(term);
    if(!key)return;
    bank.set(key,bank.has(key)&&bank.get(key)!==value?null:value);
  }
  for(const row of [...entries,...additions]){
    if(row.signID&&row[row.language]==='direct'){
      for(const key of [row.zh,row.en]) add(known[row.language],key,row.signID);
    }
    if(row.shelf==='vocabulary' && row.language!=='csl' && /^[a-z -]+$/i.test(row.en))
      for(const key of [row.zh,...row.aliases])if(han.test(key)&&key.length>1)add(vocabulary,key,row.en);
  }
  // Keep only the queried sections live. In particular, do not build a 130k object
  // dictionary on the main thread when someone opens the first lesson.
  function section(c){
    if(cache.has(c))return cache.get(c);
    const words=new Map();
    for(const row of (data.rows[c]||'').split('\n')){
      if(!row)continue;
      const [term,py,en]=row.split('\t');
      words.set(term,{py,en});
    }
    if(cache.size>192)cache.delete(cache.keys().next().value);
    cache.set(c,words);
    return words;
  }
  const lookup=word=>section([...word][0]).get(word);
  const seg=typeof Intl.Segmenter==='function'?new Intl.Segmenter('zh',{granularity:'word'}):null;
  const clean=raw=>raw.normalize('NFD').replace(/\p{Mark}/gu,'').toUpperCase().replace(/[^A-Z]/g,'');
  const syllables=(text,lang,style)=>{
    const result=[];
    for(const syll of text.split(' ')){
      const letters=clean(syll);
      const pieces=style==='pinyin'&&lang==='csl' ? letters.match(/ZH|CH|SH|NG|[A-Z]/g)||[] : [...letters];
      result.push(...pieces.map(l=>prefix(lang)+'@'+(l==='V'&&style==='pinyin'&&lang==='csl'?'UE':l)));
    }
    return result;
  };
  const connector=/^[\s.,!?¿¡:;、。！？…，；："“”‘’'()（）\-—–~·/\\]+$/u;
  const names=/^小[张陳陈杨林黄赵孙李徐方明刘王周郑冯何朱马吴谢高罗梁胡蓝蒋顾唐董韩齐宇杰文晓华芳丽美强龙]$/u;
  // A few established compounds can otherwise be split into plausible but
  // unrelated signs (e.g. meat + bag, or red + book).
  const intact=/肉包|高德地图|小红书|茉莉奶绿|加热|加起来|零下|下一班|小[张陈杨林黄赵孙李徐方刘王周郑冯何朱马吴谢高罗梁胡蒋顾唐董韩齐]/u;
  const parts=/[\p{Script=Han}]+|[\p{Script=Latin}\p{M}]+|[0-9]+|\S/gu;
  function english(term) {
    if(Object.hasOwn(common,term))return common[term];
    if(names.test(term))return '';
    return vocabulary.get(term)||lookup(term)?.en||'';
  }
  function latin(term) {
    const mapped=term.replaceAll('ø','o').replaceAll('ß','ss').replaceAll('æ','ae').replaceAll('œ','oe').replaceAll('ł','l');
    return clean(mapped);
  }
  function readWord(term) {
    return lookup(term)?.py || [...term].map(c=>lookup(c)?.py||c).join(' ');
  }
  // Never join two syllables to invent a digraph at a word boundary.
  function splitHan(text) {
    const units=[];
    for(let start=0;start<text.length;){
      const first=String.fromCodePoint(text.codePointAt(start));
      const bank=section(first);
      let word=first;
      for(let end=Math.min(text.length,start+10);end>start+first.length;end--){
        const chunk=text.slice(start,end);
        if(Object.hasOwn(common,chunk)||vocabulary.has(chunk)||bank.has(chunk)||names.test(chunk)){word=chunk;break;}
      }
      units.push(word);
      start+=word.length;
    }
    return units;
  }
  const everydaySigns={
    '重新练习':['again practice'],'再练一次':['again practice'],'再学一遍':['again learn'],
    '一直学习':['learn continue'],'一直练习':['practice continue'],'一直等':['wait continue'],
    '再来一点':['more'],'少一点':['less'],'少放点':['put less','put less'],
    '加点水':['more water'],'多加点水':['more water'],'加点冰':[null,'more ice'],
    '我请客':['me pay'],'这次我请':['this me pay'],'我来付钱':['me pay'],
    '我来买单':['me pay'],'我来结账':['me pay'],'这次我付钱':['this me pay'],
    '我请你喝':['me pay you drink'],'我请你吃':['me pay you eat'],
    '我想你了':['me miss you',null],'想念你':['miss you',null],
    '奶茶店':['milk tea store',null],'肉包':[null,'meat baozi'],'肉包子':[null,'meat baozi'],
    '鸡蛋面':['egg noodles'],'牛肉面':['cow meat noodles','cow meat noodles'],
    '鸡汤':['chicken soup',null],'水果茶':['fruit tea'],'冰咖啡':[null,'ice coffee'],
    '热牛奶':['hot milk'],'冰奶茶':[null,'ice milk tea'],
    '到站':[null,'arrive station'],'明天见面':['tomorrow meet','tomorrow meetOnce'],
    '我在这儿':['me here'],'我在那儿':['me there'],'别担心':['not worry',null],
    '打个盹':['sleep little'],'眯一会儿':['sleep little'],'再等一会儿':['wait more'],
    '早点休息':['early rest',null],
    '早点睡觉':['early sleep',null],'洗个澡':['shower',null],
    '还有多少分钟':['still howMuch minute','still howMany minute'],
    '还剩几分钟':['still howMuch minute','still howMany minute'],
    '还剩几小时':['still howMuch hour','still howMany hour'],
    '不用道歉':['no need sorry','not need sorry'],'没关系':['noProblem',null],
    '怎么去学校':['how go school','school how go'],'现在几点':['now time what','now time howMany'],
  };
  const pictures={'☕':'coffee','🍵':'tea','🍺':'beer','🍎':'apple','🍚':'rice','🍜':'noodles','🥚':'egg','🥛':'milk','💧':'water','🍗':'chicken','🍔':'hamburger','🍕':'pizza','🍞':'bread','🍓':'strawberry','🌧':'rain','☔':'rain','☀':'sun','❄':'snow','🌂':'umbrella','🐈':'cat','🐕':'dog','🐱':'cat','🐶':'dog','🚗':'car','🚆':'train','✈':'airplane','🏠':'home','📖':'book','🏀':'basketball','🏫':'school'};
  const expansion={
    '_':['下划线','underscore'],'%':['百分比','percent'],'¥':['人民币','yuan'],'$':['美元','dollar'],'€':['欧元','euro'],
    '°':['度','degree'],'+':['加','plus'],'=':['等于','equals'],'&':['和','and'],'@':['艾特','at'],
    '#':['井号','hash'],'÷':['除以','divide'],'×':['乘以','times'],'−':['减','minus']
  };
  function resolve(raw,lang,base,parse,table,dialogue){
    const cn=lang==='csl',pre=prefix(lang);
    const valid=id=>id&&Object.hasOwn(table,id)&&id.startsWith('cn:')===cn;
    const independent=ids=>ids.length&&ids.every(id=>valid(id)&&!id.includes('@'));
    let output=plan(raw,lang,base,parse,table,dialogue)||base;
    const original=output;
    const missing=out=>!out.ids.length||out.ids.some(id=>!valid(id));
    const literal=!!window.signloomLiteral;
    const input=raw.normalize('NFKC');
    const metadata=[], pairs=[];
    function preserve(row){
      // Restore the old player's implicit CSL spelling spans without changing
      // a single sign in the existing lesson or re-parsing productive clauses.
      if(!cn||!row.note?.includes('汉语手指字母拼读'))return row;
      let at=0;
      const spans=[...(row.spans||[])];
      for(const match of row.note.matchAll(/「([^」]+)」使用汉语手指字母拼读 ([A-ZÜ ]+)/gu)){
        const [,source,value]=match;
        const wanted=syllables(value.replaceAll('Ü','V'),lang,'pinyin');
        if(!wanted.length)continue;
        const start=row.ids.findIndex((token,i)=>i>=at&&token===wanted[0]&&wanted.every((id,j)=>row.ids[i+j]===id));
        if(start<0)continue;
        at=start+wanted.length;
        if(spans.some(s=>s.start<at&&s.end>start))continue;
        spans.push({zh:source,en:source,spelling:value,ids:wanted,start,end:at});
        metadata.push({source,value,mode:'pinyin'});
      }
      if(!metadata.length)return row;
      window.signloomSupport=metadata;
      return {...row,spans:spans.sort((a,b)=>a.start-b.start),note:metadata.map(m=>m.source+' → '+m.value).join(' · ')};
    }
    const analyzed=!literal&&!dialogue&&!window.signloomGrammar&&!window.signloomEntry;
    let chunks=analyzed&&window.signloomSentence.clauses?.(raw,lang);
    if(analyzed&&!chunks&&input.length<=360){
      // Preserve directional and weather readings when an unplanned purpose or
      // time expression follows a recognizable clause without punctuation.
      const split=/^(.+?(?:下[来來去]|下雨|下雪|下))(?=帮|幫|给|給|带|帶|接|看|找|一整天|整天|一整晚|到明天)(.+)$/u.exec(input);
      if(split){
        const first=window.signloomSentence(split[1],lang);
        if(first)chunks=[{text:split[1],plan:first},{text:split[2]}];
      }
    }
    // The clock marker separates time from a string of digits and keeps
    // 一点半 out of the "a little" path. Use actual digits for minute precision.
    if(analyzed&&!chunks&&input.length<=360){
      const pattern=/(?<![0-9:])([01]?\d|2[0-3]):([0-5]\d)(?![:\d])|(?<![一二两三四五六七八九十\d])([一二两三四五六七八九十]|十一|十二|[01]?\d|2[0-3])[点點](半|[钟鐘]|(?=在|去|[见見]面?|到|[开開]始|出[发發]))/gu;
      let last=0;
      const parts=[];
      for(const m of input.matchAll(pattern)){
        const h=m[1]||m[3], value=({'两':'2','十':'10','十一':'11','十二':'12'})[h]||(/^\d+$/.test(h)?h:String('零一二三四五六七八九'.indexOf(h)));
        if(m[4]==='' && !/(?:[上下]午|早上|早晨|晚上|傍晚|今晚|明天|今天|昨天)$/.test(input.slice(0,m.index)))continue;
        const minutes=m[2]||(m[4]==='半'?'30':'00');
        const ids=[pre+'time',...[...value,...minutes].map(d=>pre+'digit'+d)];
        if(!ids.every(valid))continue;
        const lead=input.slice(last,m.index);
        if(lead.trim()&&!connector.test(lead))parts.push({text:lead.trim()});
        parts.push({text:m[0],ids,hour:value+':'+minutes});
        last=m.index+m[0].length;
      }
      if(parts.length){
        const end=input.slice(last).trim();
        if(end&&!connector.test(end))parts.push({text:end});
        chunks=parts;
      }
    }
    // In a reduplicated verb 一 is not a count. The sentence planner has
    // already handled social readings. Preserve words on both sides and only
    // use 'rotate' when a physical object explicitly licenses that reading.
    if(data&&analyzed&&!chunks&&input.length<=360&&output.ids.includes(pre+'digit1')){
      const verbs={看:'see',问:'ask',想:'think',聊:'chat',等:'wait',读:'read',写:'write',喝:'drink',
        吃:'eat',学:'learn',走:'walk',练:'practice',停:'stop',坐:'sit',};
      const parts=[];
      let last=0;
      for(const hit of input.matchAll(/([转轉看问想聊等读写喝吃学走练停坐])一\1/gu)){
        const verb=hit[1];
        const before=input.slice(last,hit.index);
        const key=cn&&verb==='看'?'look':verbs[verb];
        let token;
        if(key&&valid(pre+key))token={ids:[pre+key]};
        else if(/[转轉]/.test(verb)){
          const physical=/(?:杯子|杯|手腕|手臂|把手|瓶子|方向盘|旋钮|钥匙|扳手|硬币|轮子|螺丝|转盘|手机|纸张|镜头|椅子|身体|桌子|地图)(?:再|稍微|轻轻)?$/.test(simple(before));
          const around=/(?:楼下|附近|外面|小区|街上|出去|出门|出来|公园|商场)$/.test(simple(before));
          if(around&&valid(pre+'walk'))token={ids:[pre+'walk']};
          else {
            const spelled=spell(hit[0],physical&&!cn?'gloss':'pinyin',physical&&!cn?'rotate':'zhuan');
            if(spelled)token={ids:spelled.ids,explicit:spelled};
          }
        }
        if(!token)continue;
        if(before.trim()&&!connector.test(before))parts.push({text:before});
        parts.push({...token,text:hit[0]});
        last=hit.index+hit[0].length;
      }
      if(parts.length){
        const rest=input.slice(last);
        if(rest.trim()&&!connector.test(rest))parts.push({text:rest});
        chunks=parts;
      }
    }
    if(chunks && chunks.some(part=>part.ids||part.plan?.outing||part.plan?.roles.some(role=>role==='wish'||role==='aspect')||part.plan?.ids.includes(pre+'descend'))){
      const combined=blank(), hints=[], details=[];
      const previous=[window.signloomChanges,window.signloomGrammar,window.signloomSpelling];
      for(const part of chunks){
        if(part.ids){
          const labels=part.ids.map(id=>table[id].label);
          append(combined,part.explicit||{ids:part.ids,labels});
          if(part.explicit?.extra)details.push(part.explicit.extra);
          hints.push(part.hour?{from:part.text,zh:'时间 '+part.hour,en:'Time '+part.hour}:
            {from:part.text,zh:labels.join(' · '),en:part.ids.map(id=>table[id].en||table[id].label).join(' · ')});
          continue;
        }
        window.signloomGrammar=null;window.signloomSpelling='';window.signloomSupport=[];
        const row=resolve(part.text,lang,parse(part.text,lang),parse,table,false);
        append(combined,row);
        hints.push(...window.signloomChanges);
        details.push(...window.signloomSupport);
        if(row.note)combined.note+=(combined.note?' · ':'')+row.note;
      }
      if(combined.ids.length&&!missing(combined)){
        window.signloomChanges=hints;
        window.signloomSupport=details;
        window.signloomGrammar={kind:'compound',roles:[]};
        window.signloomSpelling='';
        return combined;
      }
      [window.signloomChanges,window.signloomGrammar,window.signloomSpelling]=previous;
      window.signloomSupport=[];
    }
    // The standalone web player shares clause boundaries and time handling,
    // but has no reading dictionary. Preserve explicit gaps for review.
    if (!data) return output;
    const full=simple(input);
    if(analyzed&&/^(?:一整天|整天|一整晚)$/u.test(full)){
      const unit=full.endsWith('晚')?(cn?'evening':'night'):'day';
      const ids=cn?['cn:@ZH','cn:@E','cn:@NG','cn:'+unit]:['@A','@L','@L',unit];
      if(ids.every(valid)){
        const letters=ids.slice(0,-1), spelling=cn?'ZHENG':'ALL', source=full.slice(0,-1);
        window.signloomSupport=[{source,mode:cn?'pinyin':'gloss',value:spelling}];
        return {ids,labels:ids.map(id=>table[id].label),groups:[],spans:[{zh:source,en:spelling,spelling,ids:letters,start:0,end:letters.length}],note:source+' → '+spelling};
      }
    }
    const suggestion=key=>{
      const options=everydaySigns[key];
      if(!Array.isArray(options))return null;
      const plan=options[cn&&options.length>1?1:0];
      const ids=plan?.split(' ').map(word=>pre+word);
      if(!ids?.every(valid))return null;
      return {ids,labels:ids.map(id=>table[id].label)};
    };
    const preferred=analyzed&&input.length<360&&Object.keys(everydaySigns).some(
      term=>full.includes(term)&&suggestion(term)&&(/^(?:肉包|我请你|到站|加点|多加点|还剩|眯一|我来买单|我来结账|我请客)/.test(term)||missing(output)));
    const exceptional=analyzed&&(intact.test(input)||preferred);
    if(!missing(output)&&!exceptional)return preserve(output);
    function spell(term,style,value){
      const ids=syllables(value,lang,style);
      if(!ids.length||!ids.every(valid)||!/^[a-z -]+$/i.test(value))return null;
      const spelling=value.toUpperCase().replaceAll('V',style==='pinyin'?'Ü':'V');
      return {ids,labels:ids.map(k=>table[k].label),spans:[{zh:term,en:style==='gloss'?value:term,
        spelling,ids,start:0,end:ids.length}],extra:{source:term,mode:style,value:spelling}};
    }
    function sign(text) {
      const id=known[lang].get(form(text));
      if(valid(id))return {ids:[id],labels:[table[id].label]};
    }
    function unit(text,asName=false) {
      const term=simple(text), chinese=han.test(term);
      if(!asName){
        const exact=sign(term);
        if(exact)return exact;
      }
      if(chinese){
        const en=asName?'':english(term);
        if(!cn&&en) return spell(text,'gloss',en);
        return spell(text,'pinyin',readWord(term));
      }
      if(/^\d+$/.test(term)){
        const ids=[...term].map(c=>pre+'digit'+c);
        if(ids.every(valid))return {ids,labels:ids.map(id=>table[id].label)};
      }
      const symbols={'🧋':['milk tea','bubble tea'],'🫶':['love','love'],'🍰':['cake','cake'],'🎂':['cake','birthday cake'],'🛒':['buy','shopping cart'],'🧀':['cheese','cheese'],'🏡':['home','home']};
      if(Object.hasOwn(symbols,term)){
        const [key,label]=symbols[term], ids=key.split(' ').map(k=>pre+k);
        if(ids.every(valid))return {ids,labels:ids.map(id=>table[id].label),match:{from:term,zh:ids.map(id=>table[id].label).join(' · '),en:label}};
        return spell(text,'gloss',label);
      }
      if(Object.hasOwn(pictures,term)&&valid(pre+pictures[term])){
        const id=pre+pictures[term];
        return {ids:[id],labels:[table[id].label],match:{from:term,zh:table[id].label,en:table[id].en}};
      }
      if(Object.hasOwn(expansion,term)){
        const [zh,en]=expansion[term];
        return cn?spell(text,'pinyin',readWord(zh)):spell(text,'gloss',en);
      }
      if(/^[\p{Script=Latin}\p{M}]+$/u.test(term))return spell(text,'latin',latin(term));
      return null;
    }
    function blank(){return {ids:[],labels:[],spans:[],groups:[],note:''};}
    function append(dest,row) {
      const offset=dest.ids.length;
      dest.ids.push(...row.ids); dest.labels.push(...row.labels);
      for(const k of ['spans','groups'])for(const item of row[k]||[])dest[k].push({...item,start:item.start+offset,end:item.end+offset});
      if(row.extra)metadata.push(row.extra);
      if(row.match)pairs.push(row.match);
    }
    function rawPiece(row,dest) {
      const startMap=[];
      for(const [index,id] of row.ids.entries()){
        startMap.push(dest.ids.length);
        if(valid(id)){dest.ids.push(id);dest.labels.push(row.labels[index]??table[id].label);continue;}
        const label=row.labels[index]||'';
        for(const segment of label.normalize('NFKC').match(parts)||[]){
          if(connector.test(segment)||/^[\uFE0E\uFE0F]$/.test(segment))continue;
          for(const token of han.test(segment)?splitHan(segment):[segment]){
            if(raw.length>token.length && /^[的地了吗呢吧啊呀嘛]$/u.test(token))continue;
            const result=unit(token);
            if(result)append(dest,result);
            else {
              dest.ids.push(null); dest.labels.push(token);
              metadata.push({mode:'text',source:token,value:''});
            }
          }
        }
      }
      startMap.push(dest.ids.length);
      for(const k of ['spans','groups'])for(const item of row[k]||[])if(startMap[item.start]<startMap[item.end])
        dest[k].push({...item,start:startMap[item.start],end:startMap[item.end]});
    }
    const target=blank();
    // Protect whole words like 小区, 天体物理学 and 茉莉奶绿 when a short sign
    // coincides with only one character. Pass every remaining clause back through
    // the same sign planner, including its negation and time rules.
    const protectedWords=[];
    if(analyzed&&input.length<=360&&/\p{Script=Han}/u.test(input)){
      const boundaries=new Set([0,input.length]);
      if(seg)for(const {index,segment} of seg.segment(input)){
        boundaries.add(index); boundaries.add(index+segment.length);
      }
      const text=simple(input);
      for(let i=0;i<text.length;){
        const ch=String.fromCodePoint(text.codePointAt(i));
        let hit=false;
        if(han.test(ch))for(let j=Math.min(text.length,i+10);j>i+ch.length;j--){
          const word=text.slice(i,j);
          if(!han.test(word))continue;
          if(preferred){
            const item=suggestion(word);
            if(item){
              protectedWords.push({start:i,end:j,token:item});
              pairs.push({from:word,zh:item.labels.join(' · '),en:item.ids.map(id=>table[id].en).join(' · ')});
              hit=true;i=j;break;
            }
          }
          const name=names.test(word);
          const explicit=Object.hasOwn(common,word);
          const force=explicit&&intact.test(word);
          if(!missing(original)&&!force&&!name)continue;
          if(!explicit&&!name&&!(boundaries.has(i)&&boundaries.has(j)&&
            (lookup(word)||vocabulary.has(word))))continue;
          if(!name&&!force&&/^(?:[我你他她它这那每谁不别没能想还让把在到的得是有]|希望|可以|需要|下雨|一直|不要|一点|怎么|什么|多久|今天|明天|昨天|谢谢|再见)/u.test(word))continue;
          if(!force&&known[lang].get(word))continue;
          const prior=parse(word,lang);
          if(!name&&!force&&(independent(prior.ids)||prior.groups?.length||(!cn&&!missing(prior))))continue;
          const token=unit(word,name);
          if(!token)continue;
          protectedWords.push({start:i,end:j,token});
          hit=true;i=j;break;
        }
        if(!hit)i+=ch.length;
      }
    }
    if(protectedWords.length){
      const saved=[window.signloomChanges,window.signloomGrammar,window.signloomSpelling];
      function remainder(str){
        if(!str.trim()||connector.test(str))return;
        const part=parse(str,lang);
        const planned=plan(str,lang,part,parse,table,false)||part;
        rawPiece(planned,target);
      }
      let n=0;
      for(const hit of protectedWords){
        remainder(input.slice(n,hit.start));append(target,hit.token);n=hit.end;
      }
      remainder(input.slice(n));
      [window.signloomChanges,window.signloomGrammar,window.signloomSpelling]=saved;
      // Do not let re-segmentation consume a negative or a numeral.
      const sensitive=xs=>xs.filter(x=>/^(?:cn:)?(?:not|dontUnderstand|never|notyet|digit\d)$/.test(x)).join(' ');
      if(!missing(original)&&missing(target)||sensitive(original.ids)!==sensitive(target.ids)){
        pairs.length=0;metadata.length=0;Object.assign(target,blank());rawPiece(original,target);
      }
      if(!missing(original)&&original.ids.join(' ')==target.ids.join(' '))return original;
    } else if(missing(output))rawPiece(output,target);
    else return preserve(original);
    if(!target.ids.length&&/[\p{L}\p{N}]/u.test(input)){
      rawPiece({ids:[null],labels:[input]},target);
    }
    if(!target.ids.length){
      const fallback=unit(input);
      if(fallback)append(target,fallback);
      else return original;
    }
    target.spans.sort((a,b)=>a.start-b.start);
    // An unmatched symbol stays visible as text and is never a made-up sign.
    if(pairs.length)window.signloomChanges=[...window.signloomChanges,...pairs];
    window.signloomSupport=metadata;
    if(!target.ids.includes(null)&&metadata.length){
      const labels=metadata.filter(x=>x.mode!=='text').map(x=>x.source+' → '+x.value);
      target.note=labels.join(' · ');
    }
    return target;
  }
  window.signloomPlan=(...args)=>{
    // Studio submits directly, without the native Bridge's per-query reset.
    window.signloomGrammar=null;
    window.signloomSpelling='';
    window.signloomSupport=[];
    const row=resolve(...args);
    // Legacy paths can emit contiguous letter IDs without recording an interval.
    // Preserve existing word boundaries and only fill genuinely uncovered runs.
    if(!row.ids.some(id=>id?.includes('@')))return row;
    const spans=[...(row.spans||[])], covered=new Set();
    for(const span of spans)for(let i=span.start;i<span.end;i++)covered.add(i);
    const bare=i=>!covered.has(i)&&row.ids[i]?.includes('@');
    for(let i=0;i<row.ids.length;){
      if(!bare(i)){i++;continue;}
      const start=i;
      while(bare(i))i++;
      const ids=row.ids.slice(start,i), spelling=ids.map(id=>id.split('@')[1]).join('');
      spans.push({zh:spelling,en:spelling,spelling,ids,start,end:i});
    }
    return {...row,spans:spans.sort((a,b)=>a.start-b.start)};
  };
};
void 0;

