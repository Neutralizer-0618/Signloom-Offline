// Run with Playwright and local Chrome. All lesson data must load offline.
const {chromium} = require('playwright');
const assert = require('node:assert/strict');
const {pathToFileURL} = require('node:url');
const path = require('node:path');

const cases = [
  ['我想订一张桌子。','me want @R @E @S @E @R @V @E digit1 table'],
  ['真希望雨能一直下啊','hope can rain continue'],
  ['我真希望这场雨能一直下呀！','me hope can rain continue'],
  ['真希望雨能一直下啊！明天再见。','hope can rain continue tomorrow goodbye'],
  ['我不希望雨一直下。','me not hope rain continue'],
  ['我希望雨停下来','me hope rain stop'],
  ['我希望你可以不停地下来','me hope you can descend come continue'],
  ['I am drinking water.','me drink water'],
  ['I want two glasses of water.','me want digit2 cup water'],
  ['I want to book a table.','me want @R @E @S @E @R @V @E table'],
  ['I am like you.','me same you'],
  ['I like you.','me like you'],
  ['You gave me a book.','you giveMe book'],
  ["Let's get coffee tomorrow and talk about what happened yesterday.",
   'tomorrow we together drink coffee chat yesterday happen'],
  ['Do you want water?', 'you want water', 'raise'],
  ['Where is the bathroom?', 'toilet where', 'wh'],
];
(async () => {
  const browser = await chromium.launch({channel:'chrome',headless:true,args:['--enable-unsafe-swiftshader']});
  try {
    const page = await browser.newPage({offline:true});
    const errors = [];
    page.on('pageerror', err => errors.push(err.message));
    const url = pathToFileURL(path.join(__dirname,'../hands/Signloom-Hands.html'));
    await page.goto(url.href+'?ui=en&lang=asl');
    for (const [query,expected,pose] of cases) {
      await page.locator('#phrase').fill(query);
      await page.locator('#submit').click();
      const ids = await page.locator('#sequence button').evaluateAll(bs=>bs.map(b=>b.dataset.sign));
      assert.equal(ids.join(' '),expected,query);
      assert.equal(await page.locator('#phrase').inputValue(),query);
      if (pose) assert.equal(await page.locator('#faceCoach').getAttribute('data-kind'),pose);
    }
    assert.deepEqual(errors,[]);
    console.log('Offline 3D checks passed',cases.length);
  } finally {
    await browser.close();
  }
})().catch(error => { console.error(error); process.exitCode=1; });
