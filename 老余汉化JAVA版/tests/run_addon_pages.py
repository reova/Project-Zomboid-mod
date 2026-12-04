"""Run the real Fishing, Right Click Fix, Rolling Hills and Isometric No More option code against the packaged Lua in an isolated JVM."""
from pathlib import Path
import subprocess

ROOT=Path(__file__).resolve().parents[1]
GAME=Path('E:/Steam/steamapps/common/ProjectZomboid')
UP=Path('E:/Steam/steamapps/workshop/content/108600')
JDK=Path('C:/Program Files/Java/jdk-25.0.3/bin')
BUILD=ROOT/'build/viewpoint'
classes=BUILD/'test-classes-addons';classes.mkdir(parents=True,exist_ok=True)
cp=';'.join(map(str,[classes,GAME/'projectzomboid.jar']))
subprocess.run([str(JDK/'javac.exe'),'--release','17','-encoding','UTF-8','-cp',cp,'-d',str(classes),
 str(ROOT/'tests/viewpoint/AddonPagesVerification.java')],check=True,cwd=GAME)
cmd=[str(JDK/'java.exe'),'-Xverify:all','-Dfile.encoding=UTF-8','-Dstdout.encoding=UTF-8','-Dstderr.encoding=UTF-8',
 '-cp',cp,'laoyu.viewpoint.AddonPagesVerification',str(ROOT),str(UP)]
run=subprocess.run(cmd,cwd=GAME,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=90)
text=run.stdout.decode('utf-8',errors='replace');(BUILD/'addon-pages.log').write_text(text,encoding='utf-8')
print(text if run.returncode else '\n'.join(line for line in text.splitlines() if line.startswith('PASS_')))
raise SystemExit(run.returncode)
