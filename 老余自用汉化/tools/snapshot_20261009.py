"""Refresh upstream hash baselines after reviewing the current local versions."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
import sys
sys.dont_write_bytecode=True
from translation_common import load_json,dump_json,DEFAULT_WORKSHOP_ROOT,hash_files,TEXT_SUFFIXES
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/upstream-20261009'

def main():
    m=load_json(ROOT/'mod_manifest.json');titles=load_json(ROOT/'mod_options_titles.json')
    ids={t['workshopId'] for t in m['targets'].values() if not t.get('localSource')}
    ids.update(m[o]['workshopId'] for o in ('unified','gardenia'))
    for key in ('comboValues','optionTexts','rowTexts'):
        ids.update(row['workshopId'] for row in titles.get(key,[]) if 'workshopId' in row)
    external={m[o]['workshopId'] for o in ('unified','gardenia')}
    missing=sorted(w for w in ids if not (DEFAULT_WORKSHOP_ROOT/w).is_dir())
    def collect(w):
        hashes=hash_files(DEFAULT_WORKSHOP_ROOT/w,suffixes=TEXT_SUFFIXES if w in external else None)
        return w,{'scope':'文本配置 (.info/.txt/.lua/.json)' if w in external else '全部文件','file_count':len(hashes),'files':hashes}
    with ThreadPoolExecutor(max_workers=4) as pool: sections=dict(pool.map(collect,sorted(ids-set(missing))))
    p=ROOT/'tests/test_data/workshop_files.sha256.json';old=load_json(p);old['workshops'].update(sections)
    old['generated_at']=datetime.now(timezone.utc).isoformat(timespec='seconds');dump_json(p,old)
    dump_json(D/'snapshot-refresh.json',{'workshops':len(sections),'files':sum(r['file_count'] for r in sections.values()),'unavailable':missing})
    print('refreshed workshops',len(sections),'unavailable',missing)

if __name__=='__main__':main()
