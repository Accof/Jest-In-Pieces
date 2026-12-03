# Witzkrieg A19: the authored opening's fitting tools. layout.py holds the layout (the source of
# truth); draw.py projects it through the reference camera onto the reference; gen.py writes
# scripts/witzkrieg/opening/opening_layout.gd from it; plan.py draws the plan and elevations.
# Run from the repository root: python3 tools/witzkrieg/opening_fit/draw.py out.jpg
import sys, math; import os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import layout as L
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, Circle, Polygon
fig=plt.figure(figsize=(17,10),dpi=110)
ax=fig.add_axes([0.03,0.06,0.42,0.88])
ax.set_title('STAGE C BLOCKOUT: PLAN (as built, from OpeningLayout)\nX across, Z ahead of the reference camera; metres',fontsize=10)
lx=[p[0] for p in L.LEFT]; lz=[p[1] for p in L.LEFT]; rx=[p[0] for p in L.RIGHT]; rz=[p[1] for p in L.RIGHT]
ax.plot(lx,lz,color='saddlebrown',lw=4,label='left board face'); ax.plot(rx,rz,color='peru',lw=4,label='right board face')
def edge(side):
    out=[]
    for (a,b) in zip(L.DUCK[:-1],L.DUCK[1:]):
        dx,dz=b[0]-a[0],b[1]-a[1]; n=math.hypot(dx,dz); nx,nz=dz/n*side*L.DUCK_W/2,-dx/n*side*L.DUCK_W/2
        out+= [(a[0]+nx,a[1]+nz),(b[0]+nx,b[1]+nz)]
    return out
poly=edge(1)+edge(-1)[::-1]
ax.add_patch(Polygon(poly,closed=True,color='silver',alpha=0.7,label='duckboards 0.8 m'))
for n,x,z,w,d,h,yaw in L.PROPS:
    if 'barrel' in n: ax.add_patch(Circle((x,z),w*0.45,color='sienna',alpha=0.8))
    else: ax.add_patch(Rectangle((x-w/2,z-d/2),w,d,color='olive',alpha=0.6))
    if n in ('barrel','small box','small crate R','barrel R1','stump post') or n.startswith('crate 3'):
        ax.text(x+w/2+0.05,z,n.replace(' (top)','').replace('crate 3','crate stack (3 high, 1.26 m)'),fontsize=7)
for i,(x,z,h) in enumerate(L.LANTERNS):
    ax.plot(x,z,'o',color='orange',ms=8); ax.text(x+0.12,z+0.15,f'lantern {i+1} ({h} m)',fontsize=7)
ax.plot(L.CROSS[0],L.CROSS[1],'+',color='k',ms=14,mew=3); ax.text(L.CROSS[0]+0.2,L.CROSS[1],'cross (2.4 m, on the ground)',fontsize=7)
ax.plot(L.SIGN[0],L.SIGN[1],'s',color='k',ms=5); ax.text(L.SIGN[0]-2.6,L.SIGN[1]+0.3,'signboard',fontsize=7)
ax.plot(0,0,'o',color='red',ms=10,label='reference camera'); ax.annotate('',xy=(0,1.6),xytext=(0,0),arrowprops=dict(arrowstyle='->',lw=2,color='red'))
ax.plot(0.35,-5,'v',color='blue',ms=10,label='where the player wakes')
f=math.tan(math.radians(L.FOV_V/2))*16/9
for s in (-1,1): ax.plot([0,s*f*7],[0,7],ls=':',color='r',lw=1)
for z,txt in [(1.7,'4.1 m'),(5.1,'3.6 m'),(7.1,'3.0 m')]:
    # wall to wall at z
    def at(w):
        for a,b in zip(w[:-1],w[1:]):
            if a[1]<=z<=b[1]: t=(z-a[1])/(b[1]-a[1]); return a[0]+(b[0]-a[0])*t
    xl,xr=at(L.LEFT),at(L.RIGHT)
    ax.annotate('',xy=(xl,z),xytext=(xr,z),arrowprops=dict(arrowstyle='<->',color='navy',lw=1))
    ax.text(xr+0.15,z-0.25,f'{xr-xl:.1f} m wall to wall',fontsize=7,color='navy')
ax.set_xlim(-5,8); ax.set_ylim(-9,15); ax.set_aspect('equal'); ax.grid(alpha=0.3); ax.set_xlabel('X (m)'); ax.set_ylabel('Z (m)'); ax.legend(loc='lower right',fontsize=7)
def elev(axe,wall,title,col,extra):
    zs=[p[1] for p in wall]; fl=[L.floor_y(z) for z in zs]
    t=[f+p[2] for f,p in zip(fl,wall)]; g=[f+p[3] for f,p in zip(fl,wall)]; pp=[f+p[4] for f,p in zip(fl,wall)]
    axe.fill_between(zs,fl,t,color=col,alpha=0.75,label='timber boarding')
    axe.fill_between(zs,t,g,color='tan',alpha=0.9,label='sandbag revetment')
    axe.fill_between(zs,g,pp,color='khaki',alpha=0.9,label='parapet')
    axe.plot(zs,fl,color='k',lw=1); axe.plot(zs,pp,color='darkgoldenrod',lw=2)
    axe.plot([z for z in zs],[f+L.EYE for f in fl],ls='--',color='red',lw=1); axe.text(-7.8,L.EYE+0.05,'eye 1.65',color='red',fontsize=8)
    for z,h,txt in extra: axe.plot(z,h,'o',color='k',ms=4); axe.text(z+0.1,h+0.05,txt,fontsize=7)
    for z,tt,pv in zip(zs,t,pp):
        if -1<z<13: axe.text(z,pv+0.07,f'{pv:.2f}',fontsize=6,ha='center',color='darkgoldenrod'); axe.text(z,tt-0.17,f'{tt:.2f}',fontsize=6,ha='center')
    axe.set_title(title,fontsize=10); axe.set_xlim(-8.5,14); axe.set_ylim(0,3.2); axe.grid(alpha=0.3); axe.set_xlabel('Z (m) along the trench'); axe.set_ylabel('height above the walkway datum (m)'); axe.legend(loc='upper right',fontsize=7)
a1=fig.add_axes([0.5,0.56,0.48,0.37]); elev(a1,L.LEFT,'LEFT WALL elevation (as built)','saddlebrown',[(2.45,2.1,'lantern post 2.10'),(2.5,1.57,'lantern 1'),(5.1,1.02,'barrel 1.02'),(1.7,1.26,'crates 1.26')])
a2=fig.add_axes([0.5,0.08,0.48,0.37]); elev(a2,L.RIGHT,'RIGHT WALL elevation (as built)','peru',[(4.35,1.05,'shovel (real size, leaning)'),(3.3,0.30,'small crate'),(1.55,1.0,'barrel R1')])
fig.savefig(sys.argv[1] if len(sys.argv)>1 else 'plan_and_elevations.png'); print('ok')
