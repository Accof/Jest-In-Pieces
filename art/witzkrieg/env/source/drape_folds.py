# Witzkrieg A19 Stage F: add hanging folds to the settled drape (outward only,
# so it never enters the crates), deeper toward the bottom; recompute normals.
import sys, numpy as np
src, dst = sys.argv[1], sys.argv[2]
lines = open(src).read().splitlines()
V=[];T=[];F=[];head=[]
for l in lines:
    if l.startswith('v '): V.append([float(x) for x in l.split()[1:4]])
    elif l.startswith('vt '): T.append(l)
    elif l.startswith('f '): F.append([int(t.split('/')[0])-1 for t in l.split()[1:4]])
    elif l.startswith('#'): head.append(l)
V=np.array(V); F=np.array(F)
rng=np.random.default_rng(1916)
ph=rng.uniform(0,6.28,4)
y=V[:,1]; x=V[:,0]; z=V[:,2]
hang=(y>0.03)&(y<1.24)&(z>0.12)
t=np.clip(1-(y-0.03)/1.2,0,1)            # 0 at the top edge, 1 at the floor
wave=0.5+0.5*np.sin(x*2*np.pi/0.23+ph[0]+1.8*np.sin(y*3.1+ph[1]))
wave2=0.5+0.5*np.sin(x*2*np.pi/0.07+ph[2]+2.5*y)
amp=(0.03+0.13*t**1.1)*np.clip((y-0.03)/0.08,0,1)*np.clip((1.24-y)/0.08,0,1)
disp=amp*(0.75*wave+0.25*wave2)
V[hang,2]+=disp[hang]
# baked shade: the fold troughs (pressed against the crate) darker
ao=np.ones(len(V)); ao[hang]=(0.3+0.7*np.clip(disp/np.maximum(amp,1e-6),0,1))[hang]
# the pooled part on the floor: a few soft ripples, lifted only
pool=(y<=0.03)&(z>0.2)
V[pool,1]+=(0.02*(0.5+0.5*np.sin(x*2*np.pi/0.18+ph[3]+z*20)))[pool]
# normals
N=np.zeros_like(V)
a,b,c=V[F[:,0]],V[F[:,1]],V[F[:,2]]
fn=np.cross(b-a,c-a)
for k in range(3): np.add.at(N,F[:,k],fn)
N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
with open(dst,'w') as o:
    o.write('# Witzkrieg A19: settled with art/witzkrieg/env/source/cloth_sim.py, folds added (Stage F)\n')
    for v,a_ in zip(V,ao): o.write('v %.5f %.5f %.5f %.3f %.3f %.3f\n'%(v[0],v[1],v[2],a_,a_,a_))
    for t_ in T: o.write(t_+'\n')
    for n in N: o.write('vn %.5f %.5f %.5f\n'%tuple(n))
    for f in F: o.write('f '+' '.join('%d/%d/%d'%(i+1,i+1,i+1) for i in f)+'\n')
print('hang',hang.sum(),'pool',pool.sum())
