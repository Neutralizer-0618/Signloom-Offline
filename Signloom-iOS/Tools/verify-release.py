"""Verify offline content and report non-personal build properties of a local iPhone .app."""
from pathlib import Path
import plistlib,json,hashlib,sys,struct,subprocess
from archive import files,build_id

def digest(data):
    return hashlib.sha256(data).hexdigest()

def loaded_content(data):
    """Compare file-backed sections of this thin arm64 product.
    Xcode embeds build paths in the symbol table. They have no stable size.
    Object file hashes here exclude linker metadata, padding and zero-fill.
    """
    sections={}
    count=struct.unpack_from('<I',data,16)[0]
    offset=32
    for _ in range(count):
        command,size=struct.unpack_from('<II',data,offset)
        assert size>=8 and offset+size<=len(data)
        if command==0x19:  # LC_SEGMENT_64
            n=struct.unpack_from('<I',data,offset+64)[0]
            assert 72+n*80<=size
            for i in range(n):
                entry=offset+72+i*80
                sect,seg,_,length,start=struct.unpack_from('<16s16sQQI',data,entry)
                if not start or not length: continue
                key='.'.join(s.rstrip(bytes(1)).decode('ascii') for s in (seg,sect))
                assert start+length<=len(data) and key not in sections
                sections[key]=digest(data[start:start+length])
        offset+=size
    assert '__TEXT.__text' in sections
    return sections

def compiled_art(path):
    # Keep every rendition and its content identity. Ignore only the build time.
    items=json.loads(subprocess.check_output(['/usr/bin/assetutil','--info',str(path)]))
    items[0].pop('Timestamp',None)
    assert any(row.get('Name')=='AppIcon' and row.get('PixelWidth')==1024 for row in items)
    assert any(row.get('Name')=='AccentColor' for row in items)
    return digest(json.dumps(items,sort_keys=True,separators=(',',':')).encode())

if len(sys.argv)!=2:raise SystemExit('Supply the iPhone Release .app path')
app=Path(sys.argv[1])
base=Path(__file__).resolve().parents[1]
info=plistlib.loads((app/'Info.plist').read_bytes())
policy=plistlib.loads((app/'PrivacyInfo.xcprivacy').read_bytes())
binary=(app/info['CFBundleExecutable']).read_bytes()
assert binary[:4]==bytes((207,250,237,254))
assert int.from_bytes(binary[4:8],'little')==0x0100000C
assert info['UIDeviceFamily']==[1] and info['DTPlatformName']=='iphoneos'
assert sorted(info['CFBundleLocalizations'])==['en','es','zh-Hans','zh-Hant']
assert 'NSCameraUsageDescription' not in info and 'NSMicrophoneUsageDescription' not in info
assert 'NSAppTransportSecurity' not in info
assert (app/'Assets.car').is_file()
assert not policy['NSPrivacyTracking'] and not policy['NSPrivacyCollectedDataTypes']
assert not any(p.suffix in ['.swift','.xcresult','.mobileprovision','.mp4','.jpg'] for p in app.rglob('*'))
engine=base/'Signloom'/'Engine'
assets={p.name:p.read_bytes() for p in engine.iterdir() if p.is_file() and not p.name.startswith('.')}
assert set(p.name for p in (app/'Engine').iterdir())==set(assets)
for key,value in assets.items():
    assert (app/'Engine'/key).read_bytes()==value,key
report={'target':'iPhone arm64','sdk':info['DTPlatformVersion'],'minimum':info['MinimumOSVersion'],
        'bundle':info['CFBundleIdentifier'],'version':info['CFBundleShortVersionString'],
        'totalFileBytes':sum(f.stat().st_size for f in app.rglob('*') if f.is_file()),
        'appAndTestsSourceSHA256':build_id(base,files(base)),
        'signed':(app/'_CodeSignature').exists(),'trackingDeclared':policy['NSPrivacyTracking'],
        'arm64SectionsSHA256':loaded_content(binary),
        'compiledAssetsSHA256':compiled_art(app/'Assets.car'),
        'otherFilesSHA256':{str(f.relative_to(app)):digest(f.read_bytes()) for f in sorted(app.rglob('*'))
                           if f.is_file() and f.parent!=app/'Engine' and f not in [app/'Assets.car',app/info['CFBundleExecutable']]},
        'matchingAssets':{k:{'bytes':len(d),'sha256':hashlib.sha256(d).hexdigest()} for k,d in sorted(assets.items())}}
dest=base/'Docs'/'Evidence'/'Release.json'
if dest.exists():
    prior=json.loads(dest.read_text())
    different=[key for key in sorted(set(prior)|set(report))
               if key!='totalFileBytes' and report.get(key)!=prior.get(key)]
    if different: raise SystemExit('Build difference in '+', '.join(different)+'. Compare the project and toolchain before updating evidence.')
    delta=report['totalFileBytes']-prior['totalFileBytes']
    print('Verified',len(report['arm64SectionsSHA256']),'file-backed sections, compiled artwork and full resource data. Size change:',delta,'bytes')
else:
    dest.write_text(json.dumps(report,indent=2)+'\n')
print(report['target'],report['sdk'],report['totalFileBytes'],'bytes,',len(assets),'assets, signed:',report['signed'])
