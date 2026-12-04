"""Run actual extension settings and display paths in an isolated JVM."""
from pathlib import Path
import json,subprocess

ROOT=Path(__file__).resolve().parents[1]
GAME=Path('E:/Steam/steamapps/common/ProjectZomboid')
UP=ROOT/json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))['upstreamAudit']['snapshot']
JDK=Path('C:/Program Files/Java/jdk-25.0.3/bin')
BUILD=ROOT/'build/viewpoint'
classes=BUILD/'test-classes';classes.mkdir(parents=True,exist_ok=True)
cp=';'.join(map(str,[classes,BUILD/'LaoYuTranslationJava-runtime.jar',GAME/'projectzomboid.jar',
 ROOT/'build/workshop-snapshot-1.10.0/3809306528/mods/Viewpoint/42/media/java/client/Viewpoint.jar',   # Third Person 0.3.9 still needs Viewpoint 0.1.5a
 ROOT/'build/workshop-snapshot-1.12.0/3811587776/mods/ViewpointThirdPerson/42.21/media/java/client/viewpointthirdperson.jar',
 UP/'3811141563/mods/ViewpointSourceMovement/42/media/java/SourceMovement.jar',
 UP/'3811645644/mods/ProjectViewpointParkour/42/media/java/ProjectViewpointParkour.jar']))
subprocess.run([str(JDK/'javac.exe'),'--release','17','-encoding','UTF-8','-cp',cp,'-d',str(classes),
 str(ROOT/'tests/viewpoint/MovementAddonsVerification.java')],check=True,cwd=GAME)
cmd=[str(JDK/'java.exe'),'-Xverify:all','--enable-native-access=ALL-UNNAMED','-Dfile.encoding=UTF-8','-Dstdout.encoding=UTF-8','-Dstderr.encoding=UTF-8',
 '-javaagent:'+str(BUILD/'font-graphics-fixture.jar'),
 '-javaagent:'+str(ROOT/'Contents/mods/LaoYuTranslationJava/42/media/java/client/LaoYuTranslationJava.jar'),
 '-cp',cp,'laoyu.viewpoint.MovementAddonsVerification',str(ROOT),str(UP)]
run=subprocess.run(cmd,cwd=GAME,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=90)
text=run.stdout.decode('utf-8',errors='replace');(BUILD/'movement-addons.log').write_text(text,encoding='utf-8')
print(text if run.returncode else '\n'.join(line for line in text.splitlines() if line.startswith('PASS_')))
raise SystemExit(run.returncode)
