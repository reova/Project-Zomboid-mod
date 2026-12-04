from pathlib import Path
import argparse, datetime, hashlib, json, os, shutil, subprocess, sys, zipfile

ROOT=Path(__file__).resolve().parents[1]
parser=argparse.ArgumentParser()
parser.add_argument('--game',default='E:/Steam/steamapps/common/ProjectZomboid')
parser.add_argument('--install',action='store_true')
parser.add_argument('--stage',action='store_true')
args=parser.parse_args()
GAME=Path(args.game).resolve()
JAR=GAME/'projectzomboid.jar'
assert JAR.is_file(),f'Game jar not found: {JAR}'
logs=ROOT/'build/logs';logs.mkdir(parents=True,exist_ok=True)
env=dict(os.environ,PYTHONIOENCODING='utf-8')
def run(label,command,cwd=ROOT):
    result=subprocess.run([str(x) for x in command],cwd=cwd,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
    (logs/(label+'.log')).write_bytes(result.stdout)
    print(result.stdout.decode('utf-8',errors='replace').strip())
    if result.returncode: raise SystemExit(f'{label} failed; see {logs/(label+".log")}')
    return result.stdout.decode('utf-8',errors='replace')

run('catalog',[sys.executable,ROOT/'tools/generate_catalog.py'])
run('preview',[sys.executable,ROOT/'tools/make_preview.py'])
run('integration-preparation',[sys.executable,ROOT/'tools/prepare_integration.py'])
binpath=ROOT/'tests/bin';binpath.mkdir(exist_ok=True)
run('compile',['javac','-encoding','UTF-8','-cp',JAR,'-d',binpath,ROOT/'tests/Runner.java',ROOT/'tests/NativeRunner.java'])
cp=str(binpath)+os.pathsep+str(JAR)
java=['java','-Dfile.encoding=UTF-8','-Dstdout.encoding=UTF-8','-Dstderr.encoding=UTF-8','-cp',cp]
behavior=run('behavior',java+['Runner',ROOT],GAME)
native=run('native',java+['NativeRunner',ROOT],GAME)
assert 'PASS behavior' in behavior and 'PASS native' in native

mod=ROOT/'Contents/mods/中文模组备注与分类预设'
manifest={}
for file in sorted(mod.rglob('*')):
    if not file.is_file(): continue
    raw=file.read_bytes()
    assert not raw.startswith(b'\xef\xbb\xbf'),file
    raw.decode('utf-8',errors='strict')
    if file.suffix=='.lua':
        raw.decode('ascii')
    manifest[str(file.relative_to(mod)).replace('\\','/')]=hashlib.sha256(raw).hexdigest()
assert len(manifest)==5,manifest

dist=ROOT/'dist';dist.mkdir(exist_ok=True)
archive=dist/'中文模组备注与分类预设-1.2.0.zip'
with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED) as z:
    for file in sorted(mod.rglob('*')):
        if file.is_file(): z.write(file,'中文模组备注与分类预设/'+file.relative_to(mod).as_posix())
    z.write(ROOT/'README.md','安装说明.md')
with zipfile.ZipFile(archive) as z:
    assert z.testzip() is None
    for rel,digest in manifest.items():
        assert hashlib.sha256(z.read('中文模组备注与分类预设/'+rel)).hexdigest()==digest

result={'version':'1.2.0','files':manifest,'archive':str(archive),'archive_sha256':hashlib.sha256(archive.read_bytes()).hexdigest(),
        'notes':660,'original_memberships':659,'memberships_including_self':660,'folders':8,
        'behavior_result':next(x for x in behavior.splitlines() if x.startswith('PASS ')),
        'native_result':next(x for x in native.splitlines() if x.startswith('PASS '))}
if args.install:
    mods=(Path.home()/'Zomboid/mods').resolve()
    target=(mods/'中文模组备注与分类预设').resolve()
    assert target.parent==mods and target.name=='中文模组备注与分类预设'
    def tree_hashes(path):
        return {str(p.relative_to(path)).replace('\\','/'):hashlib.sha256(p.read_bytes()).hexdigest() for p in path.rglob('*') if p.is_file()}
    identical=target.exists() and tree_hashes(target)==manifest
    if target.exists() and not identical:
        backup=(ROOT/'backups'/('installed-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S'))).resolve()
        assert backup.is_relative_to((ROOT/'backups').resolve()) and not backup.exists()
        backup.parent.mkdir(parents=True,exist_ok=True)
        shutil.move(str(target),str(backup))
        result['previous_install_backup']=str(backup)
    if not identical: shutil.copytree(mod,target)
    installed=tree_hashes(target)
    assert installed==manifest,'Installed source hash mismatch'
    result['installed']=str(target)
    # Use the game's own metadata parser against the installed version folder.
    probe=ROOT/'tests/ModProbe.java'
    run('compile-modinfo',['javac','-encoding','UTF-8','-cp',JAR,'-d',binpath,probe])
    metadata=run('installed-game-discovery',java+['ModProbe',target],GAME)
    assert 'discovered=true' in metadata and 'id=中文模组备注与分类预设' in metadata
if args.stage:
    stageParent=(Path.home()/'Zomboid/Workshop').resolve()
    stage=(stageParent/'中文模组备注与分类预设').resolve()
    assert stage.parent==stageParent
    stageText=(ROOT/'workshop.txt').read_text(encoding='utf-8')
    if stage.exists():
        oldMeta=stage/'workshop.txt'
        if oldMeta.exists():
            oldLines=oldMeta.read_text(encoding='utf-8-sig').splitlines()
            publishedId=next((x for x in oldLines if x.startswith('id=') and x[3:].strip()),None)
            if publishedId: stageText=stageText.replace('version=1\n','version=1\n'+publishedId+'\n',1)
        backup=(ROOT/'backups'/('发布暂存-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S'))).resolve()
        assert backup.is_relative_to((ROOT/'backups').resolve()) and not backup.exists()
        backup.parent.mkdir(parents=True,exist_ok=True)
        shutil.move(str(stage),str(backup))
        result['previous_stage_backup']=str(backup)
    stagedMod=stage/'Contents/mods/中文模组备注与分类预设'
    shutil.copytree(mod,stagedMod)
    shutil.copy2(ROOT/'preview.png',stage/'preview.png')
    (stage/'workshop.txt').write_text(stageText,encoding='utf-8')
    stagedHashes={p.relative_to(stagedMod).as_posix():hashlib.sha256(p.read_bytes()).hexdigest() for p in stagedMod.rglob('*') if p.is_file()}
    assert stagedHashes==manifest
    from PIL import Image
    with Image.open(stage/'preview.png') as preview: assert preview.size==(256,256) and preview.format=='PNG'
    assert (stage/'preview.png').stat().st_size<1024*1024
    assert 'title=中文模组备注与分类预设\n' in stageText
    assert not any(line and not any(line.startswith(key+'=') for key in ['version','id','title','description','tags','visibility']) for line in stageText.splitlines())
    run('compile-stage-probe',['javac','-encoding','UTF-8','-cp',JAR,'-d',binpath,ROOT/'tests/StageProbe.java'])
    stageResult=run('workshop-validation',java+['StageProbe',stage],GAME)
    assert 'WORKSHOP_VALIDATE_OK' in stageResult
    result['workshop_staging']=str(stage)
(dist/'build-result.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result,ensure_ascii=False,indent=2))
