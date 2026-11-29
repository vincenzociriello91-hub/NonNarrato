import json
from PIL import Image
def frame_img(D, nome):
    j = json.load(open(f"{D}/{nome}.json")); im = Image.open(f"{D}/{nome}.png").convert("RGBA")
    anim = j["animazioni"]; a = anim.get("fermo") or anim.get("base") or anim.get("chiuso") or next(iter(anim.values()))
    f = a["frame"][0]
    if "fotogrammi" in j: x,y,w,h = j["fotogrammi"][f][:4]
    else:
        w,h = j["cella"]; c = j["colonne"]; x,y = (f%c)*w, (f//c)*h
    return im.crop((x,y,x+w,y+h))
