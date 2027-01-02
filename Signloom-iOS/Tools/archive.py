"""Create the portable Xcode source archive and verify every entry after extraction.
Run in the delivered project with python3 Tools/archive.py <new-file.zip> <new-directory>.
No project generation, Git operation, account or network is needed.
"""
from pathlib import Path
import argparse, hashlib, json, os, re, zipfile, plistlib

def files(root):
    for path in ['README.md','.gitignore','Signloom.xcodeproj/project.pbxproj',
                 'Signloom.xcodeproj/xcshareddata/xcschemes/Signloom.xcscheme']:
        yield Path(path)
    accepted={
        'Signloom':{'.swift','.json','.css','.js','.html','.txt','.png','.xcprivacy','.plist'},
        'SignloomTests':{'.swift'},
        'SignloomUITests':{'.swift'},
        'Tools':{'.swift','.py','.mjs','.cjs','.html'},
        'Docs':{'.md','.html','.json','.csv','.png'}
    }
    for name,extensions in accepted.items():
        for p in sorted((root/name).rglob('*')):
            rel=p.relative_to(root)
            if any(i.startswith('.') or i in ('__pycache__','xcuserdata') for i in rel.parts): continue
            if p.is_dir():continue
            if p.is_symlink() or p.suffix not in extensions:
                raise ValueError('Unexpected item in distribution: '+str(rel))
            yield rel

def build_id(base,paths):
    identifier=hashlib.sha256()
    for p in sorted(paths):
        if p.parts[0] in ('Docs','Tools','README.md','.gitignore'): continue
        identifier.update(str(p).encode()+b'\0')
        identifier.update(hashlib.sha256((base/p).read_bytes()).digest())
    return identifier.hexdigest()

def main():
    a=argparse.ArgumentParser()
    a.add_argument('archive',type=Path)
    a.add_argument('extract',type=Path)
    opt=a.parse_args()
    root=Path(__file__).resolve().parents[1]
    paths=list(files(root))
    assert len(set(paths))==len(paths)
    assert not opt.archive.exists() and not opt.extract.exists(), 'Choose new file and folder names'
    privacy=plistlib.loads((root/'Signloom/PrivacyInfo.xcprivacy').read_bytes())
    assert not privacy['NSPrivacyTracking'] and not privacy['NSPrivacyCollectedDataTypes']
    project=(root/'Signloom.xcodeproj/project.pbxproj').read_text()
    assert 'DEVELOPMENT_'+'TEAM =' not in project
    engine=root/'Signloom/Engine'
    for label,digest in [('Signloom-Hands.html','bad5a5ea514ff893c9716b71372f3b14d964aa5b7b749adb073d53848e76ed2f'),
                         ('Signloom.html','85d553e4f5794db4828bb58bd3130903be7cee7fdfd266aaa57e67bd3b9c2d36')]:
        assert hashlib.sha256((engine/label).read_bytes()).hexdigest()==digest
    assert len(json.loads((engine/'Library.json').read_text()))+len(json.loads((engine/'Contrasts.json').read_text()))==1405
    words=json.loads((engine/'Words.json').read_text())
    assert len(words)==2127
    assert sum(1 for row in words if row.get("signID"))==33
    assert sum(1 for row in words if row.get("plan"))==132
    for resource in ('SmartSearch.js','SentencePlan.js','WordForms.json','PhraseForms.json','Spanish.json','Avatar.js','Continuity.js','EverydayTerms.json','Lexicon.json'):
        assert (engine/resource).stat().st_size>1000
    for p in paths:
        assert not (root/p).is_symlink()
        if p.suffix!='.png':
            contents=(root/p).read_text()
            assert not re.search(r'/(?:Users|Volumes)/[^/\s]+/|file:/{3}\w+|BEGIN [A-Z ]*PRIVATE KEY----|gh[pousr]_[A-Za-z0-9]{28,}',contents),p
    prefix='Signloom-iOS'
    with zipfile.ZipFile(opt.archive,'x',compression=zipfile.ZIP_DEFLATED,compresslevel=8) as z:
        for f in paths: z.write(root/f,str(prefix/f))
    with zipfile.ZipFile(opt.archive) as z:
        assert z.testzip() is None
        assert set(z.namelist())==set(str(prefix/f) for f in paths)
        opt.extract.mkdir(parents=True,exist_ok=False)
        z.extractall(opt.extract)
    copy=opt.extract/prefix
    for p in paths:
        assert (copy/p).read_bytes()==(root/p).read_bytes(),p
    assert build_id(root,paths)==build_id(copy,paths)
    print('Source files',len(paths),'ZIP bytes',opt.archive.stat().st_size)
    print('App and tests content SHA256',build_id(root,paths))
    print('Archive SHA256',hashlib.sha256(opt.archive.read_bytes()).hexdigest())
if __name__=='__main__': main()
