"""Build the Eisenkasper's game body from his Tripo model (1 Dec 2026).

Run with Blender's Python (`pip install bpy`, or blender --background --python):
    python3 tools/build_eisenkasper.py <tripo.glb> <witzsoldat.blend> <out dir>

Writes into <out dir>:
  eisenkasper.glb          skinned body on the WitzSoldat's skeleton, with the
                           model's own PBR maps (colour, metal/roughness, normal)
  eisenkasper_gibs.glb     one mesh per dismemberment segment (Gib_<Segment>);
                           no images: the game gives them the body's material
  eisenkasper.json         segments, rest box, eyes, muzzles (Godot axes)
  eisenkasper.blend        the working file, for hand fixes

The Iron Jester: a war automaton of rusted plate, pipes and gears, a Stahlhelm
over a respirator face with two red eyes, a boiler on his back, a ragged
harlequin tabard, and a drum-fed machine gun built onto each forearm. Tripo
made him in an A-pose: the upper arms hang out and down, the forearms (the
guns) point out, forward and down.

Adapted from tools/build_witzsoldat_dark.py (the same skeleton, segments, caps,
gibs and rest-position conventions), with what a machine needs instead:
- Rigid parts: every vertex follows one bone, fully (plate, pipes and gun
  barrels do not bend like flesh).
- Segments by limb, not by planes across a T-pose: each vertex goes to the
  nearest limb (a capsule per bone, sized to the limb), then the limb is cut
  along its own bones by planes square to them at each joint (the arms slope
  and the guns splay, so the cuts are square to the bone, not to an axis).
- No helmet to cut off: the Stahlhelm is riveted on.
- The eyes and the muzzles are found and written to the json: the game lights
  the eyes and fires from the muzzles.

Same conventions as the clown and the WitzSoldat (see clown_segments.json):
- Segments: 15 ids in the second UV map "SegmentID" (u = (id + 0.5) / 16,
  v = 0.5, or 0.25 for a stump cap).
- Rest pose: each vertex's rest position in Godot axes, normalised to the
  rest box, in the colour attribute "RestPos".
- Stumps: each cut gets a cap ("Gore" material) with a core ("BoneCore"),
  labelled with the child segment so the shader shows it only once that part
  is gone. A machine's caps are dressed as iron and brass in the game.
"""
import json
import math
import os
import sys

import bpy  # first: bmesh and mathutils come with it
import bmesh
import mathutils
from mathutils import Vector

SRC, WITZ, OUT = sys.argv[-3:]
OUTNAME = "eisenkasper"

SEGMENTS = ["Pelvis", "Torso", "Head", "LeftUpperArm", "LeftLowerArm", "LeftHand", "LeftUpperLeg", "LeftLowerLeg",
            "LeftFoot", "RightUpperArm", "RightLowerArm", "RightHand", "RightUpperLeg", "RightLowerLeg", "RightFoot"]
SEG = {n: i for i, n in enumerate(SEGMENTS)}
SEGMENT_BONE = {"Pelvis": "Hips", "Torso": "Spine", "Head": "Neck"}

# --- joints (Blender axes: +X the model's left, -Y forward, +Z up), metres ----
# measured from the model at height 1 and scaled: a little taller than a soldier
HEIGHT = 2.05
K = HEIGHT
NECK_CUT = 0.815 * K   # head comes off here (under the respirator's chin)
WAIST = 0.54 * K       # pelvis / torso
CHEST_Z = 0.64 * K     # spine / chest
ANKLE_Z = 0.095 * K    # the boot's top


def P(x, y, z):
    return (x * K, y * K, z * K)


BONES = {
    "Hips": (P(0, 0.04, 0.46), P(0, 0.04, 0.54)),
    "Spine": (P(0, 0.04, 0.54), P(0, 0.04, 0.64)),
    "Chest": (P(0, 0.04, 0.64), P(0, 0.035, 0.80)),
    "Neck": (P(0, 0.035, 0.80), P(0, 0.02, 0.815)),
    "Head": (P(0, 0.02, 0.815), P(0, 0.0, 0.97)),
    "LeftShoulder": (P(0.04, 0.04, 0.76), P(0.15, 0.04, 0.745)),
    "LeftUpperArm": (P(0.15, 0.04, 0.745), P(0.21, 0.03, 0.62)),
    "LeftLowerArm": (P(0.21, 0.03, 0.62), P(0.30, -0.03, 0.53)),
    "LeftHand": (P(0.30, -0.03, 0.53), P(0.45, -0.14, 0.40)),
    "LeftUpperLeg": (P(0.09, 0.04, 0.46), P(0.15, 0.04, 0.27)),
    "LeftLowerLeg": (P(0.15, 0.04, 0.27), P(0.165, 0.045, 0.095)),
    "LeftFoot": (P(0.165, 0.045, 0.095), P(0.175, -0.06, 0.02)),
    "LeftToes": (P(0.175, -0.06, 0.02), P(0.18, -0.09, 0.02)),
}
for name in list(BONES):
    if name.startswith("Left"):
        h, t = BONES[name]
        BONES["Right" + name[4:]] = ((-h[0], h[1], h[2]), (-t[0], t[1], t[2]))

PARENT_SEG = {"UpperArm": "Torso", "LowerArm": "UpperArm", "Hand": "LowerArm",
              "UpperLeg": "Pelvis", "LowerLeg": "UpperLeg", "Foot": "LowerLeg", "Head": "Torso"}

# limbs: the capsule radius each bone's nearest-test uses (m)
RADIUS = {"UpperArm": 0.05 * K, "LowerArm": 0.06 * K, "Hand": 0.05 * K,
          "UpperLeg": 0.07 * K, "LowerLeg": 0.05 * K, "Foot": 0.05 * K}
CORE_R = 0.12 * K       # the trunk


INF = float("inf")


def _seg_dist(p, a, b):
    a = Vector(a)
    b = Vector(b)
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length


def _beyond(p, bone):
    """Past the joint at the head of `bone`, along it."""
    h, t = BONES[bone]
    return (p - Vector(h)).dot((Vector(t) - Vector(h)).normalized()) > 0.0


def seg_of(p: Vector) -> str:
    # the head: above the cut, inside the helmet (not the boiler's pipe behind it)
    if p.z >= NECK_CUT and abs(p.x) < 0.13 * K and p.y < 0.105 * K:
        return "Head"
    # nearest of the trunk and the limbs, each distance over its limb's size
    # out past the hips at the guns' height it is gun, drum or cable: arm
    arm_only = abs(p.x) > 0.19 * K and 0.3 * K < p.z < 0.64 * K
    best, bd = "core", (INF if arm_only else _seg_dist(p, (0, 0.04 * K, 0.46 * K), (0, 0.04 * K, 0.85 * K)) / CORE_R)
    for side in ("Left", "Right"):
        for part in ("UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot"):
            if arm_only and part in ("UpperLeg", "LowerLeg", "Foot"):
                continue
            h, t = BONES[side + part]
            d = _seg_dist(p, h, t) / RADIUS[part]
            if d < bd:
                best, bd = side + part, d
    if best == "core":
        return "Torso" if p.z >= WAIST else "Pelvis"
    side = "Left" if best.startswith("Left") else "Right"
    if "Arm" in best or "Hand" in best:
        if not _beyond(p, side + "UpperArm"):
            return "Torso"
        if _beyond(p, side + "Hand"):
            return side + "Hand"
        if _beyond(p, side + "LowerArm"):
            return side + "LowerArm"
        return side + "UpperArm"
    if not _beyond(p, side + "UpperLeg"):
        return "Pelvis"
    if p.z < ANKLE_Z:
        return side + "Foot"          # the boot, cut level across the top of it
    if _beyond(p, side + "LowerLeg"):
        return side + "LowerLeg"
    return side + "UpperLeg"


def parent_of(seg: str) -> str:
    if seg == "Head":
        return "Torso"
    side = "Left" if seg.startswith("Left") else "Right"
    base = seg[len(side):]
    par = PARENT_SEG[base]
    return par if par in ("Torso", "Pelvis") else side + par


def cut_of(seg: str):
    """The plane between a segment and its parent: the joint, square to the bone."""
    if seg == "Head":
        return Vector((0, 0, NECK_CUT)), Vector((0, 0, 1))
    h, t = BONES[seg]
    if seg.endswith("Foot"):
        return Vector((h[0], h[1], ANKLE_Z)), Vector((0, 0, -1))
    return Vector(h), (Vector(t) - Vector(h)).normalized()


SEVERABLE = [s for s in SEGMENTS if s not in ("Pelvis", "Torso")]


# --- weights: rigid, one bone each ---------------------------------------------------
BONE_OF = {"Pelvis": "Hips", "Head": "Head"}


def weights_for(p: Vector, s: str = None) -> dict:
    s = s or seg_of(p)
    if s == "Torso":
        side = "Left" if p.x > 0 else "Right"
        if abs(p.x) > 0.105 * K and p.z > 0.68 * K:
            return {side + "Shoulder": 1.0}
        if p.z >= 0.80 * K:
            return {"Neck": 1.0}
        return {"Chest": 1.0} if p.z >= CHEST_Z else {"Spine": 1.0}
    return {BONE_OF.get(s, s): 1.0}


# --- build ---------------------------------------------------------------------------
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
meshes = sorted([o for o in bpy.data.objects if o.type == "MESH"], key=lambda o: -len(o.data.vertices))
body = meshes[0]
for o in meshes[1:]:                   # Tripo slivers
    bpy.data.objects.remove(o)
body.name = "Eisenkasper"
bpy.context.view_layer.objects.active = body
body.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
top = max(v.co.z for v in body.data.vertices)
scale = HEIGHT / top
for v in body.data.vertices:
    v.co *= scale
mat = body.data.materials[0]
mat.name = "Material"
print("scaled by %.3f" % scale)


# --- (overhaul, 1 Dec) the hanging cables go --------------------------------------------
# Tripo's model has cables hanging free: loops under each drum, leads from the
# torso down past the hips, a strand off the shin. Skinned rigidly they span
# bones that move apart, and stretched like rubber in the game ("stringy
# tethers ... stretch badly", Andrew). They are found and deleted:
#  - thin: the surface's thickness (a ray in along the normal) under STRAND_THICK;
#  - tubular, not a sheet: from the middle of that thickness, rays across in the
#    surface's plane hit the far wall close by in most directions (a sheet's
#    don't, so the tabard's tatters and the plates stay);
#  - free: some of it STRAND_FREE or more from any thick surface (wires lying
#    on the plate are left alone);
#  - dark: iron and cable colour, not the tabard's red and cream cloth.
# A cable's run is then followed along its thin vertices a few rings either
# way, so no stubs are left. Done on a welded copy; the real mesh (its seams'
# duplicate vertices, Tripo's normals) loses the faces at the same places.
STRAND_THICK = 0.03
STRAND_FREE = 0.05


def remove_strands(obj):
    from mathutils.bvhtree import BVHTree
    from mathutils.kdtree import KDTree
    wb = bmesh.new()
    wb.from_mesh(obj.data)
    bmesh.ops.remove_doubles(wb, verts=wb.verts, dist=1e-6)
    wb.verts.ensure_lookup_table()
    wb.normal_update()
    bvh = BVHTree.FromBMesh(wb)
    thick, tube = {}, set()
    for v in wb.verts:
        n = v.normal
        if n.length < 0.5:
            continue
        h = bvh.ray_cast(v.co - n * 1e-4, -n, 0.1)
        t = h[3] if h[0] is not None else 0.1
        thick[v.index] = t
        if t > STRAND_THICK:
            continue
        m = v.co - n * (t * 0.5)
        a = n.orthogonal().normalized()
        b = n.cross(a)
        hits = 0
        for k in range(8):
            d = a * math.cos(k * math.pi / 4) + b * math.sin(k * math.pi / 4)
            if bvh.ray_cast(m, d, t * 1.5 + 0.006)[0] is not None:
                hits += 1
        if hits >= 5:
            tube.add(v.index)
    comps, seen = [], set()
    for i in tube:
        if i in seen:
            continue
        st, c = [i], []
        seen.add(i)
        while st:
            x = st.pop()
            c.append(x)
            for e in wb.verts[x].link_edges:
                y = e.other_vert(wb.verts[x]).index
                if y in tube and y not in seen:
                    seen.add(y)
                    st.append(y)
        comps.append(c)
    non = [v for v in wb.verts if v.index not in tube]
    kd = KDTree(len(non))
    for v in non:
        kd.insert(v.co, v.index)
    kd.balance()
    img = [n for n in obj.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE" and n.image
           and any(l.to_node.type == "BSDF_PRINCIPLED" for o in n.outputs for l in o.links)][0].image
    W, H = img.size
    px = img.pixels[:]
    uvl = wb.loops.layers.uv["UVMap"]
    vcol = {}
    for f in wb.faces:
        for l in f.loops:
            u = l[uvl].uv
            i = (int(u.y % 1 * H) * W + int(u.x % 1 * W)) * 4
            vcol.setdefault(l.vert.index, []).append((px[i], px[i + 1], px[i + 2]))
    gone = set()
    for c in comps:
        if max(kd.find(wb.verts[i].co)[2] for i in c) <= STRAND_FREE:
            continue
        cs = [x for i in c for x in vcol.get(i, [])]
        r = sum(x[0] for x in cs) / len(cs)
        g = sum(x[1] for x in cs) / len(cs)
        b = sum(x[2] for x in cs) / len(cs)
        if max(r, g, b) < 0.33 and r - g < 0.1:
            gone |= set(c)
    comp_of = {i: k for k, c in enumerate(comps) for i in c}
    front = set(gone)
    for depth in range(6):
        nxt = set()
        for i in front:
            for e in wb.verts[i].link_edges:
                j = e.other_vert(wb.verts[i]).index
                if j not in gone and thick.get(j, 1.0) < STRAND_THICK and (j in tube or depth < 2):
                    nxt.add(j)
        for j in list(nxt):
            if j in comp_of:
                nxt |= set(comps[comp_of[j]])
        gone |= nxt
        front = nxt
        if not front:
            break
    pts = KDTree(len(gone))
    for i in gone:
        pts.insert(wb.verts[i].co, i)
    pts.balance()
    wb.free()
    rb = bmesh.new()
    rb.from_mesh(obj.data)
    hit = {v for v in rb.verts if pts.find(v.co)[2] < 1e-5}
    dele = [f for f in rb.faces if sum(1 for v in f.verts if v in hit) >= 2]
    bmesh.ops.delete(rb, geom=dele, context="FACES")
    bmesh.ops.delete(rb, geom=[v for v in rb.verts if not v.link_faces], context="VERTS")
    rb.to_mesh(obj.data)
    rb.free()
    print("strands: %d cable vertices, %d faces deleted" % (len(gone), len(dele)))


remove_strands(body)

# --- the eyes and the muzzles ----------------------------------------------------------
# The eyes: the brightest red texels on the face, either side of the middle.
bm = bmesh.new()
bm.from_mesh(body.data)
uvsrc = bm.loops.layers.uv["UVMap"]
_col = [n for n in mat.node_tree.nodes if n.type == "TEX_IMAGE" and n.image
        and any(l.to_node.type == "BSDF_PRINCIPLED" for o in n.outputs for l in o.links)][0].image
_W, _H = _col.size
_px = _col.pixels[:]
eyes = {}
for f in bm.faces:
    c = f.calc_center_median()
    if c.z < 0.86 * K or c.z > 0.93 * K or c.y > -0.05 * K or abs(c.x) > 0.06 * K:
        continue
    for l in f.loops:
        uv = l[uvsrc].uv
        i = (int(uv.y % 1 * _H) * _W + int(uv.x % 1 * _W)) * 4
        r, g, b = _px[i], _px[i + 1], _px[i + 2]
        glow = r - 0.5 * (g + b)
        if glow > 0.35 and r > 0.55:
            side = 1 if l.vert.co.x > 0 else -1
            eyes.setdefault(side, []).append((glow, l.vert.co.copy()))
eye_pts = {}
for side, pts in eyes.items():
    pts.sort(key=lambda a: -a[0])
    top = [p for _, p in pts[:12]]
    eye_pts[side] = sum(top, Vector()) / len(top)
print("eyes", {k: tuple(round(x, 3) for x in v) for k, v in eye_pts.items()}, {k: len(v) for k, v in eyes.items()})
# The muzzles: the far end of each gun, the front of the vertices furthest out.
muzzles = {}
for side in (1, -1):
    far = sorted([v.co for v in bm.verts if v.co.x * side > 0.3 * K and 0.3 * K < v.co.z < 0.7 * K], key=lambda q: -abs(q.x))[:20]
    muzzles[side] = sum(far, Vector()) / len(far)
# (fix, 1 Dec: "his guns don't seem to point straight") the barrel's own axis:
# the line through the barrel's vertices (a thin cylinder behind the muzzle),
# refined a few times from the hand-to-muzzle line, which was 6-8 degrees off it
# (the gun sits under and inside the wrist). The muzzle is put on that axis, at
# the barrel's end.
barrels = {}
for side in (1, -1):
    hand = Vector(BONES[("Left" if side > 0 else "Right") + "Hand"][0])
    ax = (muzzles[side] - hand).normalized()
    tip = muzzles[side]
    for _ in range(4):
        pts = []
        for v in bm.verts:
            r = v.co - tip
            t_ = r.dot(ax)
            if -0.4 < t_ < 0.03 and (r - ax * t_).length < 0.045:
                pts.append(v.co.copy())
        c = sum(pts, Vector()) / len(pts)
        # the principal axis (power iteration on the covariance)
        cov = [[0.0] * 3 for _ in range(3)]
        for p_ in pts:
            dlt = p_ - c
            for i in range(3):
                for j in range(3):
                    cov[i][j] += dlt[i] * dlt[j]
        a = ax.copy()
        for _ in range(30):
            a = Vector([sum(cov[i][j] * a[j] for j in range(3)) for i in range(3)]).normalized()
        if a.dot(ax) < 0:
            a = -a
        ax = a
        tip = c + ax * max((p_ - c).dot(ax) for p_ in pts)
    barrels[side] = ax
    muzzles[side] = tip
print("muzzles", {k: tuple(round(x, 3) for x in v) for k, v in muzzles.items()}, "barrels", {k: tuple(round(x, 3) for x in v) for k, v in barrels.items()})
bm.free()

# Decimation (23 Nov 2026): OFF. At 0.5 the edge collapses crossed the UV
# seams and islands (the weld before it had fused their vertices), and the
# maps came out smeared in triangular streaks across the belt, pouches and
# buttons - "stretched", nothing like Tripo's preview. The model stays at
# Tripo's 47k triangles; a lower level of detail for distance is M12's job.
# DEC_RATIO=<0..1> in the environment brings it back for an experiment.
DEC_RATIO = float(os.environ.get("DEC_RATIO", "1.0"))
if DEC_RATIO < 0.999:
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
    bm.to_mesh(body.data)
    bm.free()
    dec = body.modifiers.new("dec", "DECIMATE")
    dec.ratio = DEC_RATIO
    bpy.ops.object.modifier_apply(modifier="dec")
    print("triangles after decimate:", len(body.data.polygons))
    # Tripo's custom normals do not survive decimation (they come out faceted, a
    # flat patch to each triangle on the mask): drop them, shade smooth, sharp only
    # at real creases.
    bpy.ops.mesh.customdata_custom_splitnormals_clear()
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(60))
else:
    # the seams' duplicate vertices are kept (the cuts below weld what they
    # need themselves); Tripo's own normals too: it is what its preview shows
    print("triangles (no decimation):", len(body.data.polygons))

# --- cut cleanly at every severable joint ---------------------------------------
bm = bmesh.new()
bm.from_mesh(body.data)
for seg in SEVERABLE:
    point, normal = cut_of(seg)
    par = parent_of(seg)
    geom = []
    for f in bm.faces:
        c = f.calc_center_median()
        if abs((c - point).dot(normal)) > 0.06:
            continue
        a = seg_of(c)
        # only faces of this limb (or its parent right at the joint)
        if a in (seg, par) or (seg.endswith("UpperLeg") and a in (seg, "Pelvis")):
            if seg != "Head" and seg[:4] != ("Left" if c.x > 0 else "Righ"):
                continue
            geom.append(f)
    if not geom:
        continue
    verts = {v for f in geom for v in f.verts}
    edges = {e for f in geom for e in f.edges}
    bmesh.ops.bisect_plane(bm, geom=list(verts) + list(edges) + geom, plane_co=point, plane_no=normal, dist=0.0001)

# label every face, find each cut's rim
seg_layer = bm.loops.layers.uv.new("SegmentID")
uv = bm.loops.layers.uv["UVMap"]
face_seg = {}
for f in bm.faces:
    face_seg[f] = seg_of(f.calc_center_median())


# (overhaul, 1 Dec) islands: a patch of one segment cut off from the rest of it
# and set in another (the inner half of a drum nearest the hip, a bit of the
# upper arm's back plate nearest the chest) goes to the segment round it. Left
# as it was, it was skinned to a bone it is not joined to and tore away from
# its neighbours as soon as he moved (the drum's band stretched to the hip),
# and its rim set the elbow's stump cap far too wide. Faces are neighbours
# across shared edges, welded by position (the seams' duplicates).
def clean_islands(faces, label, passes=4):
    key = lambda co: (round(co.x, 5), round(co.y, 5), round(co.z, 5))
    by_edge = {}
    for f in faces:
        for e in f.edges:
            k = tuple(sorted((key(e.verts[0].co), key(e.verts[1].co))))
            by_edge.setdefault(k, []).append(f)
    nbrs = {f: set() for f in faces}
    for fs in by_edge.values():
        for a in fs:
            for b in fs:
                if a is not b:
                    nbrs[a].add(b)
    moved = 0
    for _ in range(passes):
        changed = 0
        comps = {}
        seen = set()
        for f in faces:
            if f in seen:
                continue
            st, c = [f], []
            seen.add(f)
            while st:
                x = st.pop()
                c.append(x)
                for y in nbrs[x]:
                    if y not in seen and label[y] == label[f]:
                        seen.add(y)
                        st.append(y)
            comps.setdefault(label[f], []).append(c)
        for s, cs in comps.items():
            cs.sort(key=len, reverse=True)
            for c in cs[1:]:
                around = {}
                cset = set(c)
                for x in c:
                    for y in nbrs[x]:
                        if y not in cset:
                            around[label[y]] = around.get(label[y], 0) + 1
                if not around:
                    continue
                to = max(around, key=around.get)
                if to != s:
                    for x in c:
                        label[x] = to
                    changed += len(c)
        moved += changed
        if not changed:
            break
    return moved


print("islands: %d faces moved to the segment round them" % clean_islands(list(bm.faces), face_seg))


# --- (overhaul, 1 Dec) detachable parts ---------------------------------------------------
# Plates, the helmet, the grille, a pipe: pieces that are shot off him and fall to
# the ground, leaving what was under them (a recess of dark iron framework, which
# the game dresses with gears). Tripo fused everything into one mesh, so each is
# picked out by where it is (Blender axes: +X his left, -Y forward, +Z up, at
# HEIGHT). Each is rigid on one bone. In the game a part is hidden by the body
# shader (part_mask) and its recess shown; a copy of its faces, thickened, is
# the debris (eisenkasper_parts.glb).
# The part is coded into SegmentID's v, beside the segment's u: plate k at
# 0.5 + (k + 1) * PART_STEP, its recess at 0.5 + (k + 17) * PART_STEP (a stump
# cap is 0.25: further than 0.1 from 0.5).
PART_STEP = 0.003
HEAD_C = Vector((0.0, -0.09, 1.86))


def _r_head(c):
    return math.hypot(c.x - HEAD_C.x, c.y - HEAD_C.y)


PARTS = [
    # name, bone, segment, picked if, recess depth (m), toward (an axis: two points)
    ("helmet", "Head", "Head", lambda c, n: c.z > 1.885 or (c.z > 1.77 and _r_head(c) > 0.135 and not (c.y < -0.16 and c.z < 1.87 and abs(c.x) < 0.12)), 0.0, None),       # under it: an iron cranium (the game's)
    ("grille", "Head", "Head", lambda c, n: abs(c.x) < 0.08 and c.y < -0.15 and 1.64 < c.z < 1.83, 0.025, (HEAD_C + Vector((0, 0, -0.15)), HEAD_C)),
    ("shoulder_l", "LeftShoulder", "Torso", lambda c, n: c.x > 0.2 and 1.50 < c.z < 1.78 and -0.17 < c.y < 0.17 and n.z > -0.3, 0.03, None),
    ("shoulder_r", "RightShoulder", "Torso", lambda c, n: c.x < -0.2 and 1.50 < c.z < 1.78 and -0.17 < c.y < 0.17 and n.z > -0.3, 0.03, None),
    ("chest_plate", "Chest", "Torso", lambda c, n: -0.12 < c.x < 0.16 and 1.28 < c.z < 1.50 and c.y < -0.06 and n.y < -0.2, 0.03, None),
    ("back_wheel", "Chest", "Torso", lambda c, n: abs(c.x) < 0.14 and 1.25 < c.z < 1.50 and c.y > 0.12 and n.y > 0.1, 0.03, None),
    ("boiler_pipe", "Chest", "Torso", lambda c, n: c.y > 0.25 and c.z > 1.6, 0.0, None),
    ("knee_r", "RightLowerLeg", "RightLowerLeg", lambda c, n: -0.37 < c.x < -0.15 and 0.54 < c.z < 0.73 and c.y < 0.06, 0.025, None),
    ("knee_l", "LeftLowerLeg", "LeftLowerLeg", lambda c, n: 0.15 < c.x < 0.37 and 0.54 < c.z < 0.75 and c.y < 0.06, 0.025, None),
    ("shin_l", "LeftLowerLeg", "LeftLowerLeg", lambda c, n: 0.2 < c.x < 0.43 and 0.2 < c.z < 0.44, 0.025, None),
    ("thigh_r", "RightUpperLeg", "RightUpperLeg", lambda c, n: -0.27 < c.x < -0.1 and 0.86 < c.z < 1.05 and c.y < -0.02 and n.y < 0.0, 0.025, None),
    ("thigh_l", "LeftUpperLeg", "LeftUpperLeg", lambda c, n: 0.1 < c.x < 0.3 and 0.84 < c.z < 1.08 and c.y < 0.0 and n.y < 0.1, 0.025, None),
]
ONLY_PARTS = os.environ.get("EK_PARTS", "")
face_part = {}
for k, (name, bone, seg, pick, depth, toward) in enumerate(PARTS):
    if ONLY_PARTS and name not in ONLY_PARTS.split(","):
        continue
    chosen = [f for f in bm.faces if f not in face_part and pick(f.calc_center_median(), f.normal)]
    for f in chosen:
        face_part[f] = k
        face_seg[f] = seg
    print("part %-12s %5d faces" % (name, len(chosen)))
for f in bm.faces:
    k = face_part.get(f, -1)
    for l in f.loops:
        l[seg_layer].uv = ((SEG[face_seg[f]] + 0.5) / 16.0, 0.5 + (k + 1) * PART_STEP if k >= 0 else 0.5)
# each vertex's segment: its faces' (most of them); the weights follow it
bm.verts.index_update()
vert_seg = {}
for v in bm.verts:
    cnt = {}
    for f in v.link_faces:
        cnt[face_seg[f]] = cnt.get(face_seg[f], 0) + 1
    if cnt:
        vert_seg[v.index] = max(cnt, key=cnt.get)
rims = {}
for seg in SEVERABLE:
    point, normal = cut_of(seg)
    par = parent_of(seg)
    pts = []
    for e in bm.edges:
        segs = {face_seg[f] for f in e.link_faces}
        if seg in segs and len(segs) > 1:
            pts += [v.co.copy() for v in e.verts]
    if len(pts) < 6:
        # cut found nothing to share (e.g. a gap): take the child's verts nearest the plane
        near = [v.co.copy() for f in bm.faces if face_seg[f] == seg for v in f.verts if abs((v.co - point).dot(normal)) < 0.02]
        pts = near
    rims[seg] = pts
    print("cut %-14s rim points %d" % (seg, len(pts)))

# --- stump caps --------------------------------------------------------------------
gore_i = len(body.data.materials)
body.data.materials.append(bpy.data.materials.new("Gore"))
core_i = len(body.data.materials)
body.data.materials.append(bpy.data.materials.new("BoneCore"))
for name, col, metal, rough in [("Gore", (0.087, 0.0002, 0.0002, 1), 0.0, 0.3), ("BoneCore", (0.61, 0.52, 0.35, 1), 0.0, 0.5)]:
    m = body.data.materials[name]
    m.diffuse_color = col
    m.use_nodes = True
    bsdf = [n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"][0]
    bsdf.inputs["Base Color"].default_value = col
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Roughness"].default_value = rough


def cap_disc(seg: str):
    """12 points round the cut's cross-section, its centre and normal."""
    point, normal = cut_of(seg)
    pts = rims[seg]
    c = sum(pts, Vector()) / len(pts)
    c -= normal * (c - point).dot(normal)          # onto the cut plane
    u = normal.orthogonal().normalized()
    w = normal.cross(u).normalized()
    ring = []
    for k in range(12):
        a = math.tau * k / 12
        d = u * math.cos(a) + w * math.sin(a)
        reach = max([(p - c).dot(d) for p in pts] + [0.01])
        ring.append(c + d * reach * 0.97)
    return c, normal, ring


caps = {s: cap_disc(s) for s in SEVERABLE}


def add_fan(target_bm, centre, ring, facing: Vector, material: int, label: int, flag: float, uvl, segl):
    """A fan of triangles, wound to face `facing`."""
    cv = target_bm.verts.new(centre)
    rv = [target_bm.verts.new(p) for p in ring]
    out = []
    for k in range(len(rv)):
        tri = [cv, rv[k], rv[(k + 1) % len(rv)]]
        n = (tri[1].co - tri[0].co).cross(tri[2].co - tri[0].co)
        if n.dot(facing) < 0:
            tri = [tri[0], tri[2], tri[1]]
        f = target_bm.faces.new(tri)
        f.material_index = material
        for l in f.loops:
            if uvl is not None:
                l[uvl].uv = (0.5, 0.5)
            if segl is not None:
                l[segl].uv = ((label + 0.5) / 16.0, flag)
        out.append(f)
    return cv, rv


def add_cap(target_bm, seg: str, facing_child: bool, uvl, segl, label_seg: str, flag: float):
    c, n, ring = caps[seg]
    facing = n if facing_child else -n
    add_fan(target_bm, c + facing * 0.0015, [p + facing * 0.0015 for p in ring], facing, gore_i, SEG[label_seg], flag, uvl, segl)
    r = sum((p - c).length for p in ring) / len(ring)
    core = [c + (p - c).normalized() * r * 0.24 + facing * 0.003 for p in ring]
    add_fan(target_bm, c + facing * 0.003, core, facing, core_i, SEG[label_seg], flag, uvl, segl)


# body: a cap at each joint on the parent's side, labelled with the child
cap_verts = []
for seg in SEVERABLE:
    before = len(bm.verts)
    add_cap(bm, seg, True, uv, seg_layer, seg, 0.25)
    bm.verts.ensure_lookup_table()
    cap_verts.append((seg, list(range(before, len(bm.verts)))))


# --- the parts' recesses and debris -------------------------------------------------------
def _toward(p, bone, toward):
    """Where `p` is pushed in to: the nearest point of the bone (or the given axis)."""
    if toward is not None:
        a, b = toward
    else:
        a, b = Vector(BONES[bone][0]), Vector(BONES[bone][1])
    ab = b - a
    t = 0.0 if ab.length_squared < 1e-9 else max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
    return a + ab * t


part_bone_verts = {}        # vertex index -> bone (the plates' and the recesses' own)
part_info = []
debris_bms = {}
for k, (name, bone, seg, pick, depth, toward) in enumerate(PARTS):
    faces = [f for f in bm.faces if face_part.get(f, -1) == k]
    if not faces:
        continue
    for f in faces:
        for v in f.verts:
            part_bone_verts[v] = bone
    # the debris: a copy of the plate, thickened inward
    dbm = bmesh.new()
    duv = dbm.loops.layers.uv.new("UVMap")
    vm = {}
    for f in faces:
        vs = []
        for v in f.verts:
            if v not in vm:
                vm[v] = dbm.verts.new(v.co)
            vs.append(vm[v])
        try:
            nf = dbm.faces.new(vs)
        except ValueError:
            continue
        nf.smooth = f.smooth
        for l, sl in zip(nf.loops, f.loops):
            l[duv].uv = sl[uv].uv
    cen = sum((v.co for v in vm), Vector()) / len(vm)
    area = sum(f.calc_area() for f in faces)
    nrm = sum((f.normal * f.calc_area() for f in faces), Vector())
    nrm = nrm.normalized() if nrm.length > 1e-6 else Vector((0, -1, 0))
    debris_bms[name] = (dbm, cen)
    lo_ = Vector((min(v.co.x for v in vm), min(v.co.y for v in vm), min(v.co.z for v in vm)))
    hi_ = Vector((max(v.co.x for v in vm), max(v.co.y for v in vm), max(v.co.z for v in vm)))
    part_info.append({"name": name, "id": k, "bone": bone, "segment": seg, "centre": cen.copy(), "size": hi_ - lo_,
                      "area": area, "normal": nrm, "depth": depth})
    if depth <= 0.0:
        continue                                   # nothing under it (a pipe stands proud)
    # the recess: the plate's copy, pushed in, joined to where its rim was by walls
    dup = bmesh.ops.duplicate(bm, geom=faces)
    dfaces = [g for g in dup["geom"] if isinstance(g, bmesh.types.BMFace)]
    ex = bmesh.ops.extrude_face_region(bm, geom=dfaces, use_keep_orig=False)
    new_verts = [g for g in ex["geom"] if isinstance(g, bmesh.types.BMVert)]
    new_faces = [g for g in ex["geom"] if isinstance(g, bmesh.types.BMFace)]
    # the copy it was extruded from must go (left, it lay on the plate, coincident,
    # facing in: the plate rendered black)
    left = [f for f in dfaces if f.is_valid]
    if left:
        bmesh.ops.delete(bm, geom=left, context="FACES")
    for v in new_verts:
        to = _toward(v.co, bone, toward) - v.co
        d = min(depth, to.length * 0.55)
        if to.length > 1e-6:
            v.co += to.normalized() * d
    # every face touching the recess's vertices (the floor and the walls)
    rec = set(new_faces)
    for v in new_verts:
        rec |= set(v.link_faces)
    for f in rec:
        for l in f.loops:
            l[seg_layer].uv = ((SEG[seg] + 0.5) / 16.0, 0.5 + (k + 17) * PART_STEP)
        for v in f.verts:
            part_bone_verts[v] = bone
    print("recess %-12s %d faces" % (name, len(rec)))
bm.verts.index_update()
part_bone_idx = {v.index: b for v, b in part_bone_verts.items() if v.is_valid}
bm.to_mesh(body.data)
bm.free()

# --- the rig: the WitzSoldat's armature, its joints moved to this body --------------------
with bpy.data.libraries.load(WITZ, link=False) as (src, dst):
    dst.objects = ["WitzRig"]
rig = dst.objects[0]
rig.name = "WitzRig"
rig.data.name = "WitzRig"
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
for eb in rig.data.edit_bones:
    if eb.name in BONES:
        roll = eb.roll
        eb.head = Vector(BONES[eb.name][0])
        eb.tail = Vector(BONES[eb.name][1])
        eb.roll = roll
bpy.ops.object.mode_set(mode="OBJECT")

# --- weights -----------------------------------------------------------------------
me = body.data
groups = {b.name: body.vertex_groups.new(name=b.name) for b in rig.data.bones}
cap_parent = {}
for seg, idx in cap_verts:
    par = SEGMENT_BONE.get(parent_of(seg), parent_of(seg))
    bone = {"Torso": "Chest", "Pelvis": "Hips"}.get(parent_of(seg), par)
    for i in idx:
        cap_parent[i] = bone
for v in me.vertices:
    if v.index in cap_parent:
        groups[cap_parent[v.index]].add([v.index], 1.0, "REPLACE")
        continue
    if v.index in part_bone_idx:
        groups[part_bone_idx[v.index]].add([v.index], 1.0, "REPLACE")
        continue
    for b, w in weights_for(v.co, vert_seg.get(v.index)).items():
        if w > 0.001:
            groups[b].add([v.index], w, "REPLACE")
body.parent = rig
mod = body.modifiers.new("Armature", "ARMATURE")
mod.object = rig

# --- rest positions in Godot axes, normalised -------------------------------------------
gd = [Vector((v.co.x, v.co.z, -v.co.y)) for v in me.vertices]
lo = Vector((min(p.x for p in gd), min(p.y for p in gd), min(p.z for p in gd)))
hi = Vector((max(p.x for p in gd), max(p.y for p in gd), max(p.z for p in gd)))
lo -= Vector((0.005, 0.005, 0.005))
size = hi - lo + Vector((0.01, 0.01, 0.01))
rest = me.color_attributes.new("RestPos", "FLOAT_COLOR", "POINT")
for i, p in enumerate(gd):
    q = p - lo
    rest.data[i].color = (q.x / size.x, q.y / size.y, q.z / size.z, 1.0)
me.color_attributes.active_color = rest
me.uv_layers.active = me.uv_layers["UVMap"]
me.uv_layers["UVMap"].active_render = True

# --- gibs: one object per segment, origin at its bone's head, caps at both ends -----------
gib_objs = []
src_bm = bmesh.new()
src_bm.from_mesh(me)
src_seg = src_bm.loops.layers.uv["SegmentID"]
for seg in SEGMENTS:
    bone = rig.data.bones[SEGMENT_BONE.get(seg, seg)]
    origin = bone.head_local.copy()
    gbm = bmesh.new()
    guv = gbm.loops.layers.uv.new("UVMap")
    gib_extra = []
    vmap = {}
    for f in src_bm.faces:
        u0 = f.loops[0][src_seg].uv
        if abs(u0.y - 0.5) > 0.1 or int(u0.x * 16) != SEG[seg]:
            continue
        vs = []
        for v in f.verts:
            if v.index not in vmap:
                vmap[v.index] = gbm.verts.new(v.co - origin)
            vs.append(vmap[v.index])
        try:
            nf = gbm.faces.new(vs)
        except ValueError:
            continue
        nf.material_index = f.material_index
        # a part's plate or recess: a material of its own on the gib, so the game
        # can show the gib as the body was (the plate gone, the recess showing)
        kk = int(round(abs(u0.y - 0.5) / PART_STEP))
        if kk >= 1:
            pname = ("Part_%d" % (kk - 1)) if kk < 17 else ("Under_%d" % (kk - 17))
            if pname not in gib_extra:
                gib_extra.append(pname)
            nf.material_index = len(me.materials) + gib_extra.index(pname)
        nf.smooth = f.smooth
        for l, sl in zip(nf.loops, f.loops):
            l[guv].uv = sl[src_bm.loops.layers.uv["UVMap"]].uv
    # its own cut (facing back toward where it joined), and every cut to its children
    for other in SEVERABLE:
        if other == seg:
            c, n, ring = caps[other]
            add_fan(gbm, c - origin - n * 0.0015, [p - origin - n * 0.0015 for p in ring], -n, gore_i, 0, 0.5, guv, None)
            r = sum((p - c).length for p in ring) / len(ring)
            add_fan(gbm, c - origin - n * 0.003, [c - origin + (p - c).normalized() * r * 0.24 - n * 0.003 for p in ring], -n, core_i, 0, 0.5, guv, None)
        elif parent_of(other) == seg:
            c, n, ring = caps[other]
            add_fan(gbm, c - origin + n * 0.0015, [p - origin + n * 0.0015 for p in ring], n, gore_i, 0, 0.5, guv, None)
            r = sum((p - c).length for p in ring) / len(ring)
            add_fan(gbm, c - origin + n * 0.003, [c - origin + (p - c).normalized() * r * 0.24 + n * 0.003 for p in ring], n, core_i, 0, 0.5, guv, None)
    gme = bpy.data.meshes.new("Gib_" + seg)
    gbm.to_mesh(gme)
    gbm.free()
    for m in me.materials:
        gme.materials.append(m)
    for pname in gib_extra:
        gme.materials.append(bpy.data.materials.get(pname) or bpy.data.materials.new(pname))
    go = bpy.data.objects.new("Gib_" + seg, gme)
    go.location = origin
    bpy.context.scene.collection.objects.link(go)
    gib_objs.append(go)
    print("gib %-14s faces %d" % (seg, len(gme.polygons)))
src_bm.free()

# --- the parts' debris: one object each, origin at its centre, thickened -------------------
part_objs = []
for name, (dbm, cen) in debris_bms.items():
    for v in dbm.verts:
        v.co -= cen
    dme = bpy.data.meshes.new("Part_" + name)
    dbm.to_mesh(dme)
    dbm.free()
    dme.materials.append(me.materials[0])
    do = bpy.data.objects.new("Part_" + name, dme)
    do.location = cen
    bpy.context.scene.collection.objects.link(do)
    sol = do.modifiers.new("solid", "SOLIDIFY")
    sol.thickness = 0.012
    sol.offset = -1.0
    part_objs.append(do)


# --- export ------------------------------------------------------------------------------
def export(objs, path, images="JPEG", apply=False):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                              export_skins=True, export_animations=False, export_vertex_color="ACTIVE",
                              export_apply=apply, export_image_format=images, export_jpeg_quality=95)


# The body carries the model's three 4K maps; the gibs carry none and are given
# the body's material in the game, so the maps are stored once.
export([rig, body], OUT + "/" + OUTNAME + ".glb")
export(gib_objs, OUT + "/" + OUTNAME + "_gibs.glb", "NONE")
if part_objs:
    export(part_objs, OUT + "/" + OUTNAME + "_parts.glb", "NONE", apply=True)


def gd(v):
    return [v.x, v.z, -v.y]


json.dump({
    "segments": SEGMENTS,
    "rest_bbox_min": [lo.x, lo.y, lo.z],
    "rest_bbox_size": [size.x, size.y, size.z],
    "eyes": [gd(eye_pts[s]) for s in (1, -1) if s in eye_pts],
    "muzzles": {"Left": gd(muzzles[1]), "Right": gd(muzzles[-1])},
    "barrels": {"Left": gd(barrels[1]), "Right": gd(barrels[-1])},
    "parts": [{"name": p["name"], "id": p["id"], "bone": p["bone"], "segment": p["segment"], "centre": gd(p["centre"]),
               "size": [p["size"].x, p["size"].z, p["size"].y], "area": round(p["area"], 4), "normal": gd(p["normal"]),
               "recess": p["depth"] > 0.0} for p in part_info],
    "part_step": PART_STEP,
    "note": "Godot axes. Same skeleton names and segment ids as the clown. Built by tools/build_eisenkasper.py.",
}, open(OUT + "/" + OUTNAME + ".json", "w"), indent=1)
bpy.ops.wm.save_as_mainfile(filepath=OUT + "/" + OUTNAME + ".blend")
print("done")
