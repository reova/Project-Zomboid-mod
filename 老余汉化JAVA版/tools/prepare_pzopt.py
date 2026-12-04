"""Collect Lua literals with source positions for display-only localization review."""
import hashlib
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
UPSTREAM = Path('E:/Steam/steamapps/workshop/content/108600/3805285544/mods/PZ_Optimization/42')
OUT = ROOT / 'translation_reviews/pzopt-20261004-zh-CN'
TOKEN = re.compile(r'--\[\[.*?\]\]|--[^\n]*|\[(=*)\[.*?\]\1\]|"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'', re.S)

def decode(token):
    if token.startswith('['):
        n = token.index('[', 1)
        return token[n+1:-(n+1)]
    def escape(m):
        s = m.group(1)
        if s.isdigit(): return chr(int(s))
        return {'n':'\n','r':'\r','t':'\t','\\':'\\','"':'"',"'":"'"}.get(s, s)
    return re.sub(r'\\(\d{1,3}|.)', escape, token[1:-1])

def main():
    OUT.mkdir(parents=True, exist_ok=True)
    chunks = OUT / 'chunks'
    chunks.mkdir(exist_ok=True)
    rows, seen, files = [], {}, []
    paths = sorted(UPSTREAM.rglob('*.lua'))
    for path in paths:
        text = path.read_text(encoding='utf-8-sig')
        files.append({'file':str(path), 'sha256':hashlib.sha256(path.read_bytes()).hexdigest()})
        tokens = [m for m in TOKEN.finditer(text) if not m.group().startswith('--')]
        i = 0
        while i < len(tokens):
            token = tokens[i]
            value = decode(token.group())
            end = token.end()
            while i+1 < len(tokens) and re.fullmatch(r'\s*\.\.\s*',text[end:tokens[i+1].start()]):
                i += 1
                value += decode(tokens[i].group())
                end = tokens[i].end()
            i += 1
            if not re.search('[A-Za-z]',value): continue
            line = text.count('\n',0,token.start())+1
            context = text[max(text.rfind('\n',0,token.start()),0):text.find('\n',end) if '\n' in text[end:] else len(text)].strip()
            if value not in seen:
                seen[value] = {'id':len(rows)+1,'source':value,'locations':[]}
                rows.append(seen[value])
            seen[value]['locations'].append({'file':str(path.relative_to(UPSTREAM)), 'line':line, 'context':context[:500]})
    (OUT/'source.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    (OUT/'upstream-files.json').write_text(json.dumps(files,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    # Position preserving chunks, balanced by source words including technical snippets.
    total = sum(len(r['source'].split()) for r in rows)
    groups, group, words = [], [], 0
    for row in rows:
        group.append(row); words += len(row['source'].split())
        if words >= total/6 and len(groups)<5:
            groups.append(group); group=[]; words=0
    if group: groups.append(group)
    for n, group in enumerate(groups,1):
        (chunks/f'chunk-{n:02}-source.json').write_text(json.dumps(group,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print(json.dumps({'strings':len(rows),'words':total,'chunks':[(n,len(g),sum(len(r['source'].split()) for r in g)) for n,g in enumerate(groups,1)]}))

if __name__ == '__main__': main()
