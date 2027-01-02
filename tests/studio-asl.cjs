// Run with Node 18+ from any directory. No network or browser is needed.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const read = file => fs.readFileSync(path.join(__dirname, '..', file), 'utf8');
const html = read('index.html');
assert.ok(html === read('Signloom.html'), 'The 2D site and offline copy must match.');
const context = vm.createContext({});
context.window = context;
const bundles = ['signs', 'introductions', 'asl-extra', 'asl-daily', 'daily',
  'romanize', 'lexicon', 'vendor/transliteration', 'engine'];
for (const name of bundles) {
  const start = '<script data-bundle="' + name + '.js">';
  const index = html.indexOf(start);
  assert.ok(index >= 0, 'Missing bundle ' + name);
  vm.runInContext(html.slice(index + start.length, html.indexOf('</script>', index)), context);
}
const plan = text => context.Engine.analyze(text, 'asl');
const seq = text => Array.from(plan(text).units, u => u.id || u.text).join(' ');
assert.equal(seq('我想订一张桌子。'), 'me want RESERVE digit1 TABLE');
assert.equal(seq('我不想预订两张餐桌。'), 'me not want RESERVE digit2 TABLE');
const weather = '真希望雨能一直下啊';
assert.equal(seq(weather), 'HOPE can RAIN CONTINUE');
assert.ok(plan(weather).flags.includes('weatherGloss'));
assert.equal(seq('真希望雨能一直下啊！明天再见。'), 'HOPE can RAIN CONTINUE tomorrow goodbye');
assert.equal(seq('我真希望這場雪可以一直下呀。'), 'me HOPE can SNOW CONTINUE');
assert.equal(seq('我不希望一直下雨。'), 'me not HOPE RAIN CONTINUE');
assert.equal(seq('我希望雨不能一直下。'), 'me HOPE not can RAIN CONTINUE');
assert.equal(plan('希望雨一直下吗').units.at(-1).question, 'q');
assert.ok(!plan('我希望你可以不停地下来').flags.includes('weatherGloss'));
assert.equal(plan('我叫陈小红').units.at(-1).how, 'pinyin');
assert.equal(seq('I am drinking water.'), 'me drink water');
assert.equal(seq('I need drinking water.'), 'me need water');
assert.equal(seq('This is drinking water.'), 'this water');
assert.equal(seq('I want to book a table.'), 'me want RESERVE TABLE');
assert.equal(seq('I want a book.'), 'me want book');
assert.equal(seq('I am like you.'), 'me SIMILAR you');
assert.equal(seq('I like you.'), 'me like you');
console.log('2D ASL planner checks passed.');
