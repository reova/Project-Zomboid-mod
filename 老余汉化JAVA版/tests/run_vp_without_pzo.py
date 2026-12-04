"""Exercise screenshot text and the real caption hook without any PZO classes."""
from pathlib import Path
import json, subprocess

ROOT = Path(__file__).resolve().parents[1]
GAME = Path('E:/Steam/steamapps/common/ProjectZomboid')
metadata = json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
vp = ROOT/metadata['upstreamAudit']['snapshot']/'3809306528/mods/Viewpoint/42/media/java/client/Viewpoint.jar'
build = ROOT/'build/viewpoint'
classes = build/'without-pzo-test-classes'
classes.mkdir(parents=True, exist_ok=True)
subprocess.run(['javac', '--release', '17', '-encoding', 'UTF-8', '-cp',
    ';'.join(map(str, [build/'LaoYuTranslationJava-runtime.jar', GAME/'projectzomboid.jar'])),
    '-d', str(classes), str(ROOT/'tests/viewpoint/HeadingVerification.java')], check=True)
package = ROOT/'Contents/mods/LaoYuTranslationJava/42/media/java/client/LaoYuTranslationJava.jar'
# The runtime must come from the real packaged agent, not the compile classpath.
result = subprocess.run(['java', '-Xverify:all', '--enable-native-access=ALL-UNNAMED',
    '-Dfile.encoding=UTF-8', '-Dstdout.encoding=UTF-8', '-Dstderr.encoding=UTF-8',
    '-javaagent:'+str(package), '-cp',
    ';'.join(map(str, [classes, GAME/'projectzomboid.jar', GAME/'ZombieBuddy.jar', vp])),
    'laoyu.viewpoint.HeadingVerification', str(vp)], cwd=GAME,
    stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=90)
text = result.stdout.decode('utf-8', errors='replace')
(build/'without-pzo-headings.log').write_text(text, encoding='utf-8')
print(text)
raise SystemExit(result.returncode)
