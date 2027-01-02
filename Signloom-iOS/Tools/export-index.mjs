// Optional content authoring utility. Xcode uses the checked-in JSON directly.
// node Tools/export-index.mjs <path to the original Signloom-Hands/src directory>
import fs from 'node:fs';
import path from 'node:path';
import {pathToFileURL} from 'node:url';
import assert from 'node:assert/strict';
const src=path.resolve(process.argv[2] || '../output/Signloom-Hands/src');
const url=filename=>pathToFileURL(path.join(src,filename)).href;
const load=filename=>import(url(filename));
const project = new URL('../Signloom/Engine/Library.json', import.meta.url);
const {sets,text,isDigit,isLetter,resolve}=await load('catalog.js');
const {conversations}=await load('conversations.js');
const {dailyTerms,menuTerms}=await load('materials.js');
const {byId}=await load('studio-data.js');
// Read the two private catalogue functions without modifying the authoring sources.
async function readExports(filename,names) {
  const source=fs.readFileSync(new URL(url(filename)),'utf8').replace(/from\s+['"]\.\/([^'"]+)['"]/g,
     (_,file)=>'from '+JSON.stringify(url(file)));
  return import('data:text/javascript;base64,'+Buffer.from(source+'\nexport {'+names+'};').toString('base64'));
}
const {sectionsFor,samples}=await readExports('library.js','sectionsFor');
const {labels}=await readExports('i18n.js','labels');
Object.assign(labels,{'问候':'Greetings','礼貌':'Courtesy','告别':'Goodbyes','初识':'Introductions','工作':'Work','交流':'Communication','求助':'Help','问路':'Directions','饮食':'Food & drink','表情':'Face cues','其他':'More'});
const face=[
 ['你想喝水。','You want to drink water.'],['你想喝水吗？','Do you want to drink water?'],
 ['洗手间在哪里？','Where is the bathroom?'],['我不想喝水。',"I don't want to drink water."]
];
const data=[];
const unique=row=>[...new Set(row.filter(Boolean).map(s=>String(s).trim()).filter(Boolean))];
const coverage=(s,lang)=>{
  const p=resolve(s,lang).ids;
  return !p.length||p.some(x=>!x)?'partial':p.every(isLetter)?'spelled':p.some(isLetter)?'mixed':p.length>1?'sequence':'direct'
};
function add(id,shelf,group,zh,en,aliases=[],extras={}) {
  assert(zh && en && group,id);
  const {signID,language}=extras;
  const kind=signID && isLetter(signID)?'letter':signID && isDigit(signID)?'digit':'direct';
  data.push({id,shelf,group,groupEN:labels[group] || 'More',zh,en,
    aliases:unique(aliases).filter(s=>s!==zh&&s!==en),
    asl:language?kind:coverage(zh,'asl'),csl:language?kind:coverage(zh,'csl'),...extras});
}
for (const language of ['asl','csl']) {
  for(const [name,ids] of sectionsFor(language))for(const signID of ids){
    const t=text[signID];
    const en=isDigit(signID)?'Digit '+signID.slice(-1):isLetter(signID)?'Spell '+t.label:t.en;
    const aliases=[...(t.aliases??[]),...(byId[signID]?.aliases??[])];
    add('sign.'+signID,'sign',name,t.label,en,aliases,{language,signID});
  }
}
for(const {zh,en,aliases,index,topic,reply} of conversations){
  add('turn.'+index,'scene',topic,zh,en,aliases,{pairID:'turn.'+(reply?index-1:index+1),reply});
}
for(const [shelf,rows,group] of [['daily',dailyTerms,'日常用词'],['menu',menuTerms,'菜名与搭配']]){
  for(const [key,zh,en,more] of rows)add(shelf+'.'+key,shelf,group,zh,en,(more||'').split('|'));
}
samples.forEach(([zh,en,group],i)=>add('sample.'+i,'sample',group||'其他',zh,en));
face.forEach(([zh,en],i)=>add('face.'+i,'face','表情',zh,en));
assert.equal(new Set(data.map(x=>x.id)).size,data.length);
assert.equal(data.filter(x=>x.signID).length,684);
assert.equal(data.filter(x=>x.reply).length,100);
for(const lang of ['asl','csl']){
 const pack=data.filter(x=>!x.language||x.language===lang);
 console.log(lang,pack.length,Object.fromEntries([...new Set(pack.map(t=>t[lang]))].map(k=>[k,pack.filter(x=>x[lang]===k).length])));
 console.log('Partial phrases',pack.filter(t=>t[lang]==='partial').map(x=>x.zh).slice(0,6));
}
console.log('Groups',unique(data.filter(t=>t.groupEN==='More').map(t=>t.group)));
fs.writeFileSync(project,JSON.stringify(data,null,0)+'\n');
