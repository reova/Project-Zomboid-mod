"""Run native parsing, Lua behavior and full live validation with saved diagnostics."""
from pathlib import Path
import subprocess,sys
ROOT=Path(__file__).resolve().parents[1];GAME=Path('E:/Steam/steamapps/common/ProjectZomboid');D=ROOT/'reports/upstream-20261009'
BUILD=ROOT/'build/upstream-20261009';BUILD.mkdir(parents=True,exist_ok=True)

def run(name,cmd,cwd):
    result=subprocess.run(cmd,cwd=cwd,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,encoding='utf-8',errors='replace')
    (D/(name+'.log')).write_text(result.stdout,encoding='utf-8')
    print(name,'exit',result.returncode)
    print('\n'.join(result.stdout.splitlines()[-5:]))
    if result.returncode:raise SystemExit(result.returncode)

run('compile',['javac','-encoding','UTF-8','-cp',str(GAME/'projectzomboid.jar'),'-d',str(BUILD),
    str(ROOT/'tests/NativeTranslationProbe.java'),str(ROOT/'tests/NativeUpstreamProbe.java')],ROOT)
cp=str(BUILD)+';'+str(GAME/'projectzomboid.jar')
run('native',['java','-Dfile.encoding=UTF-8','-cp',cp,'NativeTranslationProbe',str(ROOT/'Contents/mods/老余自用汉化/common')],GAME)
run('runtime',['java','-Dfile.encoding=UTF-8','-cp',cp,'NativeUpstreamProbe',str(ROOT)],GAME)
run('structural',[sys.executable,'-X','utf8',str(ROOT/'tests/validate.py')],ROOT)
