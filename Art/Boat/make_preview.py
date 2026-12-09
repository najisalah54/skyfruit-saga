# Builds one self-contained preview page of the Cloud Skiff (boat + clouds, animated) for a browser.
#   python make_preview.py <path to three.module.min.js> <output.html>
# The page embeds the two OBJ files next to this script, so it always shows what the game will import.
import os, re, sys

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
html = read('preview_template.html')
html = html.replace('/*BOAT*/', read('SM_CloudBoat.obj')).replace('/*CLOUDS*/', read('SM_CloudBoat_Clouds.obj'))
html = html.replace('/*THREE*/', three.replace('</script', '<\\/script'))
with open(sys.argv[2], 'w', encoding='utf-8') as f:
    f.write(html)
print('wrote', sys.argv[2], len(html) // 1024, 'KB')
