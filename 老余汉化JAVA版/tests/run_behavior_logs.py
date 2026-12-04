"""Run each real-game display regression in its own JVM and keep the logs the verify_*.py scripts read."""
from pathlib import Path
import json,subprocess

ROOT=Path(__file__).resolve().parents[1]
GAME=Path('E:/Steam/steamapps/common/ProjectZomboid')
UP=ROOT/json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))['upstreamAudit']['snapshot']
JDK=Path('C:/Program Files/Java/jdk-25.0.3/bin')
BUILD=ROOT/'build/viewpoint'
vp=UP/'3809306528/mods/Viewpoint/42/media/java/client/Viewpoint.jar'
pz=UP/'3805285544/mods/PZ_Optimization/42'
mods=[vp,UP/'3811979289/mods/ProjectViewpointDistantHorizon/42/media/java/client/ProjectViewpointDistantHorizon.jar',
 ROOT/'build/workshop-snapshot-1.12.0/3811587776/mods/ViewpointThirdPerson/42.21/media/java/client/viewpointthirdperson.jar',
 UP/'3811141563/mods/ViewpointSourceMovement/42/media/java/SourceMovement.jar',
 UP/'3811645644/mods/ProjectViewpointParkour/42/media/java/ProjectViewpointParkour.jar']
cp=';'.join(map(str,[BUILD/'test-classes',BUILD/'LaoYuTranslationJava-runtime.jar',GAME/'projectzomboid.jar',*mods,pz/'pzopt-classes']))
game=str(UP).replace('\\','/')+'/'
runs=[(['java-behavior.log'],'laoyu.viewpoint.ViewpointVerification',[vp]),
 (['shader-behavior.log'],'laoyu.viewpoint.ShaderLanguageVerification',[ROOT.parent/'.planning/2026-10-06-vp-shader-qol-cn/packs',
   ROOT/'translation_reviews/shader-bundle-20261006.json',ROOT/'translation_sources/ShaderPacks/charset.txt']),
 (['pzopt-lua.log'],'laoyu.pzopt.PzoptLuaVerification',[ROOT,pz]),
 (['viewpoint-addons.log'],'laoyu.viewpoint.ViewpointAddonsVerification',[ROOT,game]),
 (['viewpoint-addons-core.log'],'laoyu.viewpoint.ViewpointAddonsVerification',[ROOT,game,'ProjectViewpointQOL']),
 (['lua-behavior.log','keybind-behavior.log'],'laoyu.viewpoint.Viewpoint016Verification',[ROOT,game]),
 (['interface-behavior.log'],'laoyu.viewpoint.InterfaceVerification',[ROOT,game])]
for logs,main,args in runs:
    cmd=[str(JDK/'java.exe'),'-Xverify:all','--enable-native-access=ALL-UNNAMED','-Dfile.encoding=UTF-8','-Dstdout.encoding=UTF-8','-Dstderr.encoding=UTF-8',
     '-javaagent:'+str(BUILD/'font-graphics-fixture.jar'),
     '-javaagent:'+str(ROOT/'Contents/mods/LaoYuTranslationJava/42/media/java/client/LaoYuTranslationJava.jar'),
     '-cp',cp,main,*map(str,args)]
    result=subprocess.run(cmd,cwd=GAME,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=300)
    text=result.stdout.decode('utf-8',errors='replace')
    for log in logs:(BUILD/log).write_text(text,encoding='utf-8')
    print(main,result.returncode,flush=True)
    print(text if result.returncode else '\n'.join(line for line in text.splitlines() if line.startswith('PASS_')),flush=True)
    if result.returncode:raise SystemExit(result.returncode)
