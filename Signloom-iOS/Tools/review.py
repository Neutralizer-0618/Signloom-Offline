"""Build a local, no-network companion page from screenshots and test results."""
from pathlib import Path
import json, csv
from html import escape
import re

docs=Path(__file__).resolve().parents[1]/'Docs'
evidence=docs/'Evidence'
def read(name):
    return json.loads((evidence/name).read_text())
def fmt(line):
    line=escape(line)
    line=re.sub(r'\[([^]]+)\]\(([^)]+)\)',r'<a href="\2" target="_blank" rel="noopener">\1</a>',line)
    line=re.sub(r'\*\*(.+?)\*\*',r'<b>\1</b>',line)
    return re.sub(r'\x60([^\x60]+)\x60',r'<code>\1</code>',line)

log=(docs/'Iterations.md').read_text()
sections=re.split(r'^## ([0-9]{2}) · (.+)$',log,flags=re.M)[1:]
changes=[sections[i:i+3] for i in range(0,len(sections),3)]
assert [int(c[0]) for c in changes]==list(range(1,len(changes)+1))
assert len(changes)>=10
history=[]
for num,name,report in reversed(changes):
    paragraphs=''.join('<p>'+fmt(t.strip())+'</p>' for t in report.split('\n\n') if t.strip())
    history.append(f'<details id="round-{num}"><summary><span>{num}</span>{escape(name)}</summary><div>{paragraphs}</div></details>')

scenes=[
('v52-coffeeLesson','喝杯咖啡','下午喝咖啡，顺便聊近况','在练习页输入 “Let’s grab a coffee in the afternoon to talk about what happened recently.”，点箭头。让动作连起来播放，看看三个短语怎样跟随手势高亮。'),
('v52-coffeeTopic','跳到话题','点第三段，回到「聊天」','点英文短语 talk about what happened recently，观察「聊天」「最近」「发生」。CSL 用「聊近况」做近义练习。输入原文始终保留。'),
('v51-outingTogether','一起出去玩','什么时候可以出去转一转？','问朋友哪天一起出门，先选「一起出去玩」。看动作末尾怎样问时间。没有说和谁出门时，这是一种可能的理解。'),
('v51-outingWalk','出去走走','同一句也可以是在问散步','点「出去走走」。保留输入原文，观察「走路」和上一种练法的区别。想回头练时，可以把两种意思分别收藏。'),
('r24-handAndFace','手与脸','看同一拍里的手势和眉眼','在首屏点「整句」，从头看一遍。再点放大镜左边的人像框，让手和表情并排。点头像能单看表情。点「定位」可以停在提示对应的动作。'),
('v50-downPerson','人下来','我希望你可以不停地下来','输入原句，比较「向下」「来」「继续」的顺序。点「改练」切换为下雨的意思。'),
('v50-downRain','雨一直下','我希望雨可以不停地下','下雨是一件事。试试在同一处改回人物，再比较「下来」和「下去」。'),
('v50-wordCheck','核对新词','小林想吃麻辣烫','小林按拼音指拼。展开其余词语，核对释义或修改原句。指拼只练字母，不能代替整个手语词。'),
('v46-SpanishPreferences','切换形象','同一段表情，两种示范形象','右上角打开设置，选择界面语言和示范形象。请保留「显示表情提示」。示范形象独立于手语语种。'),
('v46-Spanish','Español','¿Quieres tomar agua?','La expresión sigue el movimiento de las manos. Elige ASL o CSL por separado. Pulsa el rostro para verlo de cerca.'),
('v46-Traditional','繁體中文','從「你想喝水嗎？」開始','在設定中選擇繁體中文。試試「我想學手語」，再點選面對面或同步對照。'),
('v46-SpanishRain','句意对照','雨继续下，还是停下来？','试着输入「我希望雨不停的下」，在西语界面输入 Espero que siga lloviendo。对照「我希望雨停下来」，观察最后的手势。'),
('guidePair','双向对照','我怎么打，对方怎么看？','选择「同步对照」，上下两幅画面共用一条时间轴。按暂停，再拖动时间轴，比较掌心和手指朝向。'),
('guideCSL','切换语种','同一句话，换一种手语','把 ASL 改为 CSL。这个问句给出的示范手势和眉眼时点都会变化。界面文字与手语语种可以独立切换。'),
('guideEnd','辨认语气','手势不变，意思变了吗？','打开「复习」里的「看眉眼，辨语气」。先看对方，选完再比较陈述和提问，没把握时可以查看答案。'),
('r13-routes','日常对话','先读懂对方，再练习回答','进入「探索」的「日常对话」。选一段约饭或聊天，先从面对面看问题，再从自己的角度练回答。'),
('r32-searchWhen','搜索换句','找出想练的那一句','点练习页的输入框，用中文、英文或西语搜索。点候选句直接学，也能按右箭头学习自己输入的话。像 ASL 的「什么时候」，同名结果可能有不同的表情提示。'),
('r35-recallReveal','双向回忆','先看手势，再揭晓原句','在复习页选「看手猜意思」，先从对方的角度观察动作，心里有答案再揭晓。自评没记住的卡片可以单独再练。'),
('r35-recallEnd','换方向','用刚才的句子练表达','完成一轮后，点另一方向，先看句子自己打。再和示范比较手形、朝向和表情。同一天再次答对同一张卡，复习计划只前进一级。'),
('r25-friendReply','轮流打字','给朋友看清原话','遇到姓名、时间或没有覆盖的句子，可在输入时点大字按钮，显示完整原文。把手机递给对方，直接换人回复。')]
choices=[]
for i,(file,label,heading,body) in enumerate(scenes):
    assert (evidence/(file+'.png')).is_file()
    choices.append(f'<button class="choice" data-shot="{file}" data-caption="{escape(heading)}" data-body="{escape(body)}" aria-pressed="{str(i==0).lower()}">{label}</button>')

data=read('everyday.json')['checks']
rows=[]
def explain(r):
    return '<td>'+('<span class="spelling">含指拼</span>' if r['spelling'] else '无需指拼')+'</td>'
for n,a in enumerate((r for r in data if r['lang']=='asl'),1):
    c=next(r for r in data if r['id']==a['id'] and r['lang']=='csl')
    rows.append(f'<tr data-spell="{int(a["spelling"] or c["spelling"])}"><td>{n:02}</td><td>{escape(a["zh"])}<small>{escape(a["en"])}</small></td>'+explain(a)+explain(c)+'</tr>')
assert len(rows)==30
runs=read('Runs.json') if (evidence/'Runs.json').exists() else []
matrix=[]
for run in runs:
    assert run['failed']==run['skipped']==0 and run['result']=='Passed'
    note = "（含单独复测）" if run.get("initialFailures") else ""
    matrix.append(f'<li><span>{run["device"]} 模拟器<br><small>iOS {run["os"]}</small></span><b>{run["passed"]} / {run["passed"]} 通过{note}</b></li>')
if not matrix:
    matrix.append('<li>模拟器整套复测进行中</li>')
tests=read('catalogue.json')
# Count both turns of a dialogue, with one row per pair, not per translation.
library=json.loads((docs.parent/'Signloom'/'Engine'/'Library.json').read_text())
turns={r['id']:r for r in library if r['shelf']=='scene'}
shelves={}
labels={'direct':'单个动作','sequence':'动作组合','mixed':'含指拼','spelled':'全指拼'}
def no_spelling(q,lang):
    return all(line[lang] in ('direct','sequence') for line in [q,turns[q['pairID']]])
def both(q):
    return no_spelling(q,'asl') and no_spelling(q,'csl')
def export_cell(text):
    return "'"+text if text.lstrip().startswith(('=','+','-','@')) else text
with (evidence/'Conversations.csv').open('w',encoding='utf-8-sig',newline='') as f:
    writer=csv.writer(f)
    writer.writerow(['场景','问题 ID','回答 ID','问题','回答','Question','Reply','ASL 问','ASL 答','CSL 问','CSL 答','两种手语都无需指拼','手形与朝向核对','表情与身体信号核对','语言和使用场景建议'])
    for q in turns.values():
        if q['reply']: continue
        a=turns[q['pairID']]
        assert a['reply'] and a['pairID']==q['id'] and a['group']==q['group']
        shelves.setdefault(q['group'],[]).append(q)
        cells=[q['group'],q['id'],a['id'],q['zh'],a['zh'],q['en'],a['en']]
        cells+=[labels[t[lang]] for lang in ('asl','csl') for t in (q,a)]
        writer.writerow([export_cell(c) for c in cells]+['是' if both(q) else '否','','',''])
topics=[]
total=[0,0,0,0]
for group,options in shelves.items():
    pair=next(q for q in options if both(q))
    answer=turns[pair['pairID']]
    numbers=[len(options)]+[sum(no_spelling(q,lang) for q in options) for lang in ('asl','csl')]+[sum(map(both,options))]
    total=[a+b for a,b in zip(total,numbers)]
    size,asl,csl,common=numbers
    topics.append(f'<article><h3>{escape(group)}<small>共 {size} 组</small></h3><div>ASL {asl} 组 · CSL {csl} 组 · <b>共同 {common} 组</b></div><p>{escape(pair["zh"])}<br>{escape(answer["zh"])}</p></article>')
assert len(shelves)==10 and total==[100,83,74,65] and len(turns)==2*total[0]

sweep=read('sweep.json')
assert not any(tests[k] for k in ['failures','translationMismatch','spellingMismatch','cueMismatch','errors'])
assert sweep['frames']==sweep['passed']
fields={'LOG':'\n'.join(history),'N':str(len(changes)),'SCENES':'\n'.join(choices),
        'DEFAULT':scenes[0][0],'TITLE':scenes[0][2],'INTRO':scenes[0][3],
        'EXAMPLES':'\n'.join(rows),'RUNS':'\n'.join(matrix),'PLANS':f'{tests["plans"]:,}',
        'FRAMES':f'{sweep["passed"]:,}'}
fields['TOPICS']=''.join(topics)
html=(Path(__file__).parent/'review.template.html').read_text()
for key,value in fields.items():
    html=html.replace('{{--'+key+'--}}',value)
assert '{{--' not in html
(docs/'Review.html').write_text(html)
print(len(changes),'iterations,',len(rows),'scenarios,',len(runs),'test runs')
