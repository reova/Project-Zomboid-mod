"""Compare the two localization jars with the same isolated workload."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import subprocess
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
from java_payload import runtime_bytes

ROOT = Path(__file__).resolve().parents[1]
REPO = ROOT.parent

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--baseline-jar', type=Path, default=ROOT / 'backups/before-1.2.1-performance-20261004/Contents/mods/LaoYuTranslationJava/42/media/java/client/LaoYuTranslationJava.jar')
    parser.add_argument('--current-jar', type=Path, default=ROOT / 'Contents/mods/LaoYuTranslationJava/42/media/java/client/LaoYuTranslationJava.jar')
    parser.add_argument('--target-jar', type=Path, default=Path('E:/Steam/steamapps/workshop/content/108600/3809306528/mods/Viewpoint/42/media/java/client/Viewpoint.jar'))
    parser.add_argument('--pack', type=Path, default=REPO / '.planning/2026-10-02-shader-bundle-cn/packs/BSL_v10.1.8.zip')
    parser.add_argument('--output', type=Path, default=ROOT / 'reports/performance-20261004')
    args = parser.parse_args()
    for path in (args.baseline_jar, args.current_jar, args.target_jar, args.pack):
        if not path.is_file():
            parser.error(f'Missing input: {path}')
    classes = ROOT / 'build/performance/classes'
    classes.mkdir(parents=True, exist_ok=True)
    args.output.mkdir(parents=True, exist_ok=True)
    sources = sorted((ROOT / 'tests/performance/java').rglob('*.java'))
    current_runtime=args.output/'current-runtime.jar';current_runtime.write_bytes(runtime_bytes(args.current_jar))
    subprocess.run(['javac', '-encoding', 'UTF-8', '-cp', os.pathsep.join(map(str, (current_runtime, args.target_jar))),
                    '-d', str(classes), *map(str, sources)], check=True)
    metadata = {'os': platform.platform(), 'java': subprocess.run(['java', '-version'], capture_output=True, text=True).stderr.strip(),
                'target_sha256': hashlib.sha256(args.target_jar.read_bytes()).hexdigest(),
                'pack': args.pack.name, 'measurements': {}, 'actual_game_fps_measured': False}
    for name, jar in [('baseline', args.baseline_jar), ('current', args.current_jar)]:
        output = args.output / f'benchmark-{name}.json'
        runtime=args.output/f'{name}-runtime.jar';runtime.write_bytes(runtime_bytes(jar))
        with (args.output / f'benchmark-{name}.log').open('w', encoding='utf-8') as log:
            subprocess.run(['java', '-Xms128m', '-Xmx512m', '-cp', os.pathsep.join(map(str, (classes, runtime, args.target_jar))),
                            'audit.TranslationBenchmark', str(args.pack), str(output)], check=True, stdout=log, stderr=subprocess.STDOUT)
        metadata['measurements'][name] = {'sha256': hashlib.sha256(jar.read_bytes()).hexdigest(), 'samples': len(json.loads(output.read_text()))}
    (args.output / 'benchmark-environment.json').write_text(json.dumps(metadata, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print('PASS_PAIRED_PERFORMANCE_MEASUREMENTS=40')

if __name__ == '__main__':
    main()
