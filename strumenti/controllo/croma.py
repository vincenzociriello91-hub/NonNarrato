import sys, glob, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from misura_lib import frame_img
D=sys.argv[1]
for p in sorted(glob.glob(D+"/*.json")):
    n=os.path.basename(p)[:-5]
    if n.endswith("_x2"): continue
    a=np.asarray(frame_img(D,n)).astype(float)/255; m=a[...,3]>0.5
    if not m.any(): continue
    c=a[...,:3][m]; l=(0.2126*c[:,0]+0.7152*c[:,1]+0.0722*c[:,2]).mean(); k=(c.max(1)-c.min(1)).mean()
    flag = ("  CROMA" if k>0.16 else "") + ("  LUCE" if l<0.10 or l>0.45 else "")
    print(f"{n:20s} luce {l:.2f} colore {k:.2f}{flag}", "x2" if os.path.exists(f"{D}/{n}_x2.json") else "NO_X2")
