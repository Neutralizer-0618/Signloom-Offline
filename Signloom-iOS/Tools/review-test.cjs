// Visual checks for the handoff page using the packaged data, with networking off.
const {chromium}=require('playwright');
const {browserArgs}=require('./player-test.cjs');
const assert=require('node:assert/strict');
const path=require('node:path');
const fs=require('node:fs');
const {pathToFileURL,fileURLToPath}=require('node:url');
(async()=>{
  fs.mkdirSync('.qa',{recursive:true});
  const b=await chromium.launch(browserArgs);
  const url=pathToFileURL(path.resolve('Docs/Review.html')).href;
  const errs=[];
  try{
    const page=await b.newPage({reducedMotion:'reduce'});
    page.on('pageerror',e=>errs.push(e.message));
    await page.context().setOffline(true);
    await page.goto(url);
    const links=await page.evaluate(()=>Array.from(document.links).map(a=>a.href).filter(h=>h.startsWith('file:')));
    for(const h of links)if(!fs.existsSync(fileURLToPath(h)))errs.push(path.basename(fileURLToPath(h)));
    const buttons=page.locator('.choice');
    const total=await buttons.count();
    assert.equal(total,20);
    const changes=await page.locator('details').count();
    assert.ok(changes>=52);
    const tasks=page.locator('.checklist input');
    assert.equal(await tasks.count(),5);
    for(const width of [1366,834,390,320]){
      await page.setViewportSize({width,height:width===1366?820:852});
      await page.evaluate(()=>window.scrollTo(0,0));
      if(width>=390)await page.screenshot({path:'.qa/review-'+width+'.png'});
      for(let n=1;n<=total;n++){
        await buttons.nth(n%total).click();
        await page.locator('#preview').evaluate(el=>el.decode());
        assert.equal(await page.locator('.choice[aria-pressed="true"]').count(),1);
        assert.ok(await page.evaluate(()=>document.body.scrollWidth<=window.innerWidth+1));
      }
      for(let i=0;i<5;i++){
        await tasks.nth(i).check();
        assert.equal(await page.locator('#count').textContent(),'已试 '+(i+1)+' / 5 项');
      }
      await page.locator('#addNotes').click();
      await page.locator('#model').fill('iPhone · '+width);
      await page.locator('#dialect').selectOption({index:1});
      await page.locator('#part').selectOption({index:2});
      await page.locator('#reproduce').fill('你想喝水吗？ · 0.5×');
      await page.locator('#note').fill('第 4 个动作\n<试用> & 第二行');
      assert.ok(await page.evaluate(()=>document.body.scrollWidth<=window.innerWidth+1));
      const [file]=await Promise.all([page.waitForEvent('download'),page.locator('#notes button').click()]);
      const result=fs.readFileSync(await file.path(),'utf-8');
      for(const substring of ['iPhone · '+width,'中国手语 CSL','表情与时机','你想喝水吗？ · 0.5×','<试用> & 第二行','第 '+changes+' 轮'])assert.ok(result.includes(substring),substring);
      assert.equal(result.split('[x] ').length,6);
      await file.delete();
      await page.locator('#addNotes').click();
      await page.locator('#reset').click();
      assert.equal(await page.locator('#count').textContent(),'已试 0 / 5 项');
      assert.equal(await page.locator('.checklist input:checked').count(),0);
      await page.locator('#filter').click();
      assert.ok(await page.locator('tr[data-spell="0"]:visible').count()===0);
      await page.locator('#filter').click();
      assert.equal(await page.locator('tbody tr:visible').count(),30);
      await page.locator('#expandTopics').click();
      assert.equal(await page.locator('#topicList article:visible').count(),10);
      assert.ok(await page.evaluate(()=>document.body.scrollWidth<=window.innerWidth+1));
      await page.locator('#expandTopics').click();
      await page.locator('#q').fill('表情');
      assert.ok(await page.locator('details:visible').count()>=4);
      await page.locator('#q').clear();
      await page.locator('details summary').first().click();
      assert.ok(await page.evaluate(()=>document.body.scrollWidth<=window.innerWidth+1));
      await page.locator('details summary').first().click();
    }
    console.log('Checked 4 viewports,',total,'views,',changes,'rounds and',links.length,'local links');
    assert.deepEqual(errs,[]);
  }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
