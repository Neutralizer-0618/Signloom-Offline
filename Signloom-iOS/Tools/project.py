"""Rebuild the checked-in Xcode project if adding source files outside Xcode.
No script execution or dependencies are required by any app target.
"""
import hashlib
from pathlib import Path
from xml.sax.saxutils import escape
ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'Signloom.xcodeproj'
OUT.mkdir(exist_ok=True)
APP = 'Signloom'
bundle = 'com.chrisnocaps.signloom.practice'
targets = [APP, APP+'Tests', APP+'UITests']
names = ['Debug', 'Release']
objects = {}
def uid(key):
    return hashlib.sha1(key.encode()).hexdigest()[:24].upper()
def obj(key, isa, **values):
    identifier = uid(key)
    objects[identifier] = {'isa': isa, **values}
    return identifier
def fmt(item):
    if isinstance(item,dict):
        return '{\n'+'\n'.join('\t'+k+' = '+fmt(v)+';' for k,v in item.items())+'\n}'
    if isinstance(item,list):
        return '( '+''.join(fmt(v)+', ' for v in item)+')'
    if isinstance(item,int):
        return str(item)
    if item and all(x in 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_-0123456789.' for x in item):
        return item
    return '"'+item.replace('\\','\\\\').replace('"','\\"')+'"'
def group(path):
    children=[]
    for f in sorted((ROOT/path).iterdir()):
        rel=f.relative_to(ROOT).as_posix()
        if f.name.startswith('.'): continue
        if f.is_dir() and f.name!='Engine' and f.suffix!='.xcassets':
            children.append(group(rel))
            continue
        kind={'.swift':'sourcecode.swift','.xcassets':'folder.assetcatalog','.plist':'text.plist.xml','.xcprivacy':'text.xml'}.get(f.suffix)
        if f.name=='Engine': kind='folder'
        if not kind: continue
        ref=obj(rel,'PBXFileReference',lastKnownFileType=kind,path=f.name,sourceTree='<group>')
        children.append(ref)
        if f.suffix!='.plist':
            phase='Sources' if f.suffix=='.swift' else 'Resources'
            phases[phase].append(obj(rel+'-build','PBXBuildFile',fileRef=ref))
    return obj(path,'PBXGroup',children=children,path=Path(path).name,sourceTree='<group>')
def configurations(key,settings):
    refs=[]
    for name in names:
        debug=name=='Debug'
        s=settings.copy()
        if key=='project':
            s.update(DEBUG_INFORMATION_FORMAT='dwarf' if debug else 'dwarf-with-dsym',
                     ENABLE_TESTABILITY='YES' if debug else 'NO',
                     SWIFT_OPTIMIZATION_LEVEL='-Onone' if debug else '-O',
                     SWIFT_ACTIVE_COMPILATION_CONDITIONS='DEBUG $(inherited)' if debug else '$(inherited)',
                     ONLY_ACTIVE_ARCH='YES' if debug else 'NO',
                     GCC_OPTIMIZATION_LEVEL=0 if debug else 's')
            if not debug: s.update(SWIFT_COMPILATION_MODE='wholemodule', VALIDATE_PRODUCT='YES')
        refs.append(obj(key+name,'XCBuildConfiguration',name=name,buildSettings=s))
    return obj(key+'-configs','XCConfigurationList',buildConfigurations=refs,defaultConfigurationIsVisible=0,defaultConfigurationName='Release')
allTargets=[]
productRefs=[]
groups=[]
attrs={}
for n,target in enumerate(targets):
    sources=list((ROOT/target).rglob('*.swift'))
    assert len({s.name for s in sources}) == len(sources), 'Duplicate Swift filename in '+target
    phases={'Sources':[], 'Frameworks':[], 'Resources':[]}
    groups.append(group(target))
    build=[]
    for kind,files in phases.items():
        build.append(obj(target+kind,'PBX'+kind+'BuildPhase',files=files,buildActionMask=2147483647,runOnlyForDeploymentPostprocessing=0))
    product=obj(target+'-output','PBXFileReference',explicitFileType='wrapper.cfbundle' if n else 'wrapper.application',includeInIndex=0,path=target+('.xctest' if n else '.app'),sourceTree='BUILT_PRODUCTS_DIR')
    productRefs.append(product)
    dependencies=[]
    settings=dict(CODE_SIGN_STYLE='Automatic', PRODUCT_BUNDLE_IDENTIFIER=bundle+['','.tests','.ui'][n],
                  PRODUCT_NAME='$(TARGET_NAME)', GENERATE_INFOPLIST_FILE='YES', MARKETING_VERSION='1.0',
                  CURRENT_PROJECT_VERSION='1',LD_RUNPATH_SEARCH_PATHS=['$(inherited)','@executable_path/Frameworks']+(['@loader_path/Frameworks'] if n else []))
    attr={'CreatedOnToolsVersion':'16.2'}
    if n:
        proxy=obj(target+'proxy','PBXContainerItemProxy',containerPortal=uid('root'),proxyType=1,remoteGlobalIDString=uid(APP+'-target'),remoteInfo=APP)
        dependencies.append(obj(target+'dependency','PBXTargetDependency',target=uid(APP+'-target'),targetProxy=proxy))
        attr.update(TestTargetID=uid(APP+'-target'))
        if n==1: settings.update(TEST_HOST='$(BUILT_PRODUCTS_DIR)/Signloom.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/Signloom',BUNDLE_LOADER='$(TEST_HOST)')
        else: settings.update(TEST_TARGET_NAME=APP)
    else:
        settings.update(INFOPLIST_FILE='Signloom/Info.plist',INFOPLIST_KEY_UIApplicationSceneManifest_Generation='YES',
                        INFOPLIST_KEY_UILaunchScreen_Generation='YES',
                        INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents='YES',
                        INFOPLIST_KEY_CFBundleDisplayName='Signloom',
                        INFOPLIST_KEY_LSApplicationCategoryType='public.app-category.education')
        if (ROOT/'Signloom/Assets.xcassets/AppIcon.appiconset').exists(): settings.update(ASSETCATALOG_COMPILER_APPICON_NAME='AppIcon',ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME='AccentColor')
    ref=obj(target+'-target','PBXNativeTarget',buildConfigurationList=configurations(target,settings),buildPhases=build,buildRules=[],dependencies=dependencies,name=target,productName=target,productReference=product,productType='com.apple.product-type.'+['application','bundle.unit-test','bundle.ui-testing'][n])
    attrs[ref]=attr
    allTargets.append(ref)
products=obj('products','PBXGroup',children=productRefs,name='Products',sourceTree='<group>')
main=obj('main','PBXGroup',children=groups+[products],sourceTree='<group>')
shared=dict(CLANG_ENABLE_MODULES='YES',CLANG_ENABLE_OBJC_ARC='YES',SDKROOT='iphoneos',
            SUPPORTED_PLATFORMS='iphoneos iphonesimulator',SUPPORTS_MACCATALYST='NO',TARGETED_DEVICE_FAMILY='1',
            IPHONEOS_DEPLOYMENT_TARGET='17.0',SWIFT_VERSION='5.0',SWIFT_EMIT_LOC_STRINGS='YES',
            ALWAYS_SEARCH_USER_PATHS='NO',ENABLE_USER_SCRIPT_SANDBOXING='YES',
            ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS='YES')
root=obj('root','PBXProject',attributes=dict(BuildIndependentTargetsInParallel='YES',LastSwiftUpdateCheck='1620',LastUpgradeCheck='1620',TargetAttributes=attrs),
         buildConfigurationList=configurations('project',shared),compatibilityVersion='Xcode 14.0',
         developmentRegion='en',hasScannedForEncodings=0,knownRegions=['en','zh-Hans','Base'],mainGroup=main,productRefGroup=products,projectDirPath='',projectRoot='',targets=allTargets)
(OUT/'project.pbxproj').write_text('// !$*UTF8*$!\n'+fmt(dict(archiveVersion=1,classes={},objectVersion=56,objects=objects,rootObject=root))+'\n')
scheme=OUT/'xcshareddata/xcschemes/Signloom.xcscheme'
scheme.parent.mkdir(exist_ok=True,parents=True)
def ref(i=0):
    return f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{allTargets[i]}" BuildableName="{escape(targets[i])}{".xctest" if i else ".app"}" BlueprintName="{targets[i]}" ReferencedContainer="container:Signloom.xcodeproj"/>'
scheme.write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1620" version="1.7">
  <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES">
    <BuildActionEntries>
      <BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">
        {ref()}
      </BuildActionEntry>
    </BuildActionEntries>
  </BuildAction>
  <TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES">
    <MacroExpansion>{ref()}</MacroExpansion>
    <Testables>
      <TestableReference skipped="NO" parallelizable="NO">{ref(1)}</TestableReference>
      <TestableReference skipped="NO" parallelizable="NO">{ref(2)}</TestableReference>
    </Testables>
  </TestAction>
  <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="NO">
    <BuildableProductRunnable runnableDebuggingMode="0">{ref()}</BuildableProductRunnable>
  </LaunchAction>
  <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES">
    <BuildableProductRunnable runnableDebuggingMode="0">{ref()}</BuildableProductRunnable>
  </ProfileAction>
  <AnalyzeAction buildConfiguration="Debug"/>
  <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>
''')
