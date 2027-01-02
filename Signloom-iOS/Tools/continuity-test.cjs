// Offline integration checks. Run from the iOS checkout with Playwright and Chrome.
// --dev only reads the development set and never overwrites the full report.
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const {chromium} = require('playwright');
const {open, browserArgs} = require('./player-test.cjs');
process.chdir(path.resolve(__dirname, '..'));

const dev = process.argv.includes('--dev');
const sources = dev ? {everyday: '.qa/challenge.json'} : {
  everyday: 'Docs/Evidence/EverydayChecks.json',
  heldOut: 'Docs/Evidence/HeldOutChecks.json'
};
const controls = [
  ['我希望雨不停的下', 'I hope it keeps raining.', 'me hope rain continue'],
  ['我希望雨可以不停地下去', 'I hope it can keep raining.', 'me hope can rain continue'],
  ['我希望你可以不停地下来表示这个意思', 'I hope you can keep coming down.', 'me hope you can descend come continue'],
  ['我希望你可以不停的下来', 'I hope you can come down without stopping.', 'me hope you can descend come continue'],
  ['我希望你可以不停地下去', 'I hope you can keep going down.', 'me hope you can descend go continue'],
  ['我不希望你一直下来', "I don't hope you keep coming down.", 'me not hope you descend come continue'],
  ['我希望你不能下来', "I hope you can't come down.", 'me hope you not can descend come'],
  ['我希望你可以不下来', 'I hope you can not come down.', 'me hope you can not descend come'],
  ['我希望雨停下来', 'I hope it stops raining.', 'me hope rain stop'],
  ['你', 'you', 'you'], ['雨', 'rain', 'rain'],
  ['下来', 'come down', 'descend come'], ['下去', 'go down', 'descend go'],
  ['Q', 'Q', '@Q']
];
function load(file) {
  const rows = JSON.parse(fs.readFileSync(file, 'utf8'));
  assert.ok(Array.isArray(rows) && rows.length, file);
  rows.forEach((row, i) => assert.ok(Array.isArray(row) && row.length === 2 &&
    row.every(s => typeof s === 'string' && s.trim()), file + ' row ' + (i + 1)));
  return rows;
}

// Execute via the same bridge as Swift. Observe the final plan, including spans
// that might accidentally disappear while the player builds its controls.
function inspect({batch, lang, english, base}) {
  const api = window.signloomNative;
  const plan = window.signloomPlan;
  let planned;
  window.signloomPlan = (...args) => (planned = plan(...args));
  const prefix = lang === 'csl' ? 'cn:' : '';
  const letter = id => id.startsWith(prefix + '@');
  const selected = model => model.tokens.findIndex(token => token.selected);
  const clock = serial => [...window.events].reverse().find(e => e.event === 'time' && e.serial === serial)?.data;
  try {
    return batch.map((row, i) => {
      const query = row[Number(english)].trim();
      const serial = base + i;
      const issues = [];
      const check = (ok, what) => { if (!ok) issues.push(what); };
      const result = {issues};
      try {
        planned = null;
        api.perform('study', {query, serial, lang, english, whole:true, autoplay:false, speed:1});
        const m = api.snapshot();
        const ids = m.tokens.map(t => t.id);
        const count = ids.length;
        const letters = ids.filter(letter).length;
        const multi = count > 1;
        const time = clock(serial);
        const spans = planned?.spans || [];
        Object.assign(result, {
          ids, whole:m.whole, letters, loops:m.loops.length, spans:spans.length, located:0,
          metadata:m.rescue, unmarkedLetters:m.tokens.filter(t => !t.spelled && letter(t.id)).length
        });
        check(m.serial === serial && m.query === query && m.english === english && m.lang === lang, 'stale study');
        check(m.available && m.word && count > 0 && selected(m) === 0, 'unavailable or unselected');
        check(time?.duration > 0 && !time.playing, 'duration or autoplay');
        check(m.tokens.every(t => t.label && t.id && t.id.startsWith(prefix) &&
          /^[@A-Za-z0-9_-]+$/.test(t.id.slice(prefix.length))), 'empty, invalid or wrong-language token');
        check(!multi || (m.whole && m.canPlayAll), 'sentence disabled');
        if (row[2]) {
          const expected = row[2].split(' ').map(id => prefix + id);
          check(ids.join(' ') === expected.join(' '), 'expected ' + expected.join(' '));
        }
        if (multi) {
          check(m.positions.length === count - 1 && m.positions.every((x,j) =>
            x > (m.positions[j-1] || 0) && x < 1), 'invalid word boundaries');
        }
        const covered = new Set();
        const remaining = [...spans];
        for (const item of m.rescue) {
          const idx = remaining.findIndex(s => s.zh === item.source && s.spelling === item.value);
          check(['latin','gloss','pinyin'].includes(item.mode) && item.source && item.value &&
            idx >= 0, 'unmatched fallback ' + item.source);
          if (idx >= 0) remaining.splice(idx, 1);
        }
        check(m.loops.length === spans.length, 'loop count differs from span count');
        check(result.unmarkedLetters === 0, 'letter without spelling span');
        for (const [k, span] of spans.entries()) {
          const {start, end, spelling} = span;
          const seq = ids.slice(start,end);
          check(Number.isInteger(start) && Number.isInteger(end) && start >= (spans[k-1]?.end || 0) &&
            end > start && end <= count && spelling?.trim() && seq.every(letter) &&
            seq.join(' ') === span.ids?.join(' '), 'bad spelling span ' + k);
          seq.forEach((_, j) => covered.add(start+j));
          const loop = m.loops[k];
          check(loop?.start === start && loop?.label, 'bad loop label or start ' + k);
          if (!loop) continue;
          api.perform('spell', {index:k});
          const excerpt = api.snapshot();
          const [a,b] = excerpt.excerpt;
          const located = excerpt.transition && excerpt.spellingChoice === k && excerpt.speed === 0.5 &&
            excerpt.loop && clock(serial)?.playing && selected(excerpt) === start &&
            a >= 0 && a < b && b <= 1 && (!multi || (a >= (m.positions[start-1] ?? 0) - 0.0001 &&
            b <= (m.positions[end-1] ?? 1) + 0.0001));
          check(located, 'cannot start loop ' + k);
          if (located) {
            api.perform('seek', {value:b - Math.min(0.0002, (b-a)/4)});
            const tail = api.snapshot();
            const reached = tail.transition && selected(tail) === end-1;
            check(reached, 'cannot reach loop end ' + k);
            if (reached) result.located++;
          }
          if (api.snapshot().transition) api.perform('press',{id:'join'});
          api.perform('pause');
          check(!api.snapshot().transition, 'cannot leave loop ' + k);
        }
        check(m.tokens.every((t,j) => t.spelled === covered.has(j)), 'spelling flags disagree with spans');
      } catch (e) { issues.push(String(e)); }
      return result;
    });
  } finally {
    window.signloomPlan = plan;
  }
}

async function exercise({page, run}, lang, query, serial, mixed) {
  const m = await run('study', {query,lang,serial,english:false,whole:true,autoplay:false,speed:1});
  assert.ok(m.whole && m.tokens.length > 1);
  if (mixed) assert.ok(m.rescue.length && m.loops.length, 'Missing mixed spelling case');
  await run('press',{id:'play'});
  await page.waitForFunction(id => window.events.some(e =>
    e.serial === id && e.event === 'time' && e.data.playing && e.data.fraction > 0),
    serial, {timeout:8000});
  await run('pause');
  const paused = await page.evaluate(id => [...window.events].reverse().find(e =>
    e.event === 'time' && e.serial === id)?.data, serial);
  assert.ok(paused && !paused.playing && paused.fraction > 0);
  // Swift's previous/next actions both dispatch word(index).
  for (const whole of [true,false]) {
    if (!whole) await run('press',{id:'single'});
    for (const index of [0,1,0]) {
      const state = await run('word',{index});
      assert.equal(state.whole,whole);
      assert.equal(state.tokens.findIndex(t => t.selected),index);
      assert.equal(state.tokens[index].id,m.tokens[index].id);
      await run('pause');
    }
  }
  assert.ok((await run('press',{id:'sentence'})).whole);
  await run('pause');
}

async function main() {
  const suites = {controls, ...Object.fromEntries(Object.entries(sources).map(([name,file]) => [name,load(file)]))};
  const report = {sources, summary:[], playback:[], failures:[], errors:[], cases:[]};
  const browser = await chromium.launch(browserArgs);
  let serial = 1;
  try {
    const player = await open(browser);
    const {run, page, errors} = player;
    await run('setup',{lang:'asl',english:false,speed:1,tone:0});
    for (const lang of ['asl','csl']) {
      for (const [query,mixed] of [[controls[2][0],false],['小张要一杯芋泥波波',true]]) {
        try {
          await exercise(player,lang,query,serial++,mixed);
          report.playback.push({lang,query,passed:true});
        } catch (e) {
          report.playback.push({lang,query,passed:false});
          report.failures.push({lang,query,issues:[String(e)]});
        }
      }
      for (const [suite,rows] of Object.entries(suites)) for (const english of [false,true]) {
        const group = {suite,lang,input:english?'en':'zh'};
        const stats = {...group,total:rows.length,passed:0,withoutLetters:0,mixed:0,lettersOnly:0,
          whole:0,single:0,metadata:{},spans:0,loops:0,located:0,unmarkedLetters:0};
        for (let start=0; start < rows.length; start+=12) {
          const batch = rows.slice(start,start+12);
          const results = await page.evaluate(inspect,{batch,lang,english,base:serial});
          serial += batch.length;
          results.forEach((res,i) => {
            const record = {...group,index:start+i+1,query:batch[i][Number(english)],...res};
            report.cases.push(record);
            if (res.issues.length) report.failures.push(record);
            else {
              stats.passed++;
              stats[!res.letters?'withoutLetters':res.letters===res.ids.length?'lettersOnly':'mixed']++;
              stats[res.ids.length===1?'single':'whole']++;
            }
            for (const key of ['spans','loops','located','unmarkedLetters']) stats[key] += res[key] || 0;
            for (const {mode} of res.metadata || []) stats.metadata[mode] = (stats.metadata[mode] || 0)+1;
          });
        }
        report.summary.push(stats);
        console.log(JSON.stringify(stats));
      }
    }
    report.errors.push(...errors);
  } finally { await browser.close(); }
  report.passed = !report.errors.length && !report.failures.length;
  if (!dev) fs.writeFileSync('.qa/continuity.json',JSON.stringify(report,null,2)+'\n');
  if (!report.passed) {
    console.error('Errors:',report.errors,'Failures:',report.failures.length);
    for (const f of report.failures.slice(0,12)) console.error(f.lang,f.input,f.index,f.query,f.issues);
    process.exitCode = 1;
  } else console.log('Offline continuity checks passed:',report.cases.length,'queries,',report.playback.length,'playback checks');
}
main().catch(e=>{ console.error(e); process.exitCode=1; });
