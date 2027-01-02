"""Run the unchanged XCTest cases in independent sessions on one booted Simulator.
Usage: python3 Tools/run-suite.py <Simulator-UDID> <report-name> [--derived <directory>]
Never installs to a physical phone. Does not change the simulator's configuration.
"""
import argparse
import json
from pathlib import Path
import os
import re
import subprocess
import sys
import uuid

def main():
    a=argparse.ArgumentParser(description=__doc__)
    a.add_argument('simulator',type=uuid.UUID)
    a.add_argument('report')
    a.add_argument('--derived',type=Path)
    a.add_argument('--batch',type=int,default=5)
    opt=a.parse_args()
    assert opt.batch>=1 and re.fullmatch(r'[\w-]+',opt.report)
    os.chdir(Path(__file__).resolve().parents[1])
    root=Path('.qa').resolve()
    (root/'logs').mkdir(parents=True,exist_ok=True)
    dest=str(opt.simulator).upper()
    systems=json.loads(subprocess.check_output(['xcrun','simctl','list','devices','booted','-j']))['devices']
    if not any(d['udid']==dest and 'iPhone' in d['deviceTypeIdentifier'] for group in systems.values() for d in group):
        raise SystemExit('Choose a booted iPhone Simulator using xcrun simctl list devices booted')
    names=sorted(re.findall(r'^\s+(?:@MainActor\s+)?func (test\w+)\(\)',Path('SignloomUITests/FlowTests.swift').read_text(),re.M))
    assert len(names)==len(set(names)) and len(names)>0
    groups=[['SignloomTests']]+[['SignloomUITests/FlowTests/'+name for name in names[i:i+opt.batch]]
                               for i in range(0,len(names),opt.batch)]
    derived=opt.derived or (root/'DerivedData')
    args=['xcodebuild','-project','Signloom.xcodeproj','-scheme','Signloom',
            '-derivedDataPath',str(derived.resolve()),'-jobs','4',
            '-destination','platform=iOS Simulator,id='+dest,
            '-parallel-testing-enabled','NO','-test-timeouts-enabled','YES',
            '-default-test-execution-time-allowance','120','-maximum-test-execution-time-allowance','150']
    tested=[]
    for n,cases in enumerate(groups):
        run=opt.report+'-'+str(n)
        log=root/'logs'/(run+'.log')
        result=root/(run+'.xcresult')
        if log.exists() or result.exists():raise SystemExit('Use a new report name')
        print('Session',n+1,'of',len(groups),*[c.split('/')[-1] for c in cases],flush=True)
        command=args+['test' if not n else 'test-without-building','-resultBundlePath',str(result)]
        command+=['-only-testing:'+case for case in cases]
        with log.open('w') as f:
            completed=subprocess.run(command,stdout=f,stderr=subprocess.STDOUT)
        if completed.returncode:
            print('Stopped at',log.name,'because the test session did not pass.',flush=True)
            return completed.returncode
        tested.append(run)
        print('Passed',run,flush=True)
    print('Supply this argument to Tools/report-tests.py:', '+'.join(tested))
    return 0

if __name__=='__main__':
    sys.exit(main())
