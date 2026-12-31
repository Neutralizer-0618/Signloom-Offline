// Signloom · optional expression guide. A cue refers to sign indexes, never wall-clock time.
const faceCoach = (() => {
  'use strict';
  const $ = id => document.getElementById(id);
  const root = $('faceCoach');
  const samples = [
    [['陈述','Statement'], ['你想喝水。','You want water.']],
    [['是非问','Yes / No'], ['你想喝水吗？','Do you want water?']],
    [['问地点','Where?'], ['洗手间在哪里？','Where is the bathroom?']],
    [['否定','Negative'], ['我不想喝水。',"I don't want water."]]
  ];
  const norm = s => String(s || '').normalize('NFKC').trim().toLowerCase().replace(/’/g,"'").replace(/\s+/g,' ');
  const plain = s => norm(s).replace(/[.。!?！？，,]+$/u,'');
  const english = () => document.documentElement.lang === 'en';
  const t = (zh,en) => english() ? en : zh;
  const wh = new Set(['where','who','what','why','how','whatDo','howMuch','howMany','when','which']);
  const neg = new Set(['not','notyet','dontUnderstand','cannot','none','no','never']);
  const exampleNo = s => samples.findIndex(([,texts]) => texts.some(x => norm(s) === norm(x)));
  // Conservative examples for which the duration of a negative phrase is known.
  const negativeExamples = new Set(["i don't want water","i do not want water","i don't want to drink water",
    "i do not want to drink water","i don't understand","i do not understand","我不想喝水","我不懂","我没听懂","我不喝水"]);
  // Allow a CSL whole-clause example only for simple prompts whose manual output we checked.
  const simpleCSL = new Set(['you want drink water','you want water','you want drink coffee','you want coffee',
    'you want drink tea','you want tea','you like coffee','you like tea','you can help me','me can help you']);
  const oldNotes = new Set(['问句请配合疑问表情和目光','ASL 提问时，做疑问词的同时眉头微收','ASL 一般疑问句可在句尾抬眉，目光看向对方']);
  function classify(raw,ids,lang) {
    const s=norm(raw), text=plain(s), last=ids.length-1;
    const cue=(key,first=-1,end=first)=>({key,first,end});
    if (ids[0]==='ready') return cue('welcome');
    if (!s) return cue('other');
    if (/[.!?。！？,，、;；]/u.test(text) || /[\r\n]/.test(raw)) return cue('split');
    if (ids.some(id => !id || id.includes('@') || id==='spell' || id==='symbol')) return cue('partial');
    if (/还是|還是|是不是|有没有|有沒有|能不能|要不要|可不可以|想不想|好不好|[对對]不[对對]|\bor\b|\b(if|wonder|whether|think|tell|know)\b|知道|告诉|告訴|不管|无论|無論/.test(text)) return cue('check');
    const qi=ids.findIndex(id=>wh.has(id)), ni=ids.findIndex(id=>neg.has(id));
    const hasWh=/什么|什麼|哪|谁|誰|怎么|怎麼|多少|为什|何时|幾|几|\b(what|who|how|why|where|when|which|whose)\b/.test(text);
    // A wh-sign in an embedded clause is not necessarily a direct question.
    if (/\b(what|who|how|why|where|when|which|whose)\b/.test(text) &&
        !/^(what|who|how|why|where|when|which|whose)\b/.test(text)) return cue('check');
    const asks=/[?？]/.test(s) || /[吗嗎呢]$/.test(text) || /^(can|could|do|does|did|are|is|will|would|have|has) (you|i|we|they|he|she|it)\b/.test(text);
    if (ni!==-1 && (qi!==-1 || asks || hasWh)) return cue('check');
    if (ni!==-1) {
      if (lang==='csl') return cue('cslNo',ni);
      return negativeExamples.has(text) && ids.filter(i=>neg.has(i)).length===1 ? cue('no',ni,last) : cue('checkNo');
    }
    if (qi!==-1 || hasWh) {
      if(!hasWh && qi!==-1)return cue('check');
      if(qi===-1 || ids.filter(i=>wh.has(i)).length!==1)return cue('check');
      return cue(lang==='asl'?'wh':'cslWh',qi);
    }
    if(asks) {
      const yn=/[吗嗎]$/.test(text)||/^(can|could|do|does|did|are|is|will|would|have|has) (you|i|we|they|he|she|it)\b/.test(text)
        || /^(你|我|他|她|您|你们|你們)(想|要|能|可以|喜欢|喜歡|会|會|有|是)/.test(text)
        || /^(you|we) (want|like|can|are)\b/.test(text);
      if(!yn || ids.length<2) return cue('check');
      if(lang==='csl') return simpleCSL.has(ids.join(' ')) ? cue('cslYes',0,last):cue('checkCSL');
      return cue('raise',last);
    }
    return ['你想喝水','you want water','you want to drink water'].includes(text) ? cue('statement') : cue('other');
  }
  let setting=null, lastRender='', callbacks=null;
  const buttons=samples.map(entry=>{
    const b=document.createElement('button');
    b.type='button';
    b.onclick=()=>callbacks.play(entry[1][Number(english())]);
    $('fcOptions').append(b);
    return b;
  });
  const shape={
    still: ['M66 72Q75 67 88 71','M112 71Q125 67 134 72','M88 114Q100 119 112 114'],
    raise: ['M65 65Q76 55 89 62','M111 62Q124 55 135 65','M89 115Q100 117 111 115'],
    wh: ['M67 69Q76 69 92 77','M108 77Q124 69 133 69','M90 116Q100 114 110 116'],
    no: ['M66 72Q76 68 88 72','M112 72Q124 68 134 72','M90 115Q100 115 110 115']
  };
  const reduce=window.matchMedia?.('(prefers-reduced-motion: reduce)') || {matches:true};
  function pose(name) {
    root.dataset.pose=name;
    ['fcBrowL','fcBrowR','fcMouth'].forEach((id,n)=>$(id).setAttribute('d',shape[name][n]));
    $('fcHead').removeAttribute('transform');
    $('fcFeatures').removeAttribute('transform');
  }
  function info() {
    $('fcInfoTitle').textContent=t('表情提示怎么用？','How to use face cues');
    $('fcClose').setAttribute('aria-label',t('关闭','Close'));
    $('fcInfoHow').textContent=t('点四种例句对比表情，或输入自己的短句。拖动进度条，看看在第几个动作开始抬眉、收眉或摇头。','Choose an example or enter a short sentence. Scrub through the signs to see when to raise or lower your brows or shake your head.');
    $('fcInfoWhy').textContent=t('美国手语中，是非问常在句尾扬眉，问地点时常在打出「哪里」时收眉。中国手语中，如果没有专门的疑问手势，有些是非问会从头到尾扬眉。已有疑问手势时，眉动可能不同。','In ASL, raised brows often mark the end of a yes/no question. For “where”, the brows often lower with the sign. In CSL, some yes/no questions without a question sign use raised brows throughout. A separate question sign may change that pattern.');
    $('fcInfoCaution').textContent=t('这是按规则生成的练习示意，尚未经过聋人教师逐句核验。头像只突出当前要点，不能展示全部表情、口型和身体语法。下列参考资料需联网。','These rule-based examples await review by Deaf teachers. The illustration highlights a single cue and omits other facial, mouth and body movements. References below require internet access.');
    callbacks.pause();
    $('fcInfo').showModal();
  }
  $('fcAbout').onclick=info;
  function clear(){
    setting=null;lastRender='';root.hidden=true;pose('still');
    for(const id of ['fcTitle','fcNote','fcWhen']) $(id).textContent='';
  }
  function setPlan(raw,ids,lang,actions) {
    if(!ids.length || !['asl','csl'].includes(lang)){clear();return;}
    callbacks=actions;
    const keys=ids.map(id=>id&&id.replace(/^cn:/,'').replace(/^~/,''));
    setting={...classify(raw,keys,lang),lang,raw};
    lastRender='';root.hidden=false;
  }
  function render(index,local=0.5) {
    if (!setting || index<0) return;
    const {key,first,end,lang,raw}=setting;
    const active=first>=0 && index>=first && index<=end;
    const state=first<0?'none':active?'active':index<first?'next':'done';
    const token=state+english()+reduce.matches;
    if(token!==lastRender){
      lastRender=token;
      const use=active && ['no','wh','raise','cslYes'].includes(key);
      pose(use?(key==='cslYes'?'raise':key):'still');
      root.dataset.active=String(active);
      root.dataset.kind=key;
      const code=lang.toUpperCase();
      $('fcLabel').textContent=code+' · '+t('表情提示（试用）','Face cues · Preview');
      root.setAttribute('aria-label',$('fcLabel').textContent);
      $('fcAbout').setAttribute('aria-label',t('提示说明与来源','About these cues and sources'));
      $('fcAbout').title=$('fcAbout').getAttribute('aria-label');
      $('fcOptions').setAttribute('aria-label',t('播放对比例句','Play an example'));
      const selected=exampleNo(raw);
      buttons.forEach((b,i)=>{
        const title=t(...samples[i][0]), example=t(...samples[i][1]);
        b.textContent=title;b.title=example;
        b.setAttribute('aria-label',title+' · '+example);b.setAttribute('aria-pressed',String(i===selected));
      });
      const range=first===end?t('第 '+(first+1)+' 个动作','Sign '+(first+1)):t('第 '+(first+1)+'–'+(end+1)+' 个动作','Signs '+(first+1)+'–'+(end+1));
      let when=first<0?t('练习示意','Practice guide'):(active?t('现在','Now'):state==='next'?t('稍后','Coming up'):t('已结束','Finished'))+' · '+range;
      const cues={
        welcome:[t('试一句问句','Try a question'),t('点下方例句，对比问句和陈述句的眉眼变化。','Compare the examples below and watch the eyebrows.')],
        statement:[t('放松眉眼','Relax your brows'),t('先自然地看向对方。再点「是非问」，对比相同的手势。','Look at the other person. Try Yes / No to compare the same signs.')],
        raise:[t('双眉轻轻抬起','Raise both brows'),t('打出最后一个动作时，扬眉看向对方，保持到句末。','Lift your brows on the last sign. Look at the other person as you finish.')],
        wh:[t('眉头微收','Draw your brows together'),t('打出疑问词时，双眉稍微向下、向中间靠拢。','Lower your eyebrows slightly and bring them together with the question word.')],
        no:[t('轻轻左右摇头','Shake your head gently'),t('从否定词开始轻轻摇头，跟着这段否定意思一起结束。','Start at the negative sign. Stop as you finish the negative phrase.')],
        cslYes:[t('试着整句扬眉','Try raised brows throughout'),t('这句没有单独的疑问手势。可以从第一个动作起轻抬双眉。','This example has no separate question sign. Try a slight brow lift from start to finish.')],
        cslWh:[t('留意疑问手势','Watch the question sign'),t('看向对方。这句有疑问手势，眉毛不一定要皱起来。','Look at the other person. A question sign is present, so brow movement can vary.')],
        cslNo:[t('留意否定手势','Watch the negative sign'),t('有些说法可以用摇头表示否定，但不必对每个「不」都加摇头。','A headshake can express negation in some contexts. Check how it fits this sign.')],
        checkCSL:[t('先确认问句打法','Check the question form'),t('先核对有没有单独的疑问手势，再决定何时扬眉。','Check for a separate question sign before choosing when to raise your brows.')],
        checkNo:[t('先确认否定范围','Check what is negated'),t('摇头可以标记否定。这句话的起止位置需要老师确认。','A headshake can mark negation. Ask a signer where it begins and ends here.')],
        split:[t('分句试试看','Try one clause at a time'),t('不同分句的表情可能不同。请先单独练一句。','Different clauses may use different cues. Enter one short clause.')],
        partial:[t('先核对词义','Check the signs first'),t('这句有指拼或缺少动作，暂不推断表情。','Spelling or missing signs make the timing uncertain. No cue is assigned.')],
        check:[t('这句需要核对','Check this example'),t('暂时不能判断这句该配什么表情。请向熟练的手语使用者确认。','Check with a fluent signer before practicing this phrase.')],
        other:[t('暂无专门提示','No cue assigned'),t('这句还没有对应的表情规则。可试试下方的对比例句。','Try a question below to see how your expression can change.')]
      };
      let [title,note]=cues[key];
      if(state==='next'){note=t('先保持自然表情，到指定动作再看图跟做。','Keep your face relaxed until the highlighted sign.');}
      if(state==='done'){title=t('回到自然表情','Relax your face');note=t('刚才的提示已结束，继续跟做剩下的动作。','The cue has ended. Continue with the remaining signs.');}
      $('fcWhen').textContent=when;
      $('fcTitle').textContent=title;
      $('fcNote').textContent=note;
    }
    // Use the player's own phase, so pause, seeking and reduced motion work without a second clock.
    if(active && key==='no' && !reduce.matches){
      const x=Math.sin((index-first+local)*Math.PI*2);
      $('fcHead').setAttribute('transform','translate('+(x*2).toFixed(2)+' 0)');
      $('fcFeatures').setAttribute('transform','translate('+(x*7).toFixed(2)+' 0)');
    }
  }
  function filter(note){return setting ? (note||'').split('。').filter(x=>!oldNotes.has(x)).join('。') : note;}
  return {setPlan,render,clear,filter,example:i=>t(...samples[i][1])};
})();
