"""Cover the dynamically assembled memory-cap captions in the display catalog."""
import hashlib
import json
import shutil
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def read(path):
    return json.loads(path.read_text('utf-8-sig'))

def dump(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')

def main():
    manifest = read(ROOT/'mod_manifest.json')
    assert manifest['mod']['modversion'] == '1.21.0'
    backup = ROOT/'backups/before-1.21.1-memory-labels-20261028'
    assert not backup.exists(), 'Do not replace backup evidence.'
    backup.mkdir(parents=True)
    stage = Path(manifest['workshop']['stagingDirectory'])
    with zipfile.ZipFile(backup/'project.zip', 'w', zipfile.ZIP_DEFLATED) as archive:
        for name in ('Contents','java','tools','tests','translation_sources','translation_reviews'):
            for path in (ROOT/name).rglob('*'):
                if path.is_file() and not {'__pycache__','bin'} & set(path.parts):
                    archive.write(path, path.relative_to(ROOT).as_posix())
        for path in ROOT.iterdir():
            if path.is_file():
                archive.write(path, path.name)
    with zipfile.ZipFile(backup/'stage.zip', 'w', zipfile.ZIP_DEFLATED) as archive:
        for path in stage.rglob('*'):
            if path.is_file():
                archive.write(path, path.relative_to(stage).as_posix())
    target = manifest['targets']['Viewpoint']
    review = read(ROOT/target['reviewFile'])
    key = 'UI_LaoYu_Viewpoint_MemoryCap'
    row = dict(key=key, origin='Viewpoint Pool constructor: dynamically assembled display caption',
               source='Cap: %s (MiB)', translation='%s内存上限（MiB）', status='reviewed')
    assert not any(r['source']==row['source'] for r in review['records'])
    review['records'].append(row)
    review_path = 'translation_reviews/viewpoint-memory-20261028/review.json'
    dump(ROOT/review_path, review)
    source = ROOT/target['sourceDir']/'UI.json'
    catalog = read(source)
    catalog[key] = row['translation']
    dump(source, catalog)
    target.update(reviewFile=review_path, expectedTotal=len(catalog),
                  expectedCategoryCounts={'UI':len(catalog)}, enKeys=sorted(catalog))
    dump(ROOT/target['enSnapshot'], sorted(catalog))
    manifest['mod']['modversion'] = '1.21.1'
    dump(ROOT/'mod_manifest.json', manifest)
    review_dir = ROOT/review_path
    for name, text in {
        '01-analysis.md':'12项内存池名称已翻译，但Cap前后拼接形成完整标签，现有片段映射不会命中。补充整句模板并复用名称译文，保留MiB和原设置ID。',
        '02-prompt.md':'沿用近景网格、光照网格、远景外壳等现有术语。Cap表示容量上限，不是当前内存占用；%s保留为名称参数。',
        'translation.md':'Cap: %s (MiB) → %s内存上限（MiB）',
    }.items():
        (review_dir.parent/name).write_text(text+'\n', encoding='utf-8')
    # An ASCII-path analysis copy avoids changing the frozen upstream evidence.
    jar = ROOT/manifest['upstreamAudit']['snapshot']/'3809306528/mods/Viewpoint/42/media/java/client/Viewpoint.jar'
    copy = ROOT.parent/'build/vp-memory-20261028/Viewpoint.jar'
    copy.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(jar, copy)
    dump(review_dir.parent/'target.json', dict(path=str(jar), sha256=hashlib.sha256(jar.read_bytes()).hexdigest()))
    print('Backed up 1.21.0; added one memory-cap template for 1.21.1.')

if __name__ == '__main__':
    main()
