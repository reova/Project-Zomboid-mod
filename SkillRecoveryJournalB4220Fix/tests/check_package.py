from pathlib import Path
import hashlib
import json
import zipfile

project = Path(__file__).resolve().parents[1]
package = project / 'SkillRecoveryJournalB4220Fix-B42.20.zip'
files = [p for p in (project / 'Contents').rglob('*') if p.is_file()]
files += [project / n for n in ('README.md', 'CHANGELOG.md', 'SkillRecoveryJournalB4220Fix-WORKSHOP.txt')]
expected = {p.relative_to(project).as_posix(): p.read_bytes() for p in files}
with zipfile.ZipFile(package) as archive:
    actual = {n.replace('\\', '/'): archive.read(n) for n in archive.namelist() if not n.endswith('/')}
assert actual.keys() == expected.keys(), (actual.keys(), expected.keys())
assert all(actual[n] == value for n, value in expected.items()), 'Archive differs from source'
for name, value in expected.items():
    if name.endswith('mod.info'):
        text = value.decode('utf-8')
        assert 'modversion=1.1.0' in text and 'require=SkillRecoveryJournal\n' in text
        assert 'id=SkillRecoveryJournalB4220Fix\n' in text
    if name.endswith('.lua'):
        assert value.isascii(), 'Production Lua must not depend on Unicode source literal handling'
description = expected['SkillRecoveryJournalB4220Fix-WORKSHOP.txt']
assert len(description) < 8000, len(description)
assert b'2503622437' in description and b'Chuckleberry Finn' in description and b'1.1.0' in description
print(json.dumps({'package_files': len(actual), 'description_utf8_bytes': len(description),
                  'sha256': hashlib.sha256(package.read_bytes()).hexdigest()}, indent=2))
