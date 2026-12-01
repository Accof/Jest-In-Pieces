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


def weights_for(p: Vector) -> dict:
    s = seg_of(p)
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
print("muzzles", {k: tuple(round(x, 3) for x in v) for k, v in muzzles.items()})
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


# The body carries the model's three 4K maps; the gibs carry none and are given
# the body's material in the game, so the maps are stored once.
export([rig, body], OUT + "/" + OUTNAME + ".glb")
export(gib_objs, OUT + "/" + OUTNAME + "_gibs.glb", "NONE")


def gd(v):
    return [v.x, v.z, -v.y]


json.dump({
    "segments": SEGMENTS,
    "rest_bbox_min": [lo.x, lo.y, lo.z],
    "rest_bbox_size": [size.x, size.y, size.z],
    "eyes": [gd(eye_pts[s]) for s in (1, -1) if s in eye_pts],
    "muzzles": {"Left": gd(muzzles[1]), "Right": gd(muzzles[-1])},
    "note": "Godot axes. Same skeleton names and segment ids as the clown. Built by tools/build_eisenkasper.py.",
}, open(OUT + "/" + OUTNAME + ".json", "w"), indent=1)
bpy.ops.wm.save_as_mainfile(filepath=OUT + "/" + OUTNAME + ".blend")
print("done")
