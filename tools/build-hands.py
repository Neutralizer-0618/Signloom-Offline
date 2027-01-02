"""Build the offline web player from the sibling Signloom-iOS project.
Usage: python3 tools/build-hands.py /path/to/Signloom-iOS
The native base and web template are identical as of iteration 52.
"""
import argparse
import hashlib
import json
from pathlib import Path
from runpy import run_path

root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('project', type=Path)
args = parser.parse_args()
engine = args.project / 'Signloom' / 'Engine'
target = root / 'hands' / 'Signloom-Hands.html'


def read(name):
    return (engine / name).read_text(encoding='utf-8')


def replace_once(page, before, after):
    if page.count(before) != 1:
        raise ValueError(f"Unrecognized web template near {before[:45]}")
    return page.replace(before, after)


def payload(name):
    return json.dumps(json.loads(read(name+'.json')), separators=(',', ':'), ensure_ascii=False).replace('<', r'\u003c')


recipe = json.loads(read('PracticeAdjustments.json'))
page = read('Signloom-Hands.html')
if hashlib.sha256(page.encode()).hexdigest() != recipe['source']:
    raise ValueError("The offline model and its adaptations have different source versions.")
patches = recipe['replacements']
if len(patches) != 18:
    raise ValueError("Review the new mobile adaptations before rebuilding.")
# Use the added signs, motion functions, dictionary and camera corrections.
# Keep the desktop controls, expression guide, timer and error recovery.
for item in patches[6:16] + patches[17:]:
    page = replace_once(page, item['before'], item['after'])

# Unresolved words remain marked in the web player. Never invoke the native
# fallback that turns unknown characters into romanized spelling sequences.
code = '\n'.join([read('SentencePlan.js'), read('SmartSearch.js'), read('Continuity.js')])
if '</script' in code.lower():
    raise ValueError("Cannot inline script")
data = ','.join(payload(name) for name in ['Words', 'WordForms', 'PhraseForms', 'Library'])
boot = '''
<script id="lesson-planner">
''' + code + '''
window.installSignloomSearch(''' + data + ''');
window.installWordSupport(null, {}, [], []);
</script>
'''
page = replace_once(page, '<script id="mesh"', boot + '<script id="mesh"')
page = replace_once(page, 'faceCoach.setPlan(So.input || So.turn?.zh || Et?.q || "", Ga, fn, {',
    '''const cue = So.input && Ga.every(Boolean) &&
    window.signloomOutingCue(Ga.map(id=>id.replace(/^cn:/,'')),fn);
  faceCoach.setPlan(cue?.example || So.input || So.turn?.zh || Et?.q || "", Ga, fn, {''')
# Preserve the current web guide if it has changed since the iOS snapshot.
embed = run_path(str(root / 'face-cues' / 'sync.py'))['embed']
target.write_text(embed(page), encoding='utf-8')
