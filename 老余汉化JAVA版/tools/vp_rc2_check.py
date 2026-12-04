"""Check the part files of the Viewpoint 0.1.7-rc2 translation against the frozen source lists."""
import importlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / 'build/upstream-vp-0.1.7-rc2'
FORMAT = re.compile(r'%(?:[0-9]+\$)?[-#+ 0,(]*[0-9]*(?:\.[0-9]+)?[sdfg%]')
digits = lambda s: sorted(re.findall(r'\d+(?:[.,]\d+)*', s))


def load(parts):
    """Return [(source text, translation)] for the part modules, checking each row."""
    lists = {}
    result = []
    bad = 0
    for part in parts:
        module = importlib.import_module(part)
        name = getattr(module, 'SOURCE', 'list.json')
        if name not in lists:
            lists[name] = json.loads((BASE / name).read_text('utf-8'))
        source = lists[name]
        seen = set()
        for rows in (v for v in vars(module).values() if isinstance(v, list) and v and isinstance(v[0], tuple)):
            for idx, prefix, zh in rows:
                raw = source[idx]
                text = raw.replace('\x01', '%s')
                problems = []
                if not raw.replace('\x01', '{}').startswith(prefix) and not text.startswith(prefix):
                    problems.append('prefix')
                if FORMAT.findall(text) != FORMAT.findall(zh):
                    problems.append('format')
                if digits(text) != digits(zh):
                    problems.append('digits')
                if not re.search(r'[㐀-鿿]', zh) and not re.fullmatch(r'[\W\d]*', zh):
                    problems.append('no-cjk')
                if (name, idx) in seen:
                    problems.append('duplicate index')
                seen.add((name, idx))
                if problems:
                    bad += 1
                    print(part, idx, problems, repr(text)[:100], '=>', zh[:60])
                result.append((raw, zh))
    print('rows', len(result), 'problems', bad)
    return result, bad


if __name__ == '__main__':
    load(sys.argv[1:])
