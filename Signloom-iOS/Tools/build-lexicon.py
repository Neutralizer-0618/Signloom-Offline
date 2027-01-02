"""Build the optional, separate CC-CEDICT derivative. No network or user queries.
Usage: python3 Tools/build-lexicon.py .qa/cedict.gz .qa/readings
Only a single unambiguous short written form may be offered as an English spelling.
The spelling data never define 3D signs or hand movements.
"""
from collections import defaultdict
from pathlib import Path
import gzip, re, sys, json
engine=Path(__file__).resolve().parents[1]/'Signloom'/'Engine'
dictionary=defaultdict(lambda:defaultdict(set))
traditional={}
def gloss(definition):
    # Exclude cross-references, notes, classifiers, names and explanations.
    if re.search(r'[\[\]{}]|abbr\.|CL:|variant of|surname |see |prefix|suffix|vulgar|derog|slang|archaic|obscene|anatomy|euphem|onomat|classifier|offensive|literary|proverb|dialect|used in|loanword',definition,re.I):return ''
    value=re.sub(r'^to ','',definition.strip())
    return value if re.fullmatch('[a-z]+(?:[ -][a-z]+)?',value) and 2<=len(value)<=18 else ''
with gzip.open(sys.argv[1],'rt',encoding='utf8') as f:
    for line in f:
        if line.startswith('#! date='): stamp=line.strip().split('=')[1]
        if line.startswith('#'): continue
        m=re.fullmatch(r'(\S+) (\S+) \[(.+?)\] /(.+)/',line.strip())
        if not m: continue
        t,s,p,defs=m.groups()
        if len(s)>9 or not re.fullmatch('[\u3400-\u9fff]+',s):continue
        syllables=re.sub('[1-5]','',p.lower().replace('u:','v')).strip()
        if not re.fullmatch('[a-z]+( [a-z]+)*',syllables): continue
        if t!=s and len(t)==len(s):
            for a,b in zip(t,s):
                if a!=b:traditional.setdefault(a,b)
        glosses=[gloss(v) for v in re.split(r'/|; ',defs)]
        dictionary[s][syllables.upper()].update(glosses)
readings=dict(row.split() for row in Path(sys.argv[2]).read_text().splitlines())
letters=defaultdict(list)
n=0
for word,defs in sorted(dictionary.items()):
    reading=next(iter(defs))
    if len(word)==1:reading=readings.get(word,reading)
    senses=defs.get(reading,set())
    en=next(iter(senses)) if len(defs)==1 and len(senses)==1 and len(word)>1 else ''
    if en:n+=1
    letters[word[0]].append(word+'\t'+reading+'\t'+en)
for ch,v in readings.items():
    if ch not in dictionary: letters[ch].append(ch+'\t'+v+'\t')
# An already simplified character (such as 宁) can occur in an old variant
# record. Do not map it back to a rare alternate in an unrelated compound.
traditional={k:v for k,v in traditional.items() if k not in dictionary and ord(v)>=0x4e00}
for k,v in {'宁':'NING','过':'GUO','段':'DUAN','花':'HUA','女':'NV','双':'SHUANG','绿':'LV','𠮷':'JI'}.items():
    assert readings[k]==v,(k,readings[k])
output={'source':'CC-CEDICT / MDBG, '+stamp+' + system transliteration','license':'CC BY-SA 4.0, see LEXICON-LICENSE.txt','count':sum(map(len,letters.values())),'glosses':n,
        'traditional':traditional,'rows':{k:'\n'.join(v) for k,v in letters.items()}}
(engine/'Lexicon.json').write_text(json.dumps(output,ensure_ascii=False,separators=(',',':')))
print(output['count'],n,stamp)

