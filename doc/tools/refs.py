# usage: python3 -I refs.py <docs folder> <out file>
# Collects the references of README.md, doc/*.md, doc/requirements.ston and lepiter/*.lepiter (the text of every text
# snippet and the code of every Pharo snippet) for refs-check.st: each `Class>>#selector`, each bare `#selector` that
# continues a list of them ("`C>>#a`, `#b` and `#c`"), each class name of the workbench (GtL..., TGtL...) that
# names no method, and each keyword selector written alone between backticks ("`enableIn:`"), which some class must
# implement.
# Writes one line per reference: file, class (- for a selector alone), selector (- for a class name) and kind (ref, cont,
# class or sel), separated by tabs.
# Left out, and counted:
# - a bare `#symbol` that does not follow the previous item with only a list separator between them: a value, such as
#   "`C>>#policy` answers `#keep` or `#load`";
# - a class name followed by an ellipsis, a prefix ("`GtLExample…` classes").
import sys, re, os, glob, json

if len(sys.argv) != 3:
    sys.exit('usage: refs.py <docs folder> <out file>')
root, out = sys.argv[1], sys.argv[2]
files = [os.path.join(root, 'README.md')] + sorted(glob.glob(os.path.join(root, 'doc', '*.md'))) \
    + [os.path.join(root, 'doc', 'requirements.ston')] + sorted(glob.glob(os.path.join(root, 'lepiter', '*.lepiter')))
REF = re.compile(r'\b((?:T?GtL|DiskStore|MemoryStore|FileSystem|BaselineOf)[A-Za-z0-9]*)( class)?>>#?([a-zA-Z][A-Za-z0-9_]*:?(?:[a-zA-Z][A-Za-z0-9_]*:)*)')
CLASS = re.compile(r'\b(T?GtL[A-Z][A-Za-z0-9]*)\b(?!( class)?>>|[-.]\w|…)')
CONT = re.compile(r'`#([a-zA-Z][A-Za-z0-9_]*:?(?:[a-zA-Z][A-Za-z0-9_]*:)*)`')
KEYWORD = re.compile(r'`#?([a-z][A-Za-z0-9_]*:(?:[a-z][A-Za-z0-9_]*:)*)`')
SEPARATOR = re.compile(r'^`?[\s,;/]*(?:(?:and|or)[\s,;/]*)?`?$')


def lepiter_texts(path):
    found = []

    def walk(o):
        if isinstance(o, dict):
            for k, v in o.items():
                if k in ('string', 'code') and isinstance(v, str):
                    found.append(v)
                else:
                    walk(v)
        elif isinstance(o, list):
            for v in o:
                walk(v)

    with open(path, encoding='utf-8') as f:
        walk(json.load(f))
    return found


def references(text):
    """The references of one paragraph."""
    found, values = [], 0
    last, last_end = None, 0
    events = sorted([(m.start(), 'ref', m) for m in REF.finditer(text)] + [(m.start(), 'cont', m) for m in CONT.finditer(text)],
                    key=lambda e: e[0])
    for m in CLASS.finditer(text):
        found.append((m.group(1), '-', 'class'))
    for m in KEYWORD.finditer(text):
        found.append(('-', m.group(1), 'sel'))
    for start, kind, m in events:
        if kind == 'ref':
            last = m.group(1) + (m.group(2) or '')
            item = (last, m.group(3), 'ref')
        elif last is not None and SEPARATOR.match(text[last_end:start]):
            item = (last, m.group(1), 'cont')
        else:
            if last is not None:
                values += 1
            last = None
            continue
        last_end = m.end()
        found.append(item)
    return found, values


rows, values = set(), 0
for path in files:
    if not os.path.exists(path):
        continue
    name = os.path.relpath(path, root)
    if path.endswith('.lepiter'):
        paragraphs = lepiter_texts(path)
    else:
        with open(path, encoding='utf-8') as f:
            paragraphs = f.read().split('\n\n')
    for text in paragraphs:
        found, v = references(text)
        values += v
        for cls, sel, kind in found:
            rows.add((name, cls, sel, kind))
with open(out, 'w', encoding='utf-8') as o:
    for r in sorted(rows):
        o.write('\t'.join(r) + '\n')
print(len(rows), 'references;', values, 'list items read as values')
