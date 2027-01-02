"""Collect screenshots attached by FlowTests in .qa/<run>.xcresult."""
import json
from pathlib import Path
import subprocess
import sys
import re
for tag in sys.argv[1:]:
    root=Path(__file__).resolve().parents[1]/'.qa'
    dest=root/('att-'+tag)
    meta=dest/'manifest.json'
    if not meta.is_file():
        subprocess.run(['xcrun','xcresulttool','export','attachments','--path',str(root/(tag+'.xcresult')),'--output-path',str(dest),'--filter','*.png'],check=True,stdout=subprocess.DEVNULL)
    for result in json.loads(meta.read_text()):
        for data in result['attachments']:
            short=data['suggestedHumanReadableName'].split('_')[0]
            short=re.sub(r'[^a-zA-Z0-9-]','',short)[:45]
            orig=dest/data['exportedFileName']
            out=dest/(short+'.png')
            if not out.exists():
                subprocess.run(['sips','-Z','890',str(orig),'--out',str(out)],check=True,stdout=subprocess.DEVNULL)
            print(short,end=' ')
    print()
