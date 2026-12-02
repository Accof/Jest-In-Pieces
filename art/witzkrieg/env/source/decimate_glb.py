"""Decimate a Tripo GLB (one mesh, one primitive) to a target triangle count
with meshoptimizer, keeping its UVs, normals and embedded textures.
usage: decimate_glb.py in.glb out.glb target_tris [target_error]"""
import sys, struct, numpy as np, meshoptimizer as mo
from pygltflib import GLTF2, BufferView, Accessor, Buffer

CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

def read(g, blob, ai):
    a = g.accessors[ai]; bv = g.bufferViews[a.bufferView]
    dt = np.dtype(CT[a.componentType]); n = NC[a.type]
    off = (bv.byteOffset or 0) + (a.byteOffset or 0)
    stride = bv.byteStride or dt.itemsize * n
    if stride == dt.itemsize * n:
        arr = np.frombuffer(blob, dtype=dt, count=a.count * n, offset=off).reshape(a.count, n) if n > 1 else np.frombuffer(blob, dtype=dt, count=a.count, offset=off)
    else:
        raw = np.frombuffer(blob, dtype=np.uint8, count=stride * a.count, offset=off).reshape(a.count, stride)
        arr = raw[:, :dt.itemsize * n].copy().view(dt).reshape(a.count, n)
    return arr.copy()

src, dst, target = sys.argv[1], sys.argv[2], int(sys.argv[3])
err = float(sys.argv[4]) if len(sys.argv) > 4 else 0.02
g = GLTF2().load(src)
blob = g.binary_blob()
new = bytearray()
views = []
def add_view(data: bytes, target_=None):
    while len(new) % 4: new.append(0)
    off = len(new); new.extend(data)
    views.append(BufferView(buffer=0, byteOffset=off, byteLength=len(data), target=target_))
    return len(views) - 1
# images first, unchanged
img_view = {}
for im in g.images:
    if im.bufferView is not None:
        bv = g.bufferViews[im.bufferView]
        d = blob[(bv.byteOffset or 0):(bv.byteOffset or 0) + bv.byteLength]
        img_view[id(im)] = add_view(d)
accessors = []
report = []
for mesh in g.meshes:
    for prim in mesh.primitives:
        attrs = {k: v for k, v in prim.attributes.__dict__.items() if v is not None}
        data = {k: read(g, blob, v) for k, v in attrs.items()}
        idx = read(g, blob, prim.indices).astype(np.uint32).reshape(-1)
        pos = np.ascontiguousarray(data["POSITION"], dtype=np.float32)
        out = np.zeros(idx.size, dtype=np.uint32)
        n = mo.simplify(out, idx, pos, target_index_count=target * 3, target_error=err)
        out = out[:n]
        used = np.unique(out)
        remap = np.full(pos.shape[0], -1, dtype=np.int64); remap[used] = np.arange(used.size)
        out = remap[out].astype(np.uint32)
        mo_ok = True
        report.append((idx.size // 3, out.size // 3, pos.shape[0], used.size))
        newattrs = {}
        for k, arr in data.items():
            a = arr[used]
            if a.ndim == 1: a = a.reshape(-1, 1)
            acc_src = g.accessors[attrs[k]]
            dt = np.dtype(CT[acc_src.componentType])
            a = np.ascontiguousarray(a.astype(dt))
            vi = add_view(a.tobytes(), 34962)
            acc = Accessor(bufferView=vi, byteOffset=0, componentType=acc_src.componentType, normalized=acc_src.normalized,
                count=int(a.shape[0]), type=acc_src.type)
            if k == "POSITION":
                acc.min = a.min(axis=0).astype(float).tolist(); acc.max = a.max(axis=0).astype(float).tolist()
            accessors.append(acc); newattrs[k] = len(accessors) - 1
        it = out.astype(np.uint16) if used.size < 65536 else out
        vi = add_view(it.tobytes(), 34963)
        accessors.append(Accessor(bufferView=vi, byteOffset=0, componentType=5123 if it.dtype == np.uint16 else 5125, count=int(it.size), type="SCALAR"))
        for k, v in newattrs.items(): setattr(prim.attributes, k, v)
        prim.indices = len(accessors) - 1
for im in g.images:
    if id(im) in img_view: im.bufferView = img_view[id(im)]
g.accessors = accessors
g.bufferViews = views
g.buffers = [Buffer(byteLength=len(new))]
g.set_binary_blob(bytes(new))
g.save_binary(dst)
for r in report:
    print("tris %d -> %d, verts %d -> %d" % r)
