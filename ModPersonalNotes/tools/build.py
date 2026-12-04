from pathlib import Path
import argparse
import hashlib
import json
import os
import shutil
import subprocess
import time
import zipfile

ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument('--game', default='E:/Steam/steamapps/common/ProjectZomboid')
parser.add_argument('--modtag', default='E:/Steam/steamapps/workshop/content/108600/3391537655/mods/ModTag/42.0/media/lua/client/ModTag.lua')
parser.add_argument('--install', action='store_true')
parser.add_argument('--stage', action='store_true')
args = parser.parse_args()
game = Path(args.game).resolve()
mod = ROOT / 'Contents/mods/ModPersonalNotes'
build = ROOT / 'build'
build.mkdir(exist_ok=True)
binary = build / 'bin'
binary.mkdir(exist_ok=True)


def run(label, command):
    result = subprocess.run([str(v) for v in command], cwd=game, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    (build / (label + '.log')).write_bytes(result.stdout)
    print(result.stdout.decode('utf-8', errors='replace').strip())
    if result.returncode:
        raise SystemExit(f'{label} failed')


jar = game / 'projectzomboid.jar'
run('compile', ['javac', '-encoding', 'UTF-8', '-cp', jar, '-d', binary, ROOT / 'tests/Runner.java'])
run('tests', ['java', '-Dfile.encoding=UTF-8', '-Dstdout.encoding=UTF-8', '-cp', str(binary) + os.pathsep + str(jar), 'Runner', ROOT, game, args.modtag])

manifest = {}
for file in sorted(mod.rglob('*')):
    if not file.is_file():
        continue
    raw = file.read_bytes()
    if file.suffix != '.png':
        assert not raw.startswith(b'\xef\xbb\xbf'), file
        raw.decode('utf-8')
    if file.suffix == '.lua':
        raw.decode('ascii')
    if file.suffix == '.json':
        json.loads(raw)
    manifest[file.relative_to(mod).as_posix()] = hashlib.sha256(raw).hexdigest()
(build / 'manifest.json').write_text(json.dumps(manifest, indent=2) + '\n', encoding='utf-8')

dist = ROOT / 'dist'
dist.mkdir(exist_ok=True)
archive = dist / '模组详细备注-1.0.3.zip'
with zipfile.ZipFile(archive, 'w', zipfile.ZIP_DEFLATED) as out:
    for file in sorted(mod.rglob('*')):
        if file.is_file():
            out.write(file, 'ModPersonalNotes/' + file.relative_to(mod).as_posix())
    out.write(ROOT / 'README.md', '安装说明.md')
with zipfile.ZipFile(archive) as out:
    assert out.testzip() is None
print('ARCHIVE=' + str(archive))

preview = ROOT / 'preview.png'
workshop = ROOT / 'workshop.txt'
assert preview.is_file() and workshop.is_file(), 'Missing Workshop files'
preview_data = preview.read_bytes()
assert preview_data[:8] == b'\x89PNG\r\n\x1a\n', 'Preview must be PNG'
assert int.from_bytes(preview_data[16:20], 'big') == 256 and int.from_bytes(preview_data[20:24], 'big') == 256, 'Preview must be 256x256'
workshop_lines = workshop.read_text(encoding='utf-8').splitlines()
description = '\n'.join(line.removeprefix('description=') for line in workshop_lines if line.startswith('description='))
assert len(description.encode('utf-8')) < 7500, 'Workshop description too long'
assert 'title=模组详细备注 - Mod Personal Notes' in workshop_lines
assert (mod / '42/poster.png').is_file() and (mod / '42/icon.png').is_file()
workshop_archive = dist / '模组详细备注-创意工坊暂存-1.0.3.zip'
with zipfile.ZipFile(workshop_archive, 'w', zipfile.ZIP_DEFLATED) as out:
    for file in sorted((ROOT / 'Contents').rglob('*')):
        if file.is_file():
            out.write(file, 'ModPersonalNotes/' + file.relative_to(ROOT).as_posix())
    out.write(preview, 'ModPersonalNotes/preview.png')
    out.write(workshop, 'ModPersonalNotes/workshop.txt')
with zipfile.ZipFile(workshop_archive) as out:
    assert out.testzip() is None
print('WORKSHOP_ARCHIVE=' + str(workshop_archive))
print('WORKSHOP_DESCRIPTION_BYTES=' + str(len(description.encode('utf-8'))))

if args.install:
    target = Path(os.environ['USERPROFILE']) / 'Zomboid/mods/ModPersonalNotes'
    if target.exists():
        backup = ROOT / 'backups' / ('installed-' + time.strftime('%Y%m%d-%H%M%S'))
        shutil.copytree(target, backup)
    shutil.copytree(mod, target, dirs_exist_ok=True)
    installed = {f.relative_to(target).as_posix(): hashlib.sha256(f.read_bytes()).hexdigest()
                 for f in target.rglob('*') if f.is_file()}
    assert installed == manifest, 'Installed files differ'
    print('INSTALLED=' + str(target))
if args.stage:
    stage = Path(os.environ['USERPROFILE']) / 'Zomboid/Workshop/ModPersonalNotes'
    upload_text = workshop.read_text(encoding='utf-8')
    if stage.exists():
        previous = stage / 'workshop.txt'
        if previous.is_file():
            ids = [line for line in previous.read_text(encoding='utf-8').splitlines() if line.startswith('id=')]
            assert len(ids) <= 1, 'Duplicate published item IDs'
            if ids:
                upload_text = upload_text.replace('version=1\n', 'version=1\n' + ids[0] + '\n', 1)
        shutil.copytree(stage, ROOT / 'backups' / ('staged-' + time.strftime('%Y%m%d-%H%M%S')))
    shutil.copytree(ROOT / 'Contents', stage / 'Contents', dirs_exist_ok=True)
    shutil.copy2(preview, stage / 'preview.png')
    (stage / 'workshop.txt').write_text(upload_text, encoding='utf-8')
    staged_mod = stage / 'Contents/mods/ModPersonalNotes'
    staged_manifest = {f.relative_to(staged_mod).as_posix(): hashlib.sha256(f.read_bytes()).hexdigest()
                       for f in staged_mod.rglob('*') if f.is_file()}
    assert staged_manifest == manifest, 'Staged files differ'
    assert (stage / 'preview.png').read_bytes() == preview_data
    assert (stage / 'workshop.txt').read_text(encoding='utf-8') == upload_text
    print('STAGED=' + str(stage))
print('SHA256=' + hashlib.sha256(archive.read_bytes()).hexdigest())
