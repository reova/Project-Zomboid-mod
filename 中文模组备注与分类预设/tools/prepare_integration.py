from pathlib import Path
import hashlib, json
root=Path(__file__).resolve().parents[1]
out=root/'tests/generated';out.mkdir(exist_ok=True)
base=Path('E:/Steam/steamapps/workshop/content/108600')
fp=base/'3779201168/mods/ModFolders/42/media/lua/client/ModFolders.lua'
tp=base/'3391537655/mods/ModTag/42.0/media/lua/client/ModTag.lua'
f=fp.read_text(encoding='utf-8-sig');t=tp.read_text(encoding='utf-8-sig')
parts=['local CONFIG_FILE="ModFolders.cfg"\nlocal MAX_FOLDERS=99\nlocal MF={folders={},folderById={},membership={},nextId=1}\n']
parts.append(f[f.index('local function encodeValue('):f.index('local function getModId(')])
parts.append(f[f.index('local function folderNameExists('):f.index('local function setFolderModsActive(')])
parts.append('return {state=MF,load=loadConfig,save=saveConfig,rename=renameFolder,delete=deleteFolder,remove=removeModFromFolder,assign=assignMod}\n')
(out/'ModFolders-storage.lua').write_text('\n'.join(parts),encoding='utf-8')
tag=t[t.index('local TagManager ='):t.index('-- 检查填写的内容')]
(out/'ModTag-storage.lua').write_text(tag+'\nreturn TagManager\n',encoding='utf-8')
(out/'upstream-hashes.json').write_text(json.dumps({str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in (fp,tp)},indent=2),encoding='utf-8')
print('Prepared exact dependency storage functions; original files untouched.')
roots=[]
for item in Path('C:/Users/WINDOWS/Zomboid/Workshop').iterdir():
    folder=item/'Contents/mods'
    if folder.is_dir():roots.append(str(folder))
for item in Path('E:/Steam/steamapps/workshop/content/108600').iterdir():
    folder=item/'mods'
    if folder.is_dir():roots.append(str(folder))
roots.append('C:/Users/WINDOWS/Zomboid/mods')
(out/'roots.txt').write_text('\n'.join(roots),encoding='utf-8')
