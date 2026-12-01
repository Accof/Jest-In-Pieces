"""Builds the Maxim for the game from the untouched Tripo model (maxim_tripo.glb).
Run: python3 build_maxim.py <maxim_tripo.glb> <out.glb>   (Blender 5 as a Python module)

The Tripo model is one fused mesh, 1.0 long down +Z (the muzzle), +Y up, the
spade grips at -Z, the crank lever on +X, the belt hanging on -X.
The game wants metres, the muzzle down -Z (Godot's forward), and the parts that
move as their own objects:
  Body    everything that does not move
  Crank   the lever on the side that flicks forward and back with every round
          (its origin is the pivot; it turns about its local X)
and markers (empties): Muzzle, Feed (where the belt goes into the feed block),
GripL, GripR, Trigger, CrankPivot, Eject (under the receiver, where the cases
drop out), SightRear, SightFront, Jacket (the middle of the water jacket).
The moulded belt and two stray bullets floating over the jacket are cut out;
the game draws its own belt, which feeds, runs down and is changed.
Steps are numbered; each prints what it did."""
import bpy, bmesh, sys, math
from mathutils import Vector, Matrix
SRC, OUT = sys.argv[-2], sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
gun = [o for o in bpy.data.objects if o.type == "MESH"][0]
gun.name = "Body"; gun.data.name = "Body"

# 1. apply the import's transform (Blender imports glTF +Y up as +Z up) and go back to the
# model's own axes: X, Y (up), Z (the muzzle), so the numbers below are the model's
gun.data.transform(gun.matrix_world); gun.matrix_world = Matrix()
to_model = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1)))   # blender (x, y, z) -> model (x, z, -y)
gun.data.transform(to_model)
bm = bmesh.new(); bm.from_mesh(gun.data)
n0 = len(bm.verts)
bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-6)
lo = Vector([min(v.co[i] for v in bm.verts) for i in range(3)]); hi = Vector([max(v.co[i] for v in bm.verts) for i in range(3)])
print("1. welded %d -> %d vertices; bounds %s .. %s" % (n0, len(bm.verts), tuple(round(c, 3) for c in lo), tuple(round(c, 3) for c in hi)))

def islands():
    seen = set(); out = []
    for f in bm.faces:
        if f.index in seen: continue
        stack = [f]; isl = []; seen.add(f.index)
        while stack:
            g = stack.pop(); isl.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h.index not in seen:
                        seen.add(h.index); stack.append(h)
        out.append(isl)
    return out
bm.faces.ensure_lookup_table()
for i, f in enumerate(bm.faces): f.index = i

def bbox(faces):
    vs = {v for f in faces for v in f.verts}
    return (Vector([min(v.co[i] for v in vs) for i in range(3)]), Vector([max(v.co[i] for v in vs) for i in range(3)]))

# 2. the strays over the jacket and the moulded belt: whole pieces inside their boxes
kill = []
n_float = n_belt = 0
for isl in islands():
    a, b = bbox(isl)
    if a.y > 0.228 and 0.09 < a.z and b.z < 0.17 and abs(a.x) < 0.012 and abs(b.x) < 0.012:
        kill += isl; n_float += 1
    elif b.x <= -0.048 and a.z >= -0.2 and b.z <= -0.08 and b.y <= 0.132:
        kill += isl; n_belt += 1
# (welded, the belt's cartridges are joined to bits of the feed block: so the belt is
# also every face standing out past the right side plate (x -0.049) in its box)
belt_faces = [f for f in bm.faces if f.calc_center_median().x < -0.049 and -0.2 < f.calc_center_median().z < -0.08
              and f.calc_center_median().y < 0.132]
kill = list(set(kill) | set(belt_faces))
bmesh.ops.delete(bm, geom=kill, context="FACES")
print("2. cut %d floating pieces and the belt (%d faces in all)" % (n_float, len(kill)))

# 2b. Tripo never made the side plate behind the belt (the belt hid it): a patch of plate
# there, its texture carried on from the plain plate just behind it (an affine fit of the
# plate's (y, z) to its uv), faced both ways
import numpy as np
uvl = bm.loops.layers.uv.active
plate = [f for f in bm.faces if f.normal.x < -0.7 and -0.05 < f.calc_center_median().x < -0.036
         and -0.42 < f.calc_center_median().z < -0.21 and 0.0 < f.calc_center_median().y < 0.125]
R = np.array([[l.vert.co.y, l.vert.co.z, 1.0] for f in plate for l in f.loops]); U = np.array([l[uvl].uv[:] for f in plate for l in f.loops])
# (as build_smle.py: the plate is spread over several uv islands - fit one, the one
# most of the points are near, and keep dropping what does not fit it)
D = np.linalg.norm(U[:, None, :] - U[None, ::max(1, len(U) // 300), :], axis=2)
seed = U[int(np.argmax((D < 0.03).sum(1)))]
keep = np.linalg.norm(U - seed, axis=1) < 0.04
for _ in range(6):
    if keep.sum() < 6: break
    F, *_ = np.linalg.lstsq(R[keep], U[keep], rcond=None)
    r_all = np.linalg.norm(R @ F - U, axis=1)
    keep = keep & (r_all < max(0.002, np.percentile(r_all[keep], 85)))
res = float(np.median(r_all[keep]))
X, Y0, Y1, Z0, Z1, N = -0.047, 0.045, 0.13, -0.2, -0.082, 4
n_patch = 0
for back in (False, True):
    grid = [[bm.verts.new((X + (0.0005 if back else 0.0), Y0 + (Y1 - Y0) * i / N, Z0 + (Z1 - Z0) * j / N)) for j in range(N + 1)] for i in range(N + 1)]
    for i in range(N):
        for j in range(N):
            q = [grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]]
            vs = q[::-1] if back else q
            f = bm.faces.new(vs)
            for l in f.loops:
                # one plain spot of the plate's own steel (the belt hangs in front of most
                # of it): a stretched copy of the plate's texture read as a patchwork
                l[uvl].uv = tuple(seed + (np.array([l.vert.co.y, l.vert.co.z, 1.0]) @ F - seed) * 0.15)
            n_patch += 1
print("2b. patched the side plate behind the belt: %d faces (uv fit from %d plate faces, median miss %.4f)" % (n_patch, len(plate), res))

# 3. the crank lever: what stands proud of the left side plate between its rear pivot
# and the feed block
CR = dict(x0=0.043, y0=0.112, y1=0.168, z0=-0.40, z1=-0.115)
crank_faces = [f for f in bm.faces if f.calc_center_median().x > CR["x0"] and CR["y0"] < f.calc_center_median().y < CR["y1"] and CR["z0"] < f.calc_center_median().z < CR["z1"]]
cr_lo, cr_hi = bbox(crank_faces)
print("3. crank: %d faces, %s .. %s" % (len(crank_faces), tuple(round(c, 3) for c in cr_lo), tuple(round(c, 3) for c in cr_hi)))
# the pivot: the round boss at the lever's rear end (the middle of its rearmost 2.5 cm)
rear = [v.co for f in crank_faces for v in f.verts if v.co.z < cr_lo.z + 0.025]
PIVOT = Vector((max(c.x for c in rear), sum(c.y for c in rear) / len(rear), sum(c.z for c in rear) / len(rear)))
crank_bm = bmesh.new()
lay_uv = bm.loops.layers.uv.active
cuv = crank_bm.loops.layers.uv.new("UVMap")
vmap = {}
for f in crank_faces:
    vs = []
    for v in f.verts:
        if v not in vmap:
            vmap[v] = crank_bm.verts.new(v.co)
        vs.append(vmap[v])
    try:
        nf = crank_bm.faces.new(vs)
    except ValueError:
        continue
    for l_new, l_old in zip(nf.loops, f.loops):
        l_new[cuv].uv = l_old[lay_uv].uv
bmesh.ops.delete(bm, geom=crank_faces, context="FACES")
print("   pivot %s" % (tuple(round(c, 3) for c in PIVOT),))

# 4. markers, in the model's axes
verts = [v.co.copy() for v in bm.verts]
def top_in(z0, z1, x=0.03):
    c = [p for p in verts if z0 < p.z < z1 and abs(p.x) < x]
    return max(c, key=lambda p: p.y)
mz = [p for p in verts if p.z > 0.48]
BORE_Y = sum(p.y for p in mz) / len(mz); BORE_X = sum(p.x for p in mz) / len(mz)
M = {
    "Muzzle": Vector((BORE_X, BORE_Y, max(p.z for p in verts))),
    "Feed": Vector((-0.058, 0.128, -0.136)),
    "SightRear": top_in(-0.36, -0.2), "SightFront": top_in(0.35, 0.46),
    "CrankPivot": PIVOT,
    "Eject": Vector((0.0, 0.02, -0.16)),
    "Jacket": Vector((BORE_X, BORE_Y - 0.075, 0.2)),
}
grips = [p for p in verts if p.z < -0.44]
for side, sgn in (("GripL", 1.0), ("GripR", -1.0)):
    g = [p for p in grips if p.x * sgn > 0.045]
    M[side] = Vector((sum(p.x for p in g) / len(g), sum(p.y for p in g) / len(g), sum(p.z for p in g) / len(g)))
M["Trigger"] = (M["GripL"] + M["GripR"]) * 0.5 + Vector((0, 0.01, 0.02))
print("4. markers: " + ", ".join("%s %s" % (k, tuple(round(c, 3) for c in v)) for k, v in M.items()))

# 5. into the game's frame: metres (a Maxim, MG08 or Vickers, is about 1.1 m), the muzzle
# down -Z, the origin on the bore just ahead of the receiver (where the trunnion is)
SCALE = 1.1
ORIGIN = Vector((BORE_X, BORE_Y, -0.02))
def game(p):
    q = (Vector(p) - ORIGIN) * SCALE
    return Vector((-q.x, q.y, -q.z))                 # turned half round: +Z muzzle -> -Z
for v in bm.verts:
    v.co = game(v.co)
for v in crank_bm.verts:
    v.co = game(v.co) - game(PIVOT)                  # about its pivot
bmesh.ops.recalc_face_normals(crank_bm, faces=crank_bm.faces[:])
bm.to_mesh(gun.data); bm.free()
crank_me = bpy.data.meshes.new("Crank"); crank_bm.to_mesh(crank_me); crank_bm.free()
crank_me.materials.append(gun.data.materials[0])
crank = bpy.data.objects.new("Crank", crank_me); bpy.context.collection.objects.link(crank)
# the scene is in the game's frame (+Y up): Blender's glTF exporter turns +Z up into +Y,
# so put the data back into Blender's frame first: game (x, y, z) -> blender (x, -z, y)
to_blender = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
gun.data.transform(to_blender); crank.data.transform(to_blender)
def bl(p):
    return Vector((p.x, -p.z, p.y))
crank.location = bl(game(PIVOT))
for k, p in M.items():
    e = bpy.data.objects.new(k, None); e.empty_display_size = 0.02
    e.location = bl(game(p)); bpy.context.collection.objects.link(e)
print("5. scaled %.2f, turned to -Z, origin on the bore; crank pivot at %s (game)" % (SCALE, tuple(round(c, 3) for c in game(PIVOT))))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_image_format="JPEG", export_apply=True)
print("6. wrote", OUT)
