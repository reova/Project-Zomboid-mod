"""Verify the real ADS Lua settings and calibration window without altering game files."""
from pathlib import Path
import json,subprocess
ROOT=Path(__file__).resolve().parents[1]
GAME=Path('E:/Steam/steamapps/common/ProjectZomboid')
UP=ROOT/json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))['upstreamAudit']['snapshot']
JDK=Path('C:/Program Files/Java/jdk-25.0.3/bin')
BUILD=ROOT/'build/viewpoint';classes=BUILD/'test-classes'
cp=';'.join(map(str,[classes,BUILD/'LaoYuTranslationJava-runtime.jar',GAME/'projectzomboid.jar']))
subprocess.run([str(JDK/'javac.exe'),'--release','17','-encoding','UTF-8','-cp',cp,'-d',str(classes),
 str(ROOT/'tests/viewpoint/AdsVerification.java')],check=True,cwd=GAME)
run=subprocess.run([str(JDK/'java.exe'),'-Xverify:all','-Dstdout.encoding=UTF-8','-Dstderr.encoding=UTF-8',
 '-cp',cp,'laoyu.viewpoint.AdsVerification',str(ROOT),str(UP)],cwd=GAME,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=60)
text=run.stdout.decode('utf-8',errors='replace');(BUILD/'ads-behavior.log').write_text(text,encoding='utf-8')
print(text if run.returncode else '\n'.join(line for line in text.splitlines() if line.startswith('PASS_')))
raise SystemExit(run.returncode)
