"""Verify the same approved package through both installed framework loaders."""
import concurrent.futures,json,subprocess,zipfile
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
GAME=Path('E:/Steam/steamapps/common/ProjectZomboid')
UP=ROOT/json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))['upstreamAudit']['snapshot']
JDK=Path('C:/Program Files/Java/jdk-25.0.3/bin')
BUILD=ROOT/'build/viewpoint';classes=BUILD/'test-classes'
package=ROOT/'Contents/mods/LaoYuTranslationJava/42/media/java/client/LaoYuTranslationJava.jar'
mods=[UP/'3809306528/mods/Viewpoint/42/media/java/client/Viewpoint.jar',
 UP/'3811979289/mods/ProjectViewpointDistantHorizon/42/media/java/client/ProjectViewpointDistantHorizon.jar',
 ROOT/'build/workshop-snapshot-1.12.0/3811587776/mods/ViewpointThirdPerson/42.21/media/java/client/viewpointthirdperson.jar',
 UP/'3811141563/mods/ViewpointSourceMovement/42/media/java/SourceMovement.jar',
 UP/'3811645644/mods/ProjectViewpointParkour/42/media/java/ProjectViewpointParkour.jar']
cp=';'.join(map(str,[classes,BUILD/'LaoYuTranslationJava-runtime.jar',GAME/'projectzomboid.jar',*mods]))
subprocess.run([str(JDK/'javac.exe'),'--release','17','-encoding','UTF-8','-cp',cp,'-d',str(classes),
 *map(str,(ROOT/'tests/viewpoint').glob('*.java')),str(ROOT/'tests/bootstrap/FrameworkLoadVerification.java')],check=True,cwd=GAME)
agent=BUILD/'bootstrap-verification-agent.jar'
with zipfile.ZipFile(agent,'w') as archive:
 archive.writestr('META-INF/MANIFEST.MF','Manifest-Version: 1.0\nPremain-Class: verification.bootstrap.FrameworkLoadVerification\nCan-Retransform-Classes: true\n\n')
 for path in (classes/'verification/bootstrap').glob('FrameworkLoadVerification*.class'):archive.write(path,path.relative_to(classes).as_posix())
frameworks=[('2.3.4',ROOT/'backups/before-1.7.0-zombiebuddy-dual-20261007/installed-ZombieBuddy-2.3.4.jar'),
 ('3.0.0-beta3',UP/'3812624292/mods/ZombieBuddy/libs/ZombieBuddy.jar')]
def run(version,framework,jar,corrupt=False,legacy=False):
 # The production runtime is deliberately absent; the framework must install it.
 selected=list(mods)
 if legacy:selected[0]=ROOT/'build/workshop-snapshot-1.10.0/3809306528/mods/Viewpoint/42/media/java/client/Viewpoint.jar'
 classpath=';'.join(map(str,[classes,framework,GAME/'projectzomboid.jar',*selected]))
 command=[str(JDK/'java.exe'),'-Xverify:all','--enable-native-access=ALL-UNNAMED','-Dfile.encoding=UTF-8',
 '-Dstdout.encoding=UTF-8','-Dstderr.encoding=UTF-8','-javaagent:'+str(agent),
 '-cp',classpath,'verification.bootstrap.FrameworkLoadVerification',version,str(jar),str(ROOT)]
 if corrupt:command.append('tampered')
 if legacy:command.append('legacy-third')
 result=subprocess.run(command,cwd=GAME,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=300)
 text=result.stdout.decode('utf-8',errors='replace')
 log=BUILD/('bootstrap-corrupt.log' if corrupt else 'zb-'+version+('-third-vp015' if legacy else '')+'-load.log');log.write_text(text,encoding='utf-8')
 print(version+(' corrupt' if corrupt else '')+': '+str(result.returncode)+'; '+str(log))
 if result.returncode:print(text[-3500:])
 else:print('\n'.join(line for line in text.splitlines() if line.startswith('PASS_')))
 return result.returncode
# one at a time: Viewpoint 0.1.7 writes its UI font to one shared temp file, and each run takes about 100 s
with concurrent.futures.ThreadPoolExecutor(max_workers=1) as pool:
 results=list(pool.map(lambda item:run(*item,package),frameworks))
if any(results):raise SystemExit(1)
for version,framework in frameworks:
 if run(version,framework,package,legacy=True):raise SystemExit(1)
corrupt=BUILD/'bootstrap-corrupt.jar'
with zipfile.ZipFile(package) as original,zipfile.ZipFile(corrupt,'w',zipfile.ZIP_DEFLATED) as output:
 for entry in original.infolist():
  data=original.read(entry)
  if entry.filename=='laoyu/javacn/Payload.class':
   offset=data.index(b'LYJ1:00000:')+11;data=data[:offset]+bytes([ord('A') if data[offset]!=ord('A') else ord('B')])+data[offset+1:]
  output.writestr(entry,data)
raise SystemExit(run(*frameworks[1],corrupt,True))
