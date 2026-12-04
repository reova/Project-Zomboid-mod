"""Run the framework-loading and Viewpoint display regression against the Viewpoint preview build (0.1.7-rc2) instead of the released jar."""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
manifest = json.loads((ROOT / 'mod_manifest.json').read_text(encoding='utf-8'))
preview = ROOT / manifest['targets']['Viewpoint']['previewJar']
assert preview.is_file(), preview
source = (ROOT / 'tests/run_bootstrap.py').read_text(encoding='utf-8')
needle = "mods=[UP/'3809306528/mods/Viewpoint/42/media/java/client/Viewpoint.jar',"
assert needle in source
source = source.replace(needle, "mods=[Path(" + repr(str(preview)) + "),")
flag = "'-Dfile.encoding=UTF-8',"
assert flag in source
source = source.replace(flag, flag + "'-Dlaoyu.viewpointJar='+" + repr(str(preview)) + ",")
# keep the logs of the preview run apart from the released one
source = source.replace("BUILD/('bootstrap-corrupt.log' if corrupt else 'zb-'+version", "BUILD/('bootstrap-corrupt-preview.log' if corrupt else 'preview-zb-'+version")
sys.argv = ['run_bootstrap.py']
exec(compile(source, str(ROOT / 'tests/run_bootstrap.py'), 'exec'), {'__file__': str(ROOT / 'tests/run_bootstrap.py'), '__name__': '__main__'})
