"""Export portable, identifier-free test summaries. Run from the project folder."""
import csv
import json
from pathlib import Path
import subprocess
import sys

base=Path(__file__).resolve().parents[1]
out=base/'Docs'/'Evidence'
out.mkdir(exist_ok=True,parents=True)

def read(run,part):
    return json.loads(subprocess.check_output(['xcrun','xcresulttool','get','test-results',part,
                                               '--path',str(base/'.qa'/(run+'.xcresult'))]))
def leaves(group):
    for node in group:
        if node['nodeType']=='Test Case':
            yield node
        else:
            yield from leaves(node.get('children',[]))

def record(run):
    summary=read(run,'summary')
    tests=read(run,'tests')
    device=summary['devicesAndConfigurations'][0]['device']
    passed=summary['passedTests']
    stats={'device':device['modelName'],'os':device['osVersion'],'platform':device['platform'],
           'duration':round(summary['finishTime']-summary['startTime'],2),
           'passed':passed,'failed':summary['failedTests'],'skipped':summary['skippedTests'],
           'warnings':len(summary['runtimeWarnings']),'result':summary['result']}
    cases={n['nodeIdentifier'].replace('()',''):{
        'result':n['result'],'seconds':round(n['durationInSeconds'],3)} for n in leaves(tests['testNodes'])}
    print(json.dumps(stats,ensure_ascii=False),len(cases),'cases')
    if stats['result']!='Passed' or stats['skipped'] or passed!=len(cases):
        raise SystemExit('Select complete runs to create a final report')
    return stats,cases

def report(label):
    parts=[record(run) for run in label.split('+')]
    full=dict(parts[0][0])
    cases={}
    for stats,group in parts:
        assert all(full[k]==stats[k] for k in ['device','os','platform'])
        assert not cases.keys() & group.keys(), 'A test result would be counted twice'
        cases.update(group)
    for key in ['passed','failed','skipped','warnings','duration']:
        full[key]=round(sum(stats[key] for stats,_ in parts),2)
    full['sessions']=len(parts)
    import re
    expected=set()
    for path in list((base/'SignloomTests').glob('*.swift'))+list((base/'SignloomUITests').glob('*.swift')):
        for name in re.findall(r'^\s+(?:@MainActor\s+)?func (test\w+)\(\)',path.read_text(),re.M):
            expected.add(path.stem+'/'+name)
    assert set(cases)==expected,('Missing or unexpected tests',set(cases)^expected)
    return full,cases

if __name__=='__main__':
    if len(sys.argv)<2: raise SystemExit('Supply at least one .qa run name, without .xcresult')
    reports=[report(n) for n in sys.argv[1:]]
    assert all(set(r[1])==set(reports[0][1]) for r in reports)
    (out/'Runs.json').write_text(json.dumps([r[0] for r in reports],ensure_ascii=False,indent=2)+'\n')
    with (out/'Cases.csv').open('w',encoding='utf-8-sig',newline='') as f:
        w=csv.writer(f)
        w.writerow(['Suite','Case']+[c for (s,_) in reports for c in ['iOS '+s['os'],'Seconds '+s['os']]])
        for case in sorted(reports[0][1]):
            w.writerow(case.split('/')+[c for _,r in reports for c in [r[case]['result'],r[case]['seconds']]])
