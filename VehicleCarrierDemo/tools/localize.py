from pathlib import Path
import re, json
root=Path(__file__).resolve().parents[1]
dest=root/'Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/Demo.lua'
src=root/'src/Demo.source.lua'
if not src.exists():
    src.parent.mkdir(parents=True,exist_ok=True)
    src.write_text(dest.read_text(encoding='utf-8'),encoding='utf-8')
messages={}
def sub(m):
    s=m.group(1)
    if s.isascii(): return m.group(0)
    key='UI_VCD_'+str(len(messages)+1).zfill(3)
    messages[key]=s
    return "getText('"+key+"')"
text=re.sub(r"'([^'\n]*)'",sub,src.read_text(encoding='utf-8'))
dest.write_text(text,encoding='ascii')
messages['UI_VCD_ControlPanel']='清障车控制面板'
english={'请先结束当前清障车的装卸操作，再切换清障车。':'Finish the current truck loading or unloading operation before switching trucks.','清障车控制':'Recovery Controls','需要清障车的钥匙，或先将清障车短接，才能使用控制面板。':'You need the recovery truck key, or the truck must be hotwired, to use these controls.','平板清障车控制面板':'Flatbed Recovery Truck Controls','平板收放':'Deploy / stow bed','车辆锁定/解锁':'Lock / unlock','放绳并连接':'Attach winch','解除牵引':'Detach winch','收绳':'Reel in','放绳':'Pay out','停止绞盘':'Stop winch','清障车控制面板':'Recovery truck controls','停车后放下平板，驾驶车辆上板或连接绞盘。停稳后固定车辆，收起平板运输。卸载时先放下平板并解锁，再倒车或放绳。拖动标题栏移动窗口，右上角按钮折叠窗口。当运输车辆过宽时，放下平板后可能无法沿平板走到小车驾驶位。可以直接站在平板下方、靠近小车驾驶位的位置按 E 上车，或使用牵引绞盘放绳，将小车放下平板。':'Park and deploy the bed. Drive aboard or attach the winch. Secure the vehicle before stowing for transport. To unload, deploy the bed and release the lock, then reverse or pay out the cable. Drag the title bar to move; use the top-right button to collapse. If a wide cargo vehicle blocks the walkway with the bed deployed, stand on the ground below the bed beside its driver seat and press E to board, or use the winch to pay out the cable and lower the vehicle off the bed.'}
english.update(json.loads((root/'src/English.json').read_text(encoding='utf-8')))
missing=[v for v in messages.values() if v not in english]
if missing: raise RuntimeError('Missing English translations: '+repr(missing))
for lang in ('CN','EN'):
    path=root/f'Contents/mods/Flatbed Recovery Truck/42/media/lua/shared/Translate/{lang}/UI.json'
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(json.dumps({k:english.get(v,v) for k,v in messages.items()} if lang=='EN' else messages,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print('Translated',len(messages),'strings via B42 JSON, production Lua is ASCII')
