"""Verify native Viewpoint/add-on font composition without a graphical game run."""
import argparse,hashlib,json,subprocess,zipfile
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
GAME=Path('E:/Steam/steamapps/common/ProjectZomboid')
VP=Path('E:/Steam/steamapps/workshop/content/108600/3809306528/mods/Viewpoint/42/media/java/client/Viewpoint.jar')
# Distant Horizon (3811979289) is no longer in the local Steam workshop folder since 1.15.0: its last frozen copy is used.
DH=ROOT/'build/workshop-snapshot-1.14.0/3811979289/mods/ProjectViewpointDistantHorizon/42/media/java/client/ProjectViewpointDistantHorizon.jar'
CN=ROOT/'Contents/mods/LaoYuTranslationJava/42/media/java/client/LaoYuTranslationJava.jar'
BUILD=ROOT/'build/viewpoint'
RUNTIME=BUILD/'LaoYuTranslationJava-runtime.jar'

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('--preloaded',action='store_true')
    args=ap.parse_args()
    classes=BUILD/'test-classes';classes.mkdir(parents=True,exist_ok=True)
    cp=';'.join(map(str,[classes,RUNTIME,VP,DH,GAME/'projectzomboid.jar']))
    subprocess.run(['javac','--release','17','-encoding','UTF-8','-cp',cp,'-d',str(classes),
                    *map(str,(ROOT/'tests/viewpoint').glob('*.java'))],check=True,cwd=GAME)
    fixture=BUILD/'font-graphics-fixture.jar'
    with zipfile.ZipFile(fixture,'w') as z:
        z.writestr('META-INF/MANIFEST.MF','Manifest-Version: 1.0\nPremain-Class: laoyu.viewpoint.FontGraphicsFixtureAgent\nCan-Retransform-Classes: true\n\n')
        for p in (classes/'laoyu/viewpoint').glob('FontGraphicsFixtureAgent*.class'):
            z.write(p,p.relative_to(classes).as_posix())
    command=['java','-Xverify:all','--enable-native-access=ALL-UNNAMED','-Dstdout.encoding=UTF-8','-Dstderr.encoding=UTF-8',
             '-javaagent:'+str(fixture)+('=preload' if args.preloaded else ''),'-javaagent:'+str(CN),
             '-cp',cp,'laoyu.viewpoint.FontCompatibilityVerification']
    run=subprocess.run(command,cwd=GAME,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,encoding='utf-8')
    log=BUILD/('font-compatibility-preloaded.log' if args.preloaded else 'font-compatibility.log')
    log.write_text(run.stdout,encoding='utf-8');print(run.stdout,end='')
    if run.returncode:raise SystemExit(run.returncode)
    assert 'failed' not in run.stdout.lower() and '[PVDH]' not in run.stdout
    assert 'PASS_FONT_CONTEXT_RECREATION_AND_FOREIGN_SCOPE' in run.stdout
    if args.preloaded:assert 'retransformed 4' in run.stdout
    metadata={'package_sha256':hashlib.sha256(CN.read_bytes()).hexdigest(),
              'viewpoint_sha256':hashlib.sha256(VP.read_bytes()).hexdigest(),
              'distant_horizon_sha256':hashlib.sha256(DH.read_bytes()).hexdigest(),
              'binding_preloaded':args.preloaded,'jvm_verify_all':True,
              'native_font_build_and_glyphs_tested':True,'gpu_upload_mocked':True,
              'in_game_rendering_tested':False}
    log.with_suffix('.json').write_text(json.dumps(metadata,indent=2)+'\n',encoding='utf-8')

if __name__=='__main__':main()
