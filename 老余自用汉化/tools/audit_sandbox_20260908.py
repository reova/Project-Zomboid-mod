"""Read-only upstream audit; report generated under reports/."""
from pathlib import Path
import json, re, sys
sys.dont_write_bytecode = True
from translation_common import load_json, find_cn_dirs, scan_cn_json_values, parse_sandbox_options, sandbox_required_keys
ROOT = Path(__file__).resolve().parents[1]
WS = Path('E:/steam/steamapps/workshop/content/108600')
TARGETS = {
 'ExpandedMoodles': ('3675868751','mods/Expanded-Moodles-main','common'),
 'SimpleBeltFlashlightPlus': ('3778709615','mods/Simple Belt Flashlight Plus','42.20'),
 'PlaceAnywhere': ('3613917826','mods/PlaceAnywhereMod','42.13'),
 'GunsOfMarz': ('3722134990','mods/GunsOfMarz','42.16'),
 'RealisticPowerUsage': ('3779562002','mods/LGRealisticPowerUsage','42.20'),
 'DistilleryBiofuel': ('3721068590','mods/Distillery & Biofuel Framework','42'),
}
def main():
 manifest=load_json(ROOT/'mod_manifest.json')
 external={}
 for label in ('unified','gardenia'):
  meta=manifest[label]; values={}
  for d in find_cn_dirs(WS/meta['workshopId']/meta['modDir']): values.update(scan_cn_json_values(d))
  external[label]=values
 report={}
 for name,(wid,mod,layer) in TARGETS.items():
  base=WS/wid/mod/layer; media=base/'media'; enfile=next((media/'lua/shared/Translate/EN').glob('[Ss]andbox.json'))
  en=load_json(enfile); cn=scan_cn_json_values(media/'lua/shared/Translate/CN')
  so=media/'sandbox-options.txt'; required=sandbox_required_keys(parse_sandbox_options(so))
  keys=set(en)|required
  metaFiles=list((WS/wid/mod).glob('*/mod.info'))
  metaText='\n'.join(p.read_text(encoding='utf-8-sig') for p in metaFiles)
  modid=re.search(r'^id=(.+)$',metaText,re.M).group(1).strip()
  report[name]={'wid':wid,'mod':mod,'layer':layer,'modId':modid,'enFile':enfile.relative_to(WS/wid).as_posix(),'sandboxOptions':so.relative_to(WS/wid).as_posix(),'required':sorted(required),'rows':{k:{'en':en.get(k),'targetCN':cn.get(k),'unified':external['unified'].get(k),'gardenia':external['gardenia'].get(k)} for k in sorted(keys)}}
 out=ROOT/'reports/sandbox-20260908-audit.json';out.parent.mkdir(exist_ok=True)
 out.write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
 print(json.dumps(report,ensure_ascii=False,indent=2))
if __name__=='__main__':main()
