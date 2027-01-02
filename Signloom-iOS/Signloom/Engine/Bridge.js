// The HTML player owns the signing timeline and facial rules. Swift only sends
// typed commands and receives public controls, captions and timing state.
(() => {
  'use strict';
  if (window.signloomNative) return;
  const $ = id => document.getElementById(id);
  const text = id => $(id)?.textContent?.trim() ?? '';
  const on = node => node?.getAttribute('aria-pressed') === 'true';
  const rows = s => [...document.querySelectorAll(s)];
  const enabled = node => node && !node.disabled && !node.hidden;
  const notify = message => window.webkit?.messageHandlers?.signloom?.postMessage(message);
  const busy = () => $('play')?.querySelector('use')?.getAttribute('href') === '#i-pause';
  const pause = () => { if (busy()) $('play').click(); };
  const seek = n => {
    const value = Number(n);
    if (!Number.isFinite(value)) return;
    $('seek').value = Math.round(10000 * Math.min(1, Math.max(0, value))) / 10;
    $('seek').dispatchEvent(new Event('input', {bubbles: true}));
  };
  const click = node => {if (enabled(node)) node.click();};
  const checked = selector => document.querySelector(selector + '[aria-pressed=true]');
  const buttons = new Set(['play','restart','practice','loop','join','in','out','reset','view','face','pair','single','sentence']);
  let lastSnapshot = '', lastClock = '', frame = 0, lastTime = 0, serial = 0;
  let lastStudy=null;
  let previewing=false, currentSpelling=-1, loopChoice=false;
  // The same planned signs can have two different source sentences. Canonicalize
  // only the cue classifier's input for audited pairs. Never replace the displayed
  // query, token list, glosses, or renderer language. Preserve question marks.
  const cueAliases = new Map([
    ['does the video have captions?', '视频有字幕吗？'],
    ['你在干嘛?', 'What are you doing?'],
    ['你累不累?', 'Are you tired?'],
    ['want to meet and chat?', '你想见面聊吗？'],
    ['shall we have dinner together tonight?', '今天晚上一起吃饭吗？'],
    ['want some milk tea?', '你想喝奶茶吗？'],
    ['should we take the bus?', '我们坐公交车吗？'],
    ['shall we shop for groceries this weekend?', '周末一起去买菜吗？'],
    ['is there any milk at home?', '家里还有牛奶吗？'],
    ['are apples expensive?', '苹果贵吗？'],
    ['are these pants expensive?', '这条裤子贵吗？'],
    ['is there any rice left at home?', '家里还有米饭吗？'],
    ['want to watch a movie tonight?', '今晚一起看电影吗？'],
    ['want to play basketball?', '打篮球吗？'],
    ['want to play a game together?', '一起玩游戏吗？'],
    ['shall we go to the library this weekend?', '周末一起去图书馆吗？'],
    // A comma before "please" is not a second signed clause.
    ['one order of egg fried rice, please', '我要一份蛋炒饭。'],
    ['我喜欢猫,也喜欢狗', 'I like cats and dogs.'],
    ["i'm learning to sign so i can chat with you", '我在学手语，想和你聊天。'],
    ["i'm tired and want to sleep", '我累了，想睡觉。'],
    ['will you text me when you get home?', '到家给我发个消息，好吗？'],
    ['我不明白', "I don't understand."],
    ['你想要水', 'You want water.']
  ]);
  const reviewCues = new Set([
    '请慢一点,可以吗?', 'could you slow down a bit?',
    '我在学校等你,好吗?', 'shall i wait for you at school?'
  ]);
  window.signloomCueForm = (normalized,ids,lang) => {
    const outing=window.signloomOutingCue?.(ids,lang);
    if(outing)return outing;
    const key=normalized.replace(/[.。]+$/u,'');
    if(ids.includes('continue') && !ids.includes('not') && ids.some(k=>k==='rain'||k==='snow') && /不停|不要停|没停|never stops|doesn.t stop|hasn.t stopped/.test(key))
      return {example:key.includes('?')?'一直下雨吗？':'一直下雨'};
    if (reviewCues.has(key)) return {defer:true};
    if (lang==='csl' && key==='how are you?' && ids.join(' ')==='you good') return {example:'你好吗'};
    return {example:cueAliases.get(key)};
  };
  function friendlyGreeting(tokens) {
    if (checked('[data-lang]')?.dataset.lang!=='asl') return null;
    const text=$('phrase').value.normalize('NFKC').trim().toLowerCase().replace(/\s+/gu,' ');
    if (!/^(?:how are you|你好[吗嗎])[\s!?。.]*$/u.test(text) || tokens.map(x=>x.id).join(' ')!=='you how') return null;
    // The same English word HOW can be a greeting or a content question.
    // No timing is asserted for this exception. See the ASL University reference in the app.
    const english=document.documentElement.lang==='en';
    return {kind:'greeting',active:false,pose:'still',first:-1,last:-1,
      title:english?'Notice the greeting':'留意问候的语气',
      when:english?'Context matters':'结合语境练习',
      note:english?'As a greeting, “How are you?” can use raised brows. Compare it with a real question about how to do something. Check the timing with a fluent signer.':'用这句话打招呼时可以抬眉。问候和询问做事的方法，表情可以不同。具体时机请与熟练的手语使用者确认。'};
  }
  const snapshot = () => {
    const available = !$('player').hidden;
    if (!on($('join'))) { currentSpelling=-1; loopChoice=on($('loop')); }
    const cues = $('faceCoach');
    const tokens = rows('#sequence button').map(b=>({
      id:b.dataset.sign || '', label:b.textContent.trim(), selected:on(b), spelled:b.classList.contains('spelling')
    }));
    const range = text('fcWhen').match(/\d+/g)?.map(n => Number(n)-1) || [];
    const greeting=available ? friendlyGreeting(tokens) : null;
    document.documentElement.classList.toggle('greeting',!!greeting);
    return {
      avatar:window.signloomAvatar?.() || 'man', grammar:window.signloomGrammar||null, changes:window.signloomChanges||[], literal:!!window.signloomLiteral,
      rescue:window.signloomSupport||[], spellingNote:window.signloomSpelling||'', serial, query:$('phrase').value, available, lang:checked('[data-lang]')?.dataset.lang || 'asl',
      english:document.documentElement.lang === 'en', previewing,
      canZoomIn:enabled($('in')), canZoomOut:enabled($('out')),
      word:available ? text('word') : '', gloss:available ? text('gloss') : '',
      camera:checked('#angles button')?.id || 'view', whole:on($('sentence')),
      canPlayAll:!$('sentence').disabled && tokens.length>1, tokens,
      notes:$('feedback').hidden?'':text('feedback'),
      status:$('status').hidden?'':text('status'), loop:on($('loop')), practice:on($('practice')),
      speed:Number(checked('[data-speed]')?.dataset.speed || 1),
      transition:on($('join')), boundary:$('joinPick').selectedIndex,
      spellingChoice:currentSpelling, loopChoice,
      loops:rows('#wordLoops .wordLoop').map(b=>({label:b.textContent.trim(),start:Number(b.dataset.index)})),
      excerpt:on($('join')) ? ['--from','--to'].map(key=>parseFloat($('seek').parentElement.style.getPropertyValue(key))/100).filter(Number.isFinite) : [],
      positions:rows('.line i').map(e=>parseFloat(e.style.left)/100).filter(Number.isFinite),
      steps: available?rows('.step').map(b=>({
        title:b.querySelector('b').textContent.trim(), note:b.querySelector('p').textContent.trim(), selected:on(b)
      })):[],
      cue: greeting ?? (available && !cues.hidden ? {
        kind:cues.dataset.kind || '', active:cues.dataset.active==='true', pose:cues.dataset.pose || 'still',
        title:text('fcTitle'),note:text('fcNote'),when:text('fcWhen'),
        first:range[0] ?? -1, last:range.at(-1) ?? -1
      }:null)
    };
  };
  const report = (force=false) => {
    const model = snapshot();
    const signature = JSON.stringify(model);
    if (signature!==lastSnapshot || force) {
      notify({event:'model', data:model});
      lastSnapshot=signature;
    }
    const time=model.available ? {
      fraction:Number($('seek').value)/1000, elapsed:parseFloat(text('at'))||0,
      duration:parseFloat(text('total'))||0, playing:busy()
    }:{fraction:0,elapsed:0,duration:0,playing:false};
    const token=JSON.stringify(time);
    if (token!==lastClock || force) {
      notify({event:'time',serial,data:time});
      lastClock=token;
    }
    // A paused demo has no native polling or perpetual animation timer.
    if (time.playing && !frame) frame=requestAnimationFrame(pump);
    return model;
  };
  function pump(t) {
    frame=0;
    if (t-lastTime>84 || !busy()) { lastTime=t; report(); }
    else frame=requestAnimationFrame(pump);
  }
  function chooseLanguage({english,lang}) {
    if (typeof english==='boolean' && (document.documentElement.lang==='en')!==english) $('uiLanguage').click();
    if (['asl','csl'].includes(lang)) {
      const b=rows('[data-lang]').find(n=>n.dataset.lang===lang);
      if (b&&!on(b)) b.click();
    }
  }
  const tone = index => click(rows('[data-tone]')[index]);
  const rate = value => click(rows('[data-speed]').find(b=>Number(b.dataset.speed)===Number(value)));
  function submit(config) {
    const query=String(config.query||'').trim();
    serial=Number(config.serial)||0;
    lastClock='';
    if (!query && !config.sign) return;
    chooseLanguage(config);
    lastStudy=config;
    window.signloomEntry=config.entry||'';
    window.signloomGrammar=null;
    window.signloomChanges=[];
    window.signloomSupport=[];
    window.signloomSpelling='';
    window.signloomLiteral=!!config.literal;
    if (config.whole===false) click($('single'));
    else click($('sentence'));
    if (config.sign && /^(?:cn:)?[@a-zA-Z0-9_-]+$/.test(config.sign)) {
      // Public hash routes select an exact dictionary item, even for homographs.
      const hash='#'+config.sign;
      history.replaceState(null,'',hash);
      window.dispatchEvent(new HashChangeEvent('hashchange'));
    } else {
      $('phrase').value=query;
      window.signloomSense=config.outingSense||'';
      try { $('compose').requestSubmit(); } finally { window.signloomSense=''; }
    }
    if (config.whole!==false && !on($('sentence')) && $('sequence').children.length>1) click($('sentence'));
    if (['view','face','pair'].includes(config.camera)) click($(config.camera));
    if (config.speed) rate(config.speed);
    if (document.documentElement.classList.contains('blind') && on($('loop'))) click($('loop'));
    // Romanization can be useful for names. Never start playing pinyin
    // automatically as though it were an English gloss or an ASL phrase.
    const checkPinyin = config.lang === 'asl' && window.signloomSupport.some(item=>item.mode==='pinyin');
    if (config.autoplay===false || checkPinyin) pause();
  }
  function practiceSpan(type,index) {
    if (type==='spell') {
      const button=rows('#wordLoops .wordLoop')[index];
      if (button) { currentSpelling=index; click(button); }
    } else if (!$('joins').hidden && index>=0 && index<$('joinPick').length) {
      currentSpelling=-1;
      $('joinPick').selectedIndex=index;
      $('joinPick').dispatchEvent(new Event('change'));
      if(!on($('join'))) $('join').click();
    }
  }
  function restore(saved) {
    if (serial!==saved.serial || $('player').hidden) return;
    if (on($('loop'))!==saved.loop) click($('loop'));
    loopChoice=saved.loop;
    if (!saved.whole) click($('sequence').children[saved.index]);
    let position=saved.fraction;
    if (saved.transition) {
      if (saved.spellingChoice>=0) practiceSpan('spell',saved.spellingChoice);
      else practiceSpan('join',saved.boundary);
      // Starting an excerpt may change the camera. Scrubbing outside its exact
      // boundaries cancels it, so allow for the precision of the range input.
      click($(saved.camera));
      const limits=snapshot().excerpt;
      if (limits.length===2) {
        const buffer=Math.min(.0002,(limits[1]-limits[0])/4);
        position=Math.min(limits[1]-buffer,Math.max(limits[0]+buffer,position));
      }
    }
    seek(position);
    pause();
    previewing=saved.previewing;
  }
  function perform(name, option={}) {
    // A cue preview is a still. Its first Play starts at the beginning of the phrase.
    const opening=previewing;
    if(['study','word','part','seek','cue','join'].includes(name) ||
        (name==='press' && !['view','face','pair','in','out','reset'].includes(option.id))) previewing=false;
    switch(name) {
      case 'setup':
        window.signloomAvatar?.(option.avatar || 'man');
        document.documentElement.classList.toggle('no-portrait',option.showFace===false);
        chooseLanguage(option); tone(option.tone ?? 0); rate(option.speed??1); break;
      case 'study': submit(option); break;
      case 'literal': {
        if (!lastStudy || lastStudy.sign) break;
        const prior=window.signloomChanges, state=snapshot();
        submit({...lastStudy,camera:state.camera,speed:state.speed,english:state.english,
          whole:state.whole||state.literal,autoplay:false,literal:!state.literal});
        if(window.signloomLiteral)window.signloomChanges=prior;
        break;
      }
      case 'preview': {
        submit({...option,autoplay:false,whole:true});
        const i=snapshot().cue?.first;
        if(i>=0 && enabled($('sequence').children[i])) {
          $('sequence').children[i].click();
          rows('.step')[1].click();
          previewing=true;
        }
        break;
      }
      case 'interface': chooseLanguage(option); break;
      case 'press': if (buttons.has(option.id)) click($(opening && option.id==='play'?'restart':option.id)); break;
      case 'pause':
        if (on($('practice'))) click($('practice'));
        pause(); break;
      case 'seek': seek(option.value); break;
      case 'speed': rate(option.value); break;
      case 'skin': tone(option.index); break;
      case 'part': click(rows('.step')[option.index]); break;
      case 'word': click($('sequence').children[option.index]); break;
      case 'compareEnd': {
        click($('sequence').lastElementChild);
        click(rows('.step')[1]);
        break;
      }
      case 'cue': {
        const index=snapshot().cue?.first;
        if (index>=0 && enabled($('sequence').children[index])) {
          $('sequence').children[index].click();
          rows('.step')[1].click();
          if(option.play) $('play').click();
        }
        break;
      }
      case 'spell': case 'join': practiceSpan(name,option.index); break;
      case 'restore': restore(option); break;
      case 'recognition': {
        document.documentElement.classList.toggle('blind',option.blind===true);
        document.documentElement.classList.toggle('cue-test',option.expression===true);
        document.documentElement.classList.remove('portrait-only');
        break;
      }
      case 'beside': document.documentElement.classList.toggle('face-beside',!!option.enabled); break;
      case 'avatar': window.signloomAvatar?.(option.value); break;
      case 'portrait': {
        document.documentElement.classList.toggle('no-portrait',option.style==='off');
        document.documentElement.classList.toggle('portrait-only',option.style==='face');
        break;
      }
      case 'doneTurn':
        document.dispatchEvent(new Event('signloom-turn-finished'));
        break;
      case 'read': break;
      default: throw new Error('Unsupported player command');
    }
    report(name==='setup');
  }
  if (!$('hands') || !$('error')?.hidden || document.body.classList.contains('noWebGL')) {
    notify({event:'unavailable'}); return;
  }
  $('hands').addEventListener('webglcontextlost',()=>notify({event:'lost'}));
  document.addEventListener('visibilitychange',()=>{if(document.hidden)pause();report()});
  // The final 2.4 s success message expires *after* playback has stopped.
  // Handle that one change, and pinch limits, without polling a paused lesson.
  const controlsChanged = new MutationObserver(() => report());
  controlsChanged.observe($('status'),{attributes:true,attributeFilter:['hidden']});
  for (const key of ['in','out']) {
    controlsChanged.observe($(key),{attributes:true,attributeFilter:['disabled']});
  }
  window.signloomNative={perform,snapshot};
  notify({event:'ready'});
})();
