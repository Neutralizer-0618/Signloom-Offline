"""Embed the shared guide in all standalone players. Use --check to verify only."""
from argparse import ArgumentParser
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
PLAYERS = ("index.html", "Signloom.html", "hands/Signloom-Hands.html")


def read(name):
    return (HERE / name).read_text(encoding="utf-8")


def embed(page):
    style = '<style id="faceCoachStyle">'
    guide = '<aside id="faceCoach"'
    info = '<dialog id="fcInfo"'
    script = '// Signloom · optional expression guide.'
    blocks = [
        (style, '</style>', style + '\n' + read('face.css') + '</style>'),
        (guide, '</aside>', read('face.html').rstrip('\n')),
        (info, '</dialog>', read('info.html').rstrip('\n')),
        (script, '</script>', read('face.js') + '\n</script>'),
    ]
    for start, end, new in blocks:
        if page.count(start) != 1 or not new.startswith(start) or not new.endswith(end):
            raise ValueError(f"Check the block starting with {start!r}")
        i = page.index(start)
        j = page.index(end, i) + len(end)
        page = page[:i] + new + page[j:]
    return page


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    changed = {}
    for name in PLAYERS:
        path = ROOT / name
        page = path.read_text(encoding='utf-8')
        updated = embed(page)
        if updated != page:
            changed[path] = updated
    if args.check and changed:
        raise SystemExit('Out of sync: ' + ', '.join(p.name for p in changed))
    for path, updated in changed.items():
        path.write_text(updated, encoding='utf-8')


if __name__ == '__main__':
    main()
