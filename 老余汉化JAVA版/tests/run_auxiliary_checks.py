"""Refresh native parsing, overlay, layout and font reuse checks for this artifact."""
import json
import subprocess
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
GAME=Path('E:/Steam/steamapps/common/ProjectZomboid')
JAVA=Path('C:/Program Files/Java/jdk-25.0.3/bin/java.exe')
BUILD=ROOT/'build/viewpoint'
metadata=json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
snapshot=ROOT/metadata['upstreamAudit']['snapshot']
vp=snapshot/'3809306528/mods/Viewpoint/42/media/java/client/Viewpoint.jar'
pz=snapshot/'3805285544/mods/PZ_Optimization/42'
runtime=BUILD/'LaoYuTranslationJava-runtime.jar'
package=ROOT/'Contents/mods/LaoYuTranslationJava/42/media/java/client/LaoYuTranslationJava.jar'
cp=';'.join(map(str,[BUILD/'test-classes',runtime,GAME/'projectzomboid.jar',vp,pz/'pzopt-classes']))
commands=[
    ('pzopt-java.log','laoyu.pzopt.PzoptVerification',[pz/'pzopt-classes/pzopt/Overlay.class'],True),
    ('pzopt-layout.log','laoyu.pzopt.PzoptLayoutVerification',[ROOT,pz/'pzopt-classes/media/lua/client/pzopt/pzopt_mainscreen_menu.lua'],False),
    ('pzopt-performance.log','laoyu.pzopt.PzoptPerformanceVerification',[],False),
    ('font-reuse.log','laoyu.viewpoint.FontReuseVerification',[],False),
    ('advanced-throwables.log','laoyu.viewpoint.AdvancedThrowablesVerification',[ROOT,snapshot/'3813194971/mods/ViewpointAdvancedThrowables/42'],False),
]
for log,main,args,agent in commands:
    command=[str(JAVA),'-Xverify:all','--enable-native-access=ALL-UNNAMED','-Dfile.encoding=UTF-8','-Dstdout.encoding=UTF-8','-Dstderr.encoding=UTF-8']
    if agent:command+=['-javaagent:'+str(package)]
    command+=['-cp',cp,main,*map(str,args)]
    result=subprocess.run(command,cwd=GAME,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=90)
    output=result.stdout.decode('utf-8',errors='replace')
    (BUILD/log).write_text(output,encoding='utf-8')
    print(output if result.returncode else '\n'.join(s for s in output.splitlines() if s.startswith(('PASS_','PREPARE_','PZOPT_CACHED'))),flush=True)
    if result.returncode:raise SystemExit(result.returncode)
command=[str(JAVA),'-Dfile.encoding=UTF-8','-Dstdout.encoding=UTF-8','-Dstderr.encoding=UTF-8','-cp',
    str(ROOT.parent/'老余自用汉化/tests/bin')+';'+str(GAME/'projectzomboid.jar'),'NativeTranslationProbe',
    str(ROOT/'Contents/mods/LaoYuTranslationJava/common')]
result=subprocess.run(command,cwd=GAME,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=60)
output=result.stdout.decode('utf-8',errors='replace')
(BUILD/'native-translations.log').write_text(output,encoding='utf-8')
print(output if result.returncode else '\n'.join(s for s in output.splitlines() if s.startswith('PASS_')),flush=True)
raise SystemExit(result.returncode)
