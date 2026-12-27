# usage: python3 -I refs.py <docs folder> <out file>
# Collects the method references of README.md, doc/*.md, doc/requirements.ston and lepiter/*.lepiter for refs-check.st:
# each `Class>>#selector`, and each bare `#selector` that continues a list of them ("`C>>#a`, `#b` and `#c`").
# Writes one line per reference: file, class, selector and kind (ref or cont), separated by tabs.
# Left out, and counted:
# - a bare `#symbol` that does not follow the previous item with only a list separator between them: a value, such as
#   "`C>>#policy` answers `#keep` or `#load`";
# - a reference in a row of doc/DECISIONS.md that records a removal or a rename (the row, or a row it is part of, says
#   removed, gone, deprecated, renamed, replaced, earlier, or has ->), or in its Context row, which tells what was
#   before the decision: those methods are meant not to exist.
import sys, re, os, glob, json

if len(sys.argv) != 3:
    sys.exit('usage: refs.py <docs folder> <out file>')
root, out = sys.argv[1], sys.argv[2]
files = [os.path.join(root, 'README.md')] + sorted(glob.glob(os.path.join(root, 'doc', '*.md'))) \
    + [os.path.join(root, 'doc', 'requirements.ston')] + sorted(glob.glob(os.path.join(root, 'lepiter', '*.lepiter')))
REF = re.compile(r'\b((?:T?GtL|DiskStore|MemoryStore|FileSystem|BaselineOf)[A-Za-z0-9]*)( class)?>>#?([a-zA-Z][A-Za-z0-9_]*:?(?:[a-zA-Z][A-Za-z0-9_]*:)*)')
CONT = re.compile(r'`#([a-zA-Z][A-Za-z0-9_]*:?(?:[a-zA-Z][A-Za-z0-9_]*:)*)`')
SEPARATOR = re.compile(r'^`?[\s,;/]*(?:(?:and|or)[\s,;/]*)?`?$')
REMOVAL = re.compile(r'\b(?:removed|gone|deprecated|renamed|replaced|earlier)\b|->|^\s*(?:[-*]|\d+\.)\s+\*\*Context:\*\*', re.IGNORECASE)
BULLET = re.compile(r'^(\s*)(?:[-*]|\d+\.)\s')


def lepiter_texts(path):
    found = []

    def walk(o):
        if isinstance(o, dict):
            for k, v in o.items():
                if k == 'string' and isinstance(v, str):
                    found.append(v)
                else:
                    walk(v)
        elif isinstance(o, list):
            for v in o:
                walk(v)

    with open(path, encoding='utf-8') as f:
        walk(json.load(f))
    return found


def removal_lines(lines):
    """The indexes of the lines that belong to a list row which, or one of whose enclosing rows, records a removal."""
    flagged = set()
    stack = []  # (indent, says removal) of the enclosing rows
    current = False
    for i, line in enumerate(lines):
        m = BULLET.match(line)
        if m:
            indent = len(m.group(1))
            while stack and stack[-1][0] >= indent:
                stack.pop()
            j = i + 1
            row = line
            while j < len(lines) and lines[j].strip() and not BULLET.match(lines[j]) and lines[j].startswith(' '):
                row += ' ' + lines[j]
                j += 1
            says = bool(REMOVAL.search(row)) or any(s for _, s in stack)
            stack.append((indent, bool(REMOVAL.search(row))))
            current = says
        elif not line.strip() or not line.startswith(' '):
            stack = []
            current = False
        if current:
            flagged.add(i)
    return flagged


def references(text, skipped_at=None):
    """The references of one paragraph; skipped_at(offset) tells whether a reference there is left out."""
    found, values, skipped = [], 0, 0
    last, last_end = None, 0
    events = sorted([(m.start(), 'ref', m) for m in REF.finditer(text)] + [(m.start(), 'cont', m) for m in CONT.finditer(text)],
                    key=lambda e: e[0])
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
        if skipped_at and skipped_at(start):
            skipped += 1
        else:
            found.append(item)
    return found, values, skipped


rows, values, skipped = set(), 0, 0
for path in files:
    if not os.path.exists(path):
        continue
    name = os.path.relpath(path, root)
    if path.endswith('.lepiter'):
        paragraphs = [(t, None) for t in lepiter_texts(path)]
    else:
        with open(path, encoding='utf-8') as f:
            content = f.read()
        lines = content.split('\n')
        flagged = removal_lines(lines) if name == os.path.join('doc', 'DECISIONS.md') else set()
        starts, offset = [], 0
        for line in lines:
            starts.append(offset)
            offset += len(line) + 1
        paragraphs, offset = [], 0
        for para in content.split('\n\n'):
            base = offset
            first = content.count('\n', 0, base)

            def skipped_at(pos, base=base, first=first):
                line = first + content.count('\n', base, base + pos)
                return line in flagged

            paragraphs.append((para, skipped_at if flagged else None))
            offset += len(para) + 2
    for text, skipped_at in paragraphs:
        found, v, s = references(text, skipped_at)
        values += v
        skipped += s
        for cls, sel, kind in found:
            rows.add((name, cls, sel, kind))
with open(out, 'w', encoding='utf-8') as o:
    for r in sorted(rows):
        o.write('\t'.join(r) + '\n')
print(len(rows), 'references;', values, 'list items read as values;', skipped, 'left out in rows of DECISIONS on removals')
