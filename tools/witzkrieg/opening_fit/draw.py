# Witzkrieg A19: the authored opening's fitting tools. layout.py holds the layout (the source of
# truth); draw.py projects it through the reference camera onto the reference; gen.py writes
# scripts/witzkrieg/opening/opening_layout.gd from it; plan.py draws the plan and elevations.
# Run from the repository root: python3 tools/witzkrieg/opening_fit/draw.py out.jpg
import sys, math
import os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import importlib, layout as L
importlib.reload(L)
from PIL import Image, ImageDraw
S=2
im=Image.open('docs/witzkrieg/reference/opening/reference_crop_959x540.png').convert('RGB').resize((959*S,540*S),Image.LANCZOS)
im=Image.blend(im,Image.new('RGB',im.size,(0,0,0)),0.35)
d=ImageDraw.Draw(im)
def P(X,Y,Z):
    p=L.project(X,Y,Z); return None if p is None else (p[0]*S,p[1]*S)
def poly(pts,c,w=3):
    q=[P(*p) for p in pts]; q=[x for x in q if x]
    if len(q)>1: d.line(q,fill=c,width=w)
def seg_pts(wall, k, n=12):
    out=[]
    for (a,b) in zip(wall[:-1],wall[1:]):
        for i in range(n+1):
            t=i/n; X=a[0]+(b[0]-a[0])*t; Z=a[1]+(b[1]-a[1])*t; h=a[k]+(b[k]-a[k])*t
            out.append((X, L.floor_y(Z)+h if k>1 else L.floor_y(Z), Z))
    return out
for wall,c in [(L.LEFT,(255,200,0)),(L.RIGHT,(255,160,60))]:
    poly(seg_pts(wall,0),(80,255,120))           # foot
    poly(seg_pts(wall,2),c)                      # timber top
    poly(seg_pts(wall,3),(120,255,255),2)        # ground level
    poly(seg_pts(wall,4),(255,90,255))           # parapet top
# duckboard edges & slats
def duck_edge(side):
    pts=[]
    for (a,b) in zip(L.DUCK[:-1],L.DUCK[1:]):
        for i in range(10):
            t=i/10; X=a[0]+(b[0]-a[0])*t; Z=a[1]+(b[1]-a[1])*t
            dx,dz=b[0]-a[0],b[1]-a[1]; n=math.hypot(dx,dz); nx,nz=dz/n,-dx/n
            pts.append((X+side*nx*L.DUCK_W/2, L.floor_y(Z)+0.05, Z+side*nz*L.DUCK_W/2))
    return pts
poly(duck_edge(-1),(0,220,255)); poly(duck_edge(1),(0,220,255))
# slats on the straight first part
z=1.0
while z<9.0:
    # centre X at z (linear in DUCK)
    for (a,b) in zip(L.DUCK[:-1],L.DUCK[1:]):
        if a[1]<=z<=b[1]: X=a[0]+(b[0]-a[0])*(z-a[1])/(b[1]-a[1])
    poly([(X-0.4,L.floor_y(z)+0.05,z),(X+0.4,L.floor_y(z)+0.05,z)],(0,160,200),1)
    z+=L.SLAT
# props as boxes
for n,x,zz,w,dp,h,yaw in L.PROPS:
    y0=L.floor_y(zz)
    cs=[(x-w/2,zz-dp/2),(x+w/2,zz-dp/2),(x+w/2,zz+dp/2),(x-w/2,zz+dp/2)]
    for yy in (y0,y0+h): poly([(a,yy,b) for a,b in cs+cs[:1]],(255,255,255),2)
    for a,b in cs: poly([(a,y0,b),(a,y0+h,b)],(255,255,255),2)
for x,zz,h in L.LANTERNS:
    p=P(x,L.floor_y(zz)+h,zz)
    if p: d.ellipse([p[0]-10,p[1]-14,p[0]+10,p[1]+14],outline=(255,170,0),width=4)
cx,cz,ch=L.CROSS; gy=L.floor_y(cz)+2.2
poly([(cx,gy,cz),(cx,gy+ch,cz)],(255,255,255),3); poly([(cx-0.5,gy+ch*0.78,cz),(cx+0.5,gy+ch*0.78,cz)],(255,255,255),3)
for tx,tz,th in L.TREES: poly([(tx,10,tz),(tx,10+th,tz)],(200,200,255),2)
rx,rz,rb,rs=L.RUIN; poly([(rx-rs/2,rb,rz),(rx+rs/2,rb,rz),(rx+rs/2,rb+rs*0.6,rz),(rx-rs/2,rb+rs*0.6,rz),(rx-rs/2,rb,rz)],(200,200,255),2)
poly([(x,h,z) for x,z,h in L.RIDGE],(150,150,255),2)
# horizon
p=L.project(0,L.EYE,1000)
d.line([(0,p[1]*S),(959*S,p[1]*S)],fill=(0,160,255),width=1)
out=sys.argv[1] if len(sys.argv)>1 else 'fit.jpg'
im.save(out,quality=88); print('saved',out)
