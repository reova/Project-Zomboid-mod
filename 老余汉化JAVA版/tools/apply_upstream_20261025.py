"""Refresh the vehicle framework texts and retain both Interface source versions."""
import hashlib
import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REVIEW = ROOT / 'translation_reviews/upstream-20261025'
SNAP = ROOT / 'build/workshop-snapshot-1.21.0'

def read(path):
    return json.loads(path.read_text('utf-8-sig'))

def dump(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')

def main():
    manifest = read(ROOT/'mod_manifest.json')
    assert manifest['mod']['modversion'] == '1.20.0'
    target = manifest['targets']['ViewpointRVs']
    rows = read(ROOT/target['reviewFile'])
    path = ROOT/target['sourceDir']/'IG_UI.json'
    catalog = read(path)
    english = read(SNAP/'3825724093/mods/DeadWorksVehicleFramework/42/media/lua/shared/Translate/EN/IG_UI.json')
    translations = {
        'IGUI_DWVF_FurnitureNoWall': '这件家具无法挂在墙上。',
        'IGUI_DWVF_FurnitureNoModel': '尚未安装这件家具的3D模型。',
    }
    review = []
    for key, translation in translations.items():
        record = dict(category='IG_UI', key=key, source=english[key], translation=translation, status='reviewed')
        rows = [r for r in rows if r.get('key') != key]
        rows.append(record)
        review.append(record)
        catalog[key] = translation
    dump(REVIEW/'framework-reviewed.json', review)
    dump(REVIEW/'rvs-reviewed.json', rows)
    dump(path, catalog)
    target.update(reviewFile='translation_reviews/upstream-20261025/rvs-reviewed.json', frameworkVersion='1.0.1')
    cats = {c:read(ROOT/target['sourceDir']/(c+'.json')) for c in target['categories']}
    target.update(expectedCategoryCounts={c:len(v) for c,v in cats.items()},
                  expectedTotal=sum(map(len,cats.values())), enKeys=sorted(k for v in cats.values() for k in v))
    # Preserve upstream test fixtures alongside the new frozen Lua implementation.
    live = Path('E:/Steam/steamapps/workshop/content/108600/3812616893/mods/ViewpointUI/source')
    shutil.copytree(live, SNAP/'3812616893/mods/ViewpointUI/source')
    dump(REVIEW/'interface-source-files.json', [dict(file=str(p), sha256=hashlib.sha256(p.read_bytes()).hexdigest())
        for p in (SNAP/'3812616893').rglob('*') if p.is_file()])
    ui = manifest['targets']['ViewpointUI']
    ui.update(supportedVersions=['0.13.2','0.13.5'], currentLocalVersion='0.13.2',
              compatibilitySnapshots=['build/workshop-snapshot-1.21.0','build/workshop-snapshot-1.20.0'])
    manifest['mod']['modversion'] = '1.21.0'
    manifest['upstreamAudit'] = dict(date='2026-10-25', snapshot='build/workshop-snapshot-1.21.0',
        report='reports/upstream-20261025/inventory.json',
        baselineBackup='backups/before-1.21.0-upstream-20261025/project.zip')
    dump(ROOT/'mod_manifest.json', manifest)
    REVIEW.mkdir(parents=True, exist_ok=True)
    (REVIEW/'01-analysis.md').write_text('框架1.0.1新增家具缺少模型提示，并将墙面提示改为适用于任意不可悬挂家具。保留内部键和3D含义。Interface当前本地版0.13.2没有新增待译文字，保留0.13.5翻译并验证两版。\n', encoding='utf-8')
    (REVIEW/'02-prompt.md').write_text('使用简洁自然的游戏提示；不更改家具类型、内部ID、占位符或游戏逻辑。模型缺失指未安装相应家具3D模型，不能表述为家具损坏。\n', encoding='utf-8')
    (REVIEW/'translation.md').write_text('\n'.join(r['source']+' → '+r['translation'] for r in review)+'\n', encoding='utf-8')
    print('Updated framework 1.0.1: one added key, one revised text; retained Interface versions.')

if __name__ == '__main__':
    main()
