"""Back up and sync this ordinary workshop stage without publishing or reordering."""
from pathlib import Path
import hashlib,re,shutil,sys
sys.dont_write_bytecode=True
from translation_common import hash_files
ROOT=Path(__file__).resolve().parents[1]
STAGE=Path('C:/Users/WINDOWS/Zomboid/Workshop/老余自用汉化')
BACKUP=ROOT/'backups/workshop-before-upstream-1.7.2-20261009'
assert STAGE.is_dir()
prior=(STAGE/'workshop.txt').read_text(encoding='utf-8-sig')
assert re.findall(r'^id=(\d+)$',prior,re.M)==['3782030282']
preview=hashlib.sha256((STAGE/'preview.png').read_bytes()).hexdigest()
assert preview=='1dcfc9cf89a88daf821d60364322885a4dc2bb765d5bd6564e752de02bff0817'
if not BACKUP.exists():shutil.copytree(STAGE,BACKUP)
shutil.copytree(ROOT/'Contents',STAGE/'Contents',dirs_exist_ok=True)
description=(ROOT/'workshop.txt').read_text(encoding='utf-8-sig')
assert not re.search('^id=',description,re.M)
(STAGE/'workshop.txt').write_text(description.replace('version=1\n','version=1\nid=3782030282\n',1),encoding='utf-8',newline='\n')
assert hash_files(ROOT/'Contents')==hash_files(STAGE/'Contents')
assert hashlib.sha256((STAGE/'preview.png').read_bytes()).hexdigest()==preview
print('synced',len(hash_files(STAGE/'Contents')),'files; ID and preview preserved; not published')
