"""Publish the human-readable results of the offline conversation exercise."""
from pathlib import Path
import json, shutil

base=Path(__file__).resolve().parents[1]
evidence=base/'Docs'/'Evidence'
evidence.mkdir(parents=True,exist_ok=True)
testfile=base/'.qa'/'everyday.json'
data=json.loads(testfile.read_text())
checks=data['checks']
extras=data['extras']
group={lang:{r['id']:r for r in checks if r['lang']==lang} for lang in ('asl','csl')}
assert len(checks)==60 and all(len(values)==30 for values in group.values())
assert group['asl'].keys()==group['csl'].keys()
assert all(r['zhCue']==r['enCue'] and r['signs'] and all(r['signs']) for r in checks)
assert all(r['spelling']==any('@' in s for s in r['signs']) for r in checks)
assert len(extras)==10
def result(item):
    prefix='含指拼' if item['spelling'] else '无需指拼'
    return prefix+' · '+str(len(item['signs']))
def extra(item):
    if item['unknown']:
        return '部分可练，保留原文'
    return '含指拼' if item['spelling'] else '无需指拼'
def count(lang):
    return sum(not r['spelling'] for r in group[lang].values())

lines=['# 日常交流实测','',
 '这 30 句从应用内的例句和双人对话挑选，重点是认识朋友、沟通偏好、吃饭、出行和居家。样本由项目情景决定，不能据此推断聋人社群的用语频率。','',
 f'每句各用中文和英文输入，分别选择美国手语和中国手语，共 120 次。每次检查识别结果、词序、最后一个词的第三步、面对面与同步对照。可整句播放时再切换逐词和整句。ASL 有 {count("asl")}/30 句无需指拼，中国手语有 {count("csl")}/30 句无需指拼。','',
 '表中数字为播放器返回的动作单元数。相同语种下，中英文输入的动作编号和表情提示类型一致。没有指拼也可能是按词组合，实际语法、表情时机及场景适宜性仍需熟练使用者复核。','',
 '| # | 说中文 | 说英文 | ASL | 中国手语 |','|---:|---|---|---|---|']
for ix,(key,a) in enumerate(group['asl'].items(),1):
    c=group['csl'][key]
    lines.append(f"| {ix} | {a['zh']} | {a['en']} | {result(a)} | {result(c)} |")
lines+=['','## 自由输入的边界','',
        '| 输入原文 | ASL | 中国手语 |','|---|---|---|']
for row in extras:
    if row['lang']=='asl':
        c=next(x for x in extras if x['lang']=='csl' and x['query']==row['query'])
        lines.append(f"| {row['query']} | {extra(row)} | {extra(c)} |")
lines+=['',
        '姓名、菜名可能需要指拼。最后一条中的时间分隔符没有对应动作，整句功能会暂停，以免对方误解。可从输入框直接打开「大字给朋友看」，保留 Gate B12 和 4:30，交给对方回复。','',
        '[详细动作编号](Evidence/everyday.json) · [逐轮记录](Iterations.md) · [回到总览](Review.html)']
(base/'Docs'/'Everyday.md').write_text('\n'.join(lines)+'\n')
shutil.copyfile(testfile,evidence/'everyday.json')
print('Published 30 EN/ZH examples, 5 typed prompts, direct counts:',count('asl'),count('csl'))
