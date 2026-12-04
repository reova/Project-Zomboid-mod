"""Inventory a downloaded PZ build and collect new literals without editing it."""
import argparse,hashlib,json,re
from pathlib import Path
from prepare_pzopt import TOKEN,decode,UPSTREAM
from viewpoint_classfile import references

ROOT=Path(__file__).resolve().parents[1]
def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output',required=True)
    parser.add_argument('--previous')
    parser.add_argument('--upstream',type=Path,default=UPSTREAM)
    args=parser.parse_args()
    upstream=args.upstream
    out=ROOT/args.output
    manifest=json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
    previous_path=ROOT/(args.previous or manifest['targets']['PZ_Optimization']['reviewFile'])
    previous=json.loads(previous_path.read_text(encoding='utf-8'))
    assert out.resolve()!=previous_path.parent.resolve(), 'Use a separate review directory.'
    assert not (out/'source.json').exists(), 'Inventory already exists; review it before replacing it.'
    out.mkdir(parents=True,exist_ok=True)
    version=re.search(r'^modversion=(.+)$',(upstream/'mod.info').read_text(encoding='utf-8'),re.M).group(1).strip()
    known={r['source']:r for r in previous['records']}
    seen,files={},[]
    next_id=max(r['id'] for r in previous['records'])+1
    for path in sorted(upstream.rglob('*.lua')):
        text=path.read_text(encoding='utf-8-sig')
        tokens=[m for m in TOKEN.finditer(text) if not m.group().startswith('--')]
        i=0
        while i<len(tokens):
            token=tokens[i];value=decode(token.group());end=token.end()
            while i+1<len(tokens) and re.fullmatch(r'\s*\.\.\s*',text[end:tokens[i+1].start()]):
                i+=1;value+=decode(tokens[i].group());end=tokens[i].end()
            i+=1
            if not re.search('[A-Za-z]',value):continue
            if value not in seen:
                entry=known.get(value)
                seen[value]={'id':entry['id'] if entry else next_id,'source':value,'locations':[],
                             'known':bool(entry),'previous_translation':entry.get('translation') if entry else None}
                if not entry:next_id+=1
            context=text[max(text.rfind('\n',0,token.start()),0):text.find('\n',end) if '\n' in text[end:] else len(text)].strip()
            seen[value]['locations'].append({'file':str(path.relative_to(upstream)),'line':text.count('\n',0,token.start())+1,'context':context[:900]})
    rows=list(seen.values());added=[r for r in rows if not r['known']]
    removed=[r for r in previous['records'] if r['source'] not in seen]
    for path in sorted(p for p in upstream.rglob('*') if p.is_file()):
        files.append({'file':str(path),'sha256':hashlib.sha256(path.read_bytes()).hexdigest()})
    for name,contents in [('source.json',rows),('new-source.json',added),('removed-source.json',removed),('upstream-files.json',files)]:
        (out/name).write_text(json.dumps(contents,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    overlay=upstream/'pzopt-classes/pzopt/Overlay.class'
    _,strings=references(overlay.read_bytes())
    old_overlay={r['source'] for r in previous['overlay']}
    candidates=sorted(s for s in strings if re.search('[A-Za-z]',s) and s not in old_overlay)
    (out/'overlay-literals.json').write_text(json.dumps(candidates,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    java_strings={}
    for path in sorted((upstream/'pzopt-classes/pzopt').rglob('*.class')):
        _,literals=references(path.read_bytes())
        for literal in literals:
            if re.search('[A-Za-z]',literal):
                java_strings.setdefault(literal,[]).append(str(path.relative_to(upstream)))
    (out/'java-literals.json').write_text(json.dumps(java_strings,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    summary={'version':version,'previous_version':previous['version'],'current_literals':len(rows),'added_literals':len(added),
             'added_words':sum(len(r['source'].split()) for r in added),'old_literals_retained':len(rows)-len(added),
             'removed_literals':len(removed),'upstream_files':len(files),
             'overlay_sha256':hashlib.sha256(overlay.read_bytes()).hexdigest()}
    (out/'inventory.json').write_text(json.dumps(summary,indent=2)+'\n',encoding='utf-8')
    print(json.dumps(summary,ensure_ascii=False,indent=2))

if __name__=='__main__':main()
