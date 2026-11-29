import sys,os
from PIL import Image
def blocchi(path, soglia=int(os.environ.get("SOGLIA","8")), minimo=20):
    im=Image.open(path).convert('L'); w,h=im.size; im=im.resize((w//4,h//4),Image.BOX); w,h=im.size
    px=im.load(); vis=[[False]*w for _ in range(h)]; out=[]
    for y in range(h):
        for x in range(w):
            if vis[y][x] or px[x,y]>=soglia: continue
            st=[(x,y)]; vis[y][x]=True; pts=[]
            while st:
                cx,cy=st.pop(); pts.append((cx,cy))
                for nx,ny in ((cx+1,cy),(cx-1,cy),(cx,cy+1),(cx,cy-1)):
                    if 0<=nx<w and 0<=ny<h and not vis[ny][nx] and px[nx,ny]<soglia:
                        vis[ny][nx]=True; st.append((nx,ny))
            if len(pts)<minimo: continue
            xs=[p[0] for p in pts]; ys=[p[1] for p in pts]
            bw=max(xs)-min(xs)+1; bh=max(ys)-min(ys)+1; fill=len(pts)/(bw*bh)
            if fill>=0.9 and bw>=6 and bh>=5: out.append((min(xs)*4,min(ys)*4,bw*4,bh*4,round(fill,2)))
    return out
for d in sys.argv[1:]:
    tot=0
    for f in sorted(os.listdir(d)):
        if not f.endswith('.png'): continue
        b=blocchi(os.path.join(d,f)); tot+=len(b)
        if b: print(d.split('/')[-1], f, b)
    print(d.split('/')[-1],'TOTALE',tot)
