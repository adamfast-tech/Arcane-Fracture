"""Range les planches produites (hd_classes.py, hd_betes.py, hd_zones.py) dans le jeu : images, reliefs réduits de moitié, tableaux.
Usage : python3 range.py <dossier des planches> <dossier des décors et sols>"""
import glob, json, os, shutil, sys
from PIL import Image

J = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../..'); IM = J + '/assets/images'
f = J + '/data/personnages_hd.json'; T = json.load(open(f))
for j in sorted(glob.glob(sys.argv[1] + '/*_hd.json')):
    n = os.path.basename(j)[:-8]; T[n] = json.load(open(j)); shutil.copy(j[:-5] + '.png', IM)
    r = Image.open(j[:-5] + '_n.png'); r.resize(((r.width + 1) // 2, (r.height + 1) // 2), 0).save(f'{IM}/{n}_hd_n.png', optimize=True)
json.dump(T, open(f, 'w'), separators=(',', ':'))
f = J + '/data/decor_hd.json'; D = json.load(open(f)); D.update(json.load(open(sys.argv[2] + '/zones_hd.json'))); json.dump(D, open(f, 'w'), separators=(',', ':'))
for i in glob.glob(sys.argv[2] + '/*.png'):
    shutil.copy(i, IM)
print(len(T), 'personnages,', len(D), 'décors')
