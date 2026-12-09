# Builds one self-contained preview page of the Cloud Skiff (boat + clouds, animated) for a browser.
#   python make_preview.py <path to three.module.min.js> <output folder>
# Writes index.html and copies the OBJ files, boat_styles.json and the wood texture next to it, so the page
# always shows what the game will import. Open it through a web server (python -m http.server), not file://.
import glob, os, re, shutil, sys

HERE = os.path.dirname(os.path.abspath(__file__))


def read(name):
    with open(os.path.join(HERE, name), encoding='utf-8') as f:
        return f.read()


three = open(sys.argv[1], encoding='utf-8').read()
# Turn the module's export list into local names, so the page needs no imports.
m = re.search(r'export\s*\{([^}]*)\}\s*;?\s*$', three)
names = [p.strip() for p in m.group(1).split(',') if p.strip()]
decl = []
for n in names:
    a = n.split(' as ')
    if len(a) == 2 and a[0].strip() != a[1].strip():
        decl.append('const %s = %s;' % (a[1].strip(), a[0].strip()))
three = three[:m.start()] + '\n' + '\n'.join(decl)
html = read('preview_template.html').replace('/*THREE*/', three.replace('</script', '<\\/script'))
os.makedirs(sys.argv[2], exist_ok=True)
with open(os.path.join(sys.argv[2], 'index.html'), 'w', encoding='utf-8') as f:
    f.write(html)
for path in glob.glob(os.path.join(HERE, 'SM_CloudBoat_*.obj')) + [os.path.join(HERE, n) for n in ('boat_styles.json', 'T_BoatWood.png')]:
    shutil.copy(path, sys.argv[2])
print('wrote', sys.argv[2])
