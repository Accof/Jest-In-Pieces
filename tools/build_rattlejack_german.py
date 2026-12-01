"""Build the Rattlejack's game body from his German Tripo model (1 Dec 2026).

Andrew: "replace the machine gunner rattle jack with this model. He's a german
theme. having a random british soldier was strange. He should behave exactly the
same as current rattle jack. Just the model should change."

Run with Blender's Python (`pip install bpy`, or blender --background --python):
    python3 tools/build_rattlejack_german.py <tripo.glb> <witzsoldat.blend> <out dir>

Writes into <out dir>:
  rattlejack.glb          skinned body on the WitzSoldat's skeleton, with the
                          model's own PBR maps (colour, metal/roughness, normal)
  rattlejack_gibs.glb     one mesh per dismemberment segment (Gib_<Segment>);
                          no images: the game gives them the body's material
  rattlejack_helmet.glb   the Stahlhelm on its own, origin at its centre (no
                          images either: it takes the body's material too)
  rattlejack.json         segments, rest box, helmet centre and size (Godot axes)
  rattlejack.blend        the working file, for hand fixes

Adapted from tools/build_witzsoldat_dark.py (same method: the helmet cut off by
its metal map, a cropped scalp under it, the joints moved to this model's),
with this model's joints, measured from its T-pose at the old Rattlejack's 1.91 m:
a stocky man in a long greatcoat to the shins, the arms sloping down ~8 degrees,
a painted clown face under a Stahlhelm. The old British model's build is
tools/build_rattlejack.py.

Same conventions as the clown and the WitzSoldat (see clown_segments.json):
- Segments: 15 ids in the second UV map "SegmentID" (u = (id + 0.5) / 16,
  v = 0.5, or 0.25 for a stump cap).
- Rest pose: each vertex's rest position in Godot axes, normalised to the
  rest box, in the colour attribute "RestPos".
- Stumps: the mesh is cut cleanly at every severable joint and each cut gets
  a cap ("Gore" material) with a bone core ("BoneCore"), labelled with the
  child segment so the shader shows it only once that part is gone.
- Weights: at most two bones a vertex, blended across each joint.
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
HEIGHT = 1.91          # the old Rattlejack's, to the top of the helmet
OUTNAME = "rattlejack"

SEGMENTS = ["Pelvis", "Torso", "Head", "LeftUpperArm", "LeftLowerArm", "LeftHand", "LeftUpperLeg", "LeftLowerLeg",
            "LeftFoot", "RightUpperArm", "RightLowerArm", "RightHand", "RightUpperLeg", "RightLowerLeg", "RightFoot"]
SEG = {n: i for i, n in enumerate(SEGMENTS)}
SEGMENT_BONE = {"Pelvis": "Hips", "Torso": "Spine", "Head": "Neck"}

# --- joints (Blender axes: +X the model's left, -Y forward, +Z up), metres ----
# measured from the T-pose at 1.91 m: the chin and collar top at 1.645, the
# armpit 1.33, the sleeve's cuff at x 0.69 (the glove to 0.88), the arm's middle
# falling from 1.44 at the shoulder to 1.36 at the wrist, a little forward;
# the greatcoat's hem at 0.36, puttees above the boots, the boot tops at 0.26
NECK_CUT = 1.645       # head comes off here (under the chin, at the collar's top)
WAIST = 1.08           # pelvis / torso (the WitzSoldat's)
SHOULDER_X = 0.30      # arm comes off here
ELBOW_X = 0.50
WRIST_X = 0.69
ARM_Z = 1.45
ARM_Y = -0.01          # the sleeves come out level with the middle of the chest
CROTCH = 0.80          # legs come off here (the coat below it goes with the thighs)
KNEE_Z = 0.48
ANKLE_Z = 0.11
ARM_MIN_Z = 1.32       # below this nothing is arm, near the body
ARM_LOW_Z = 1.15       # ...but out past the hip pouches (|x| > 0.36) the arm hangs lower


def arm_zone(ax: float, z: float) -> bool:
    """Up at the arm's height: the sleeve slopes down to 1.28 at the glove, below
    the armpit's 1.32 (those verts left on the chest stretched into spikes)."""
    return z > ARM_MIN_Z or (ax > 0.36 and z > ARM_LOW_Z)

BONES = {
    "Hips": ((0, 0.0, 0.97), (0, 0.0, WAIST)),
    "Spine": ((0, 0.0, WAIST), (0, 0.0, 1.28)),
    "Chest": ((0, 0.0, 1.28), (0, 0.0, 1.55)),
    "Neck": ((0, 0.0, 1.55), (0, -0.005, NECK_CUT)),
    "Head": ((0, -0.005, NECK_CUT), (0, -0.01, 1.86)),
    "LeftShoulder": ((0.05, 0.0, 1.49), (SHOULDER_X, ARM_Y, ARM_Z)),
    "LeftUpperArm": ((SHOULDER_X, ARM_Y, ARM_Z), (ELBOW_X, ARM_Y - 0.01, 1.415)),
    "LeftLowerArm": ((ELBOW_X, ARM_Y - 0.01, 1.415), (WRIST_X, -0.04, 1.375)),
    "LeftHand": ((WRIST_X, -0.04, 1.375), (0.86, -0.06, 1.33)),
    "LeftUpperLeg": ((0.11, 0.0, 0.95), (0.15, 0.0, KNEE_Z)),
    "LeftLowerLeg": ((0.15, 0.0, KNEE_Z), (0.17, 0.01, ANKLE_Z)),
    "LeftFoot": ((0.17, 0.01, ANKLE_Z), (0.175, -0.12, 0.03)),
    "LeftToes": ((0.175, -0.12, 0.03), (0.175, -0.2, 0.03)),
}
for name in list(BONES):
    if name.startswith("Left"):
        h, t = BONES[name]
        BONES["Right" + name[4:]] = ((-h[0], h[1], h[2]), (-t[0], t[1], t[2]))

PARENT_SEG = {"UpperArm": "Torso", "LowerArm": "UpperArm", "Hand": "LowerArm",
              "UpperLeg": "Pelvis", "LowerLeg": "UpperLeg", "Foot": "LowerLeg", "Head": "Torso"}


def seg_of(p: Vector) -> str:
    side = "Left" if p.x > 0 else "Right"
    ax = abs(p.x)
    if p.z >= NECK_CUT and ax < 0.2:
        return "Head"
    if ax >= SHOULDER_X and arm_zone(ax, p.z):
        if ax < ELBOW_X:
            return side + "UpperArm"
        if ax < WRIST_X:
            return side + "LowerArm"
        return side + "Hand"
    if p.z < CROTCH:
        if p.z >= KNEE_Z:
            return side + "UpperLeg"
        if p.z >= ANKLE_Z:
            return side + "LowerLeg"
        return side + "Foot"
    return "Torso" if p.z >= WAIST else "Pelvis"


def parent_of(seg: str) -> str:
    if seg == "Head":
        return "Torso"
    side = "Left" if seg.startswith("Left") else "Right"
    base = seg[len(side):]
    par = PARENT_SEG[base]
    return par if par in ("Torso", "Pelvis") else side + par


# the cut that separates each severable segment from its parent: point, normal (toward the child)
def cut_of(seg: str):
    if seg == "Head":
        return Vector((0, 0, NECK_CUT)), Vector((0, 0, 1))
    s = 1.0 if seg.startswith("Left") else -1.0
    base = seg[4:] if seg.startswith("Left") else seg[5:]
    return {
        "UpperArm": (Vector((s * SHOULDER_X, 0, 0)), Vector((s, 0, 0))),
        "LowerArm": (Vector((s * ELBOW_X, 0, 0)), Vector((s, 0, 0))),
        "Hand": (Vector((s * WRIST_X, 0, 0)), Vector((s, 0, 0))),
        "UpperLeg": (Vector((0, 0, CROTCH)), Vector((0, 0, -1))),
        "LowerLeg": (Vector((0, 0, KNEE_Z)), Vector((0, 0, -1))),
        "Foot": (Vector((0, 0, ANKLE_Z)), Vector((0, 0, -1))),
    }[base]


SEVERABLE = [s for s in SEGMENTS if s not in ("Pelvis", "Torso")]


# --- weights: two bones at most, blended across each joint --------------------------
def smooth(a: float, b: float, x: float) -> float:
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def chain_weight(x: float, joints: list, bones: list, blend: float) -> dict:
    """bones[i] covers x between joints[i-1] and joints[i] (joints ascending)."""
    for i, j in enumerate(joints):
        if x < j - blend:
            return {bones[i]: 1.0}
        if x < j + blend:
            w = smooth(j - blend, j + blend, x)
            return {bones[i]: 1.0 - w, bones[i + 1]: w}
    return {bones[-1]: 1.0}


def weights_for(p: Vector) -> dict:
    side = "Left" if p.x > 0 else "Right"
    ax = abs(p.x)
    if arm_zone(ax, p.z) and ax > 0.14 and p.z < NECK_CUT - 0.02:
        return chain_weight(ax, [0.17, SHOULDER_X, ELBOW_X, WRIST_X],
                            ["Chest", side + "Shoulder", side + "UpperArm", side + "LowerArm", side + "Hand"], 0.03)
    if p.z < CROTCH:
        # down the leg (z falling): foot, shin, thigh
        return chain_weight(p.z, [ANKLE_Z, KNEE_Z], [side + "Foot", side + "LowerLeg", side + "UpperLeg"], 0.035)
    if p.z < 0.9 and ax > 0.03:
        # breeches between the crotch and the belt follow the thigh more the lower they are
        w = smooth(0.9, CROTCH, p.z)
        return {"Hips": 1.0 - w, side + "UpperLeg": w} if w > 0.001 else {"Hips": 1.0}
    return chain_weight(p.z, [WAIST, 1.26, BONES["Chest"][1][2], NECK_CUT], ["Hips", "Spine", "Chest", "Neck", "Head"], 0.035)


# --- build ---------------------------------------------------------------------------
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
meshes = sorted([o for o in bpy.data.objects if o.type == "MESH"], key=lambda o: -len(o.data.vertices))
body = meshes[0]
for o in meshes[1:]:                   # Tripo slivers
    bpy.data.objects.remove(o)
body.name = "Rattlejack"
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

# --- the helmet off the head ----------------------------------------------------------
from mathutils.bvhtree import BVHTree
bm = bmesh.new()
bm.from_mesh(body.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
bm.faces.ensure_lookup_table()
tree = BVHTree.FromBMesh(bm)
crown = [v.co for v in bm.verts if v.co.z > HEIGHT - 0.03]
axis = sum(crown, Vector()) / len(crown)
# The Stahlhelm is the only metal above the collar: its metal/roughness map
# (B, metallic) is high over the whole shell, rim and skirt, and low on the mask
# (canvas, rubber, the brass filter is dull). So the helmet is the big metal piece
# above the mask's chin, plus any small non-metal patches it encloses (dirt, rust).
uvsrc = bm.loops.layers.uv["UVMap"]
_mr = [n for n in mat.node_tree.nodes if n.type == "TEX_IMAGE" and n.image
       and any(l.to_node.type == "SEPARATE_COLOR" for o in n.outputs for l in o.links)][0].image
_W, _H = _mr.size
_px = _mr.pixels[:]


def metal_of(f):
    uv = sum((l[uvsrc].uv for l in f.loops), Vector((0, 0))) / len(f.loops)
    i = (int(uv.y % 1 * _H) * _W + int(uv.x % 1 * _W)) * 4
    return _px[i + 2]


cand = set()
for f in bm.faces:
    c = f.calc_center_median()
    if c.z < 1.655 or abs(c.x) > 0.25:
        continue
    # but the gas mask's eyepieces have steel rims, and Tripo textured the
    # brow above them like the helmet. Under the front of the brim, only the
    # brim itself is helmet: a thin shell (a ray in through it comes out the
    # other side within 3 cm), where the face is solid head behind.
    if metal_of(f) <= 0.45:
        continue
    if c.y < -0.04 and abs(c.x) < 0.14 and c.z < 1.81:
        hit = tree.ray_cast(c - f.normal * 0.001, -f.normal, 0.2)
        if hit[3] is None or hit[3] > 0.03:
            continue
    cand.add(f.index)


def components(sel):
    seen, out = set(), []
    for i in sel:
        if i in seen:
            continue
        comp, stack = {i}, [i]
        seen.add(i)
        while stack:
            f = bm.faces[stack.pop()]
            for e in f.edges:
                for g in e.link_faces:
                    if g.index in sel and g.index not in seen:
                        seen.add(g.index)
                        comp.add(g.index)
                        stack.append(g.index)
        out.append(comp)
    return out


comps = sorted(components(cand), key=len, reverse=True)
best = set(comps[0])
for comp in comps[1:]:
    if len(comp) >= 40:          # rivets and the like, if they came out as islands
        best |= comp
# non-metal patches wholly inside it: small islands of the rest whose every
# neighbour is helmet
rest = {f.index for f in bm.faces if f.index not in best and f.calc_center_median().z > 1.68 and abs(f.calc_center_median().x) < 0.25}
for comp in components(rest):
    if len(comp) > 300:
        continue
    border = {g.index for i in comp for e in bm.faces[i].edges for g in e.link_faces} - comp
    if border and border <= best:
        best |= comp
helm = set(best)
print("helmet faces", len(best), "of", len(cand), "metal candidates")
helmet_faces = [bm.faces[i] for i in best]
# the rim of the hole it leaves (edges between helmet and head)
rim = [v.co.copy() for f in helmet_faces for e in f.edges if any(g.index not in best for g in e.link_faces) for v in e.verts]
hb = bmesh.new()
huv = hb.loops.layers.uv.new("UVMap")
src_uv = bm.loops.layers.uv["UVMap"]
vmap = {}
for f in helmet_faces:
    vs = []
    for v in f.verts:
        if v.index not in vmap:
            vmap[v.index] = hb.verts.new(v.co)
        vs.append(vmap[v.index])
    try:
        nf = hb.faces.new(vs)
    except ValueError:
        continue
    nf.smooth = True
    for l, sl in zip(nf.loops, f.loops):
        l[huv].uv = sl[src_uv].uv
# The helmet's faces stay on the body as the scalp: pulled in to a skull-sized
# dome (no hole to cap, the face's top edge is shared), smoothed, and given a
# dark cropped-hair material. Unseen until the helmet is shot off.
rc = sum(rim, Vector()) / len(rim)
r = max((v - rc).length for v in rim)
scalp_mat = bpy.data.materials.new("Scalp")
scalp_mat.use_nodes = True
sb = [n for n in scalp_mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"][0]
sb.inputs["Base Color"].default_value = (0.05, 0.035, 0.025, 1)
sb.inputs["Roughness"].default_value = 0.9
body.data.materials.append(scalp_mat)
scalp_i = len(body.data.materials) - 1
uvl = bm.loops.layers.uv["UVMap"]
scalp_faces = [bm.faces[i] for i in helm]      # every helmet face, specks included
edge = {v for f in scalp_faces for v in f.verts if any(g.index not in helm for g in v.link_faces)}
inner = {v for f in scalp_faces for v in f.verts} - edge
# the skull's outline reaches the mask's brow (12 cm in front of the middle at
# 1.80 m, where the face's top edge now is), so that edge is barely moved
SKULL_X, SKULL_FRONT, SKULL_BACK = 0.1, 0.128, 0.11
top_z = 1.855                       # the crown of the skull, well inside the dome
SKULL_UP = top_z - 1.725              # the crown above the skull's middle
cy = axis.y + 0.005
C = Vector((axis.x, cy, 1.725))       # the middle of the skull, at the eyes


def skull_r(d):
    """Horizontal radius of the skull's outline in direction d (2D)."""
    if d.length < 1e-6:
        return SKULL_X
    n = d.normalized()
    ry = SKULL_FRONT if n.y < 0 else SKULL_BACK
    return 1.0 / math.sqrt((n.x / SKULL_X) ** 2 + (n.y / ry) ** 2)


def on_skull(co):
    """Straight out from the middle of the skull onto its surface: an
    ellipsoid, round on top (a smooth dome, as the other models' skulls)."""
    d = co - C
    if d.length < 1e-6:
        d = Vector((0, 0, 1))
    ry = SKULL_FRONT if d.y < 0 else SKULL_BACK
    rz = SKULL_UP if d.z > 0 else 0.07
    k = 1.0 / math.sqrt((d.x / SKULL_X) ** 2 + (d.y / ry) ** 2 + (d.z / rz) ** 2)
    return C + d * k


def to_rim(co):
    """An edge vert (shared with the face): in to the skull's outline at its height."""
    d = Vector((co.x - C.x, co.y - C.y))
    R = skull_r(d)
    up = max(co.z - C.z, 0.0) / SKULL_UP
    R *= math.sqrt(max(1.0 - up * up, 0.05))
    if d.length > R:
        d = d.normalized() * R
    return Vector((C.x + d.x, C.y + d.y, co.z))


for v in edge:
    v.co = to_rim(v.co)
for v in inner:
    v.co = on_skull(v.co)
for _ in range(16):                 # relax it smooth, keeping it on the skull
    new_co = {}
    for v in inner:
        nb = [e.other_vert(v).co for e in v.link_edges]
        new_co[v] = on_skull(sum(nb, Vector()) / len(nb) * 0.7 + v.co * 0.3)
    for v, c in new_co.items():
        v.co = c
far = [v.co for v in edge | inner if (Vector((v.co.x - C.x, v.co.y - C.y)).length > 0.11)]
print("scalp verts outside the skull", len(far))
scalp_set = edge | inner
for f in scalp_faces:
    f.material_index = scalp_i
    for l in f.loops:
        l[uvl].uv = (0.5, 0.5)
far = [v.co for v in edge | inner if (Vector((v.co.x - axis.x, v.co.y - cy)).length > 0.11)]
print("scalp verts outside the skull", len(far), [tuple(round(x, 3) for x in c) for c in far[:6]])
bm.normal_update()
scalp = scalp_faces
print("scalp faces", len(scalp))
bm.to_mesh(body.data)
bm.free()

# the helmet: its own object, origin at its centre, a dark liner across the underside
hlo = Vector((min(v.co.x for v in hb.verts), min(v.co.y for v in hb.verts), min(v.co.z for v in hb.verts)))
hhi = Vector((max(v.co.x for v in hb.verts), max(v.co.y for v in hb.verts), max(v.co.z for v in hb.verts)))
hcen = (hlo + hhi) / 2
liner_ring = sorted({v for e in hb.edges if e.is_boundary for v in e.verts if (v.co - rc).length < r * 1.25},
                    key=lambda v: math.atan2(v.co.y - rc.y, v.co.x - rc.x))
liner = []
if len(liner_ring) > 4:
    lc = hb.verts.new(rc + Vector((0, 0, 0.01)))
    for k in range(len(liner_ring)):
        try:
            f = hb.faces.new([liner_ring[k], lc, liner_ring[(k + 1) % len(liner_ring)]])
            liner.append(f)
        except ValueError:
            pass
for v in hb.verts:
    v.co -= hcen
hme = bpy.data.meshes.new("Helmet")
hb.to_mesh(hme)
hb.free()
hme.materials.append(mat)
liner_mat = bpy.data.materials.new("Liner")
liner_mat.use_nodes = True
lb = [n for n in liner_mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"][0]
lb.inputs["Base Color"].default_value = (0.04, 0.03, 0.02, 1)
hme.materials.append(liner_mat)
nl = len(liner)
for p in hme.polygons[len(hme.polygons) - nl:]:
    p.material_index = 1
helmet_obj = bpy.data.objects.new("Helmet", hme)
helmet_obj.location = hcen
bpy.context.scene.collection.objects.link(helmet_obj)
print("helmet centre", hcen, "size", hhi - hlo, "liner", nl)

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
    s = seg_of(f.calc_center_median())
    face_seg[f] = s
    for l in f.loops:
        l[seg_layer].uv = ((SEG[s] + 0.5) / 16.0, 0.5)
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
    for b, w in weights_for(v.co).items():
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
    go = bpy.data.objects.new("Gib_" + seg, gme)
    go.location = origin
    bpy.context.scene.collection.objects.link(go)
    gib_objs.append(go)
    print("gib %-14s faces %d" % (seg, len(gme.polygons)))
src_bm.free()

# --- export ------------------------------------------------------------------------------
def export(objs, path, images="JPEG"):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                              export_skins=True, export_animations=False, export_vertex_color="ACTIVE",
                              export_apply=False, export_image_format=images, export_jpeg_quality=95)


# The body carries the model's three 4K maps (colour and normal as they came,
# metal/roughness from an 11 MB PNG to a quality-95 JPEG); the gibs and the
# helmet carry none and are given the body's material in the game, so the maps
# are stored once.
export([rig, body], OUT + "/" + OUTNAME + ".glb")
export(gib_objs, OUT + "/" + OUTNAME + "_gibs.glb", "NONE")
helmet_obj.location = Vector()
export([helmet_obj], OUT + "/" + OUTNAME + "_helmet.glb", "NONE")
helmet_obj.location = hcen
hsize = hhi - hlo
json.dump({
    "segments": SEGMENTS,
    "rest_bbox_min": [lo.x, lo.y, lo.z],
    "rest_bbox_size": [size.x, size.y, size.z],
    "helmet_center": [hcen.x, hcen.z, -hcen.y],
    "helmet_size": [hsize.x, hsize.z, hsize.y],
    "note": "Godot axes. Same skeleton names and segment ids as the clown. Built by tools/build_rattlejack_german.py.",
}, open(OUT + "/" + OUTNAME + ".json", "w"), indent=1)
bpy.ops.wm.save_as_mainfile(filepath=OUT + "/" + OUTNAME + ".blend")
print("done")
