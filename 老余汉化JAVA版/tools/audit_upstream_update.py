"""Freeze localization-relevant upstream files and report changes from a release."""
import argparse
import difflib
import hashlib
import json
import re
import shutil
import zipfile
from pathlib import Path
from viewpoint_classfile import references

ROOT = Path(__file__).resolve().parents[1]
UP = Path('E:/Steam/steamapps/workshop/content/108600')
IDS = ['3809306528', '3805285544', '3813194971', '3811256204', '3814178814',
       '3812312558', '3811587776', '3811141563', '3811645644', '3812612054',
       '3811979289', '3812624292', '3817413313', '3813908957',
       '3814560827', '3819018807', '3815630947', '3819166046',
       '3820158673', '3821174725', '3812616893', '3825724093']
SUFFIXES = {'.lua', '.json', '.jar', '.class', '.info', '.properties', '.txt', '.java'}

def selected(path):
    parts = path.parts
    if 'source' in parts or 'docs' in parts or 'screenshots' in parts:
        return False
    if 'viewpoint-tilefix' in parts:
        return False
    return path.suffix.lower() in SUFFIXES

def dump(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')

def jar_strings(path):
    result = {}
    with zipfile.ZipFile(path) as archive:
        for name in archive.namelist():
            if not name.endswith('.class'):
                continue
            _, values = references(archive.read(name))
            for value in values:
                if re.search('[A-Za-z]', value):
                    result.setdefault(value, []).append(name)
    return result

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--previous', default='1.9.0')
    parser.add_argument('--version', default='1.10.0')
    parser.add_argument('--date', default='20261009')
    args = parser.parse_args()
    report = ROOT/'reports'/('upstream-'+args.date)
    backup = ROOT/'backups'/('before-'+args.version+'-upstream-'+args.date)
    snapshot = ROOT/'build'/('workshop-snapshot-'+args.version)
    previous = ROOT/'build'/('workshop-snapshot-'+args.previous)
    assert not snapshot.exists() and not backup.exists(), 'Do not replace existing evidence.'
    backup.mkdir(parents=True)
    with zipfile.ZipFile(backup/'project.zip', 'w', zipfile.ZIP_DEFLATED) as archive:
        for folder in ['Contents', 'java', 'tools', 'tests', 'translation_sources', 'translation_reviews']:
            for file in (ROOT/folder).rglob('*'):
                if file.is_file() and not {'__pycache__', 'bin'} & set(file.parts):
                    archive.write(file, file.relative_to(ROOT).as_posix())
        for file in ROOT.iterdir():
            if file.is_file():
                archive.write(file, file.name)
    stage = Path('C:/Users/WINDOWS/Zomboid/Workshop/老余汉化JAVA版')
    with zipfile.ZipFile(backup/'stage.zip', 'w', zipfile.ZIP_DEFLATED) as archive:
        for file in stage.rglob('*'):
            if file.is_file():
                archive.write(file, file.relative_to(stage).as_posix())
    summaries = []
    for wid in IDS:
        changes, removed, files = [], [], []
        live = UP/wid
        if not live.is_dir():
            assert (previous/wid).is_dir(), wid
            shutil.copytree(previous/wid, snapshot/wid)
            print(wid, 'missing from the local Steam workshop; previous snapshot carried over', flush=True)
            summaries.append({'workshopId': wid, 'files': 0, 'changed': [], 'removed': [], 'missingLive': True})
            continue
        for file in sorted(live.rglob('*')):
            rel = file.relative_to(live)
            if not file.is_file() or not selected(rel):
                continue
            data = file.read_bytes()
            sha = hashlib.sha256(data).hexdigest()
            target = snapshot/wid/rel
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(data)
            assert hashlib.sha256(file.read_bytes()).hexdigest() == sha, 'Upstream changed during snapshot.'
            files.append({'file': rel.as_posix(), 'sha256': sha})
            old = previous/wid/rel
            if not old.is_file() or hashlib.sha256(old.read_bytes()).hexdigest() != sha:
                changes.append(rel.as_posix())
                if file.suffix in ('.lua', '.json', '.info', '.properties', '.txt'):
                    before = old.read_text('utf-8-sig', errors='replace').splitlines() if old.is_file() else []
                    after = data.decode('utf-8-sig', errors='replace').splitlines()
                    diff = '\n'.join(difflib.unified_diff(before, after, fromfile=str(old), tofile=str(target)))
                    dest = report/wid/(rel.as_posix()+'.diff')
                    dest.parent.mkdir(parents=True, exist_ok=True)
                    dest.write_text(diff+'\n', encoding='utf-8')
                if file.suffix == '.jar':
                    after = jar_strings(target)
                    before = jar_strings(old) if old.is_file() else {}
                    dump(report/wid/(file.name+'-strings.json'), {'added': {s:after[s] for s in after.keys()-before.keys()},
                         'removed': {s:before[s] for s in before.keys()-after.keys()}})
        if (previous/wid).is_dir():
            removed = [f.relative_to(previous/wid).as_posix() for f in (previous/wid).rglob('*')
                       if f.is_file() and selected(f.relative_to(previous/wid)) and not (snapshot/wid/f.relative_to(previous/wid)).is_file()]
        dump(report/wid/'files.json', files)
        summaries.append({'workshopId': wid, 'files': len(files), 'changed': changes, 'removed': removed})
        print(wid, len(files), 'changed', len(changes), 'removed', len(removed), flush=True)
    dump(report/'inventory.json', {'snapshot':str(snapshot), 'backup':str(backup), 'targets':summaries})

if __name__ == '__main__':
    main()
