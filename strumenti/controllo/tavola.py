import json, sys, glob, os
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(__file__))
D, OUT = sys.argv[1], sys.argv[2]
nomi = sys.argv[3].split(",") if len(sys.argv) > 3 else None
from misura_lib import frame_img
items = []
for p in sorted(glob.glob(f"{D}/*.json")):
    n = os.path.basename(p)[:-5]
    if n.endswith("_x2") or (nomi and n not in nomi): continue
    try: items.append((n, frame_img(D, n)))
    except Exception as e: print("salto", n, e)
S = 3; pad = 6
W = 1500; x = y = pad; rowh = 0; pos = []
for n, im in items:
    w, h = im.width*S, im.height*S
    if x + w > W: x = pad; y += rowh + 14; rowh = 0
    pos.append((n, im, x, y)); x += w + pad; rowh = max(rowh, h)
H = y + rowh + 16
can = Image.new("RGB", (W, H), (22, 22, 28)); d = ImageDraw.Draw(can)
for n, im, x, y in pos:
    big = im.resize((im.width*S, im.height*S), Image.NEAREST)
    can.paste(big, (x, y), big); d.text((x, y + big.height + 1), n[:12], fill=(150,150,150))
can.save(OUT); print(OUT, can.size)
