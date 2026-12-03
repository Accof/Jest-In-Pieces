# Position-based cloth, settled once and exported as a static mesh (Witzkrieg A19 Stage E).
# Godot coordinates: Y up, +Z toward the reference camera.
import numpy as np, trimesh, sys
rng = np.random.default_rng(1916)

def build(nx, ny, w, h, origin, axis_u, axis_v):
    u = np.linspace(0, 1, nx); v = np.linspace(0, 1, ny)
    U, V = np.meshgrid(u, v)
    P = origin + U[..., None] * w * axis_u + V[..., None] * h * axis_v
    uv = np.stack([U, V], -1).reshape(-1, 2)
    return P.reshape(-1, 3).astype(np.float64), uv

def constraints(nx, ny):
    idx = np.arange(nx * ny).reshape(ny, nx); c = []
    for dj, di, k in [(0, 1, 1.0), (1, 0, 1.0), (1, 1, 0.6), (1, -1, 0.6), (0, 2, 0.25), (2, 0, 0.25)]:
        a = idx[max(0, -dj):ny - max(0, dj), max(0, -di):nx - max(0, di)]
        b = idx[max(0, dj):ny - max(0, -dj) + (0 if dj >= 0 else 0), :][:, :]  # placeholder
        a = idx[0:ny - dj, max(0, -di):nx - max(0, di)]
        b = idx[dj:ny, max(0, di):nx - max(0, -di) if di < 0 else nx][:, :a.shape[1]] if di >= 0 else idx[dj:ny, 0:nx + di]
        c.append((a.ravel(), b.ravel(), k))
    return c

def faces(nx, ny, keep=None):
    idx = np.arange(nx * ny).reshape(ny, nx); f = []
    for j in range(ny - 1):
        for i in range(nx - 1):
            if keep is not None and not keep(i, j): continue
            a, b, c, d = idx[j, i], idx[j, i + 1], idx[j + 1, i], idx[j + 1, i + 1]
            f += [[a, c, b], [b, c, d]]
    return np.array(f)

def simulate(P, cons, pinned, colliders, steps=900, dt=1/240, iters=30, damp=0.995, friction=0.6):
    X = P.copy(); V = np.zeros_like(X)
    rest = [np.linalg.norm(X[a] - X[b], axis=1) for a, b, _ in cons]
    pin_pos = X[pinned].copy()
    # tethers (long-range attachments): no particle further from a nail than the cloth allows
    tether = [np.linalg.norm(P - P[p], axis=1) for p in pinned]
    g = np.array([0, -9.8, 0])
    for s in range(steps):
        V += g * dt; V *= damp
        Pn = X + V * dt
        for it in range(iters):
            for (a, b, k), r in zip(cons, rest):
                d = Pn[a] - Pn[b]; L = np.linalg.norm(d, axis=1) + 1e-9
                corr = (d * ((L - r) / L)[:, None]) * 0.5 * k
                np.subtract.at(Pn, a, corr); np.add.at(Pn, b, corr)
            Pn[pinned] = pin_pos
            for pp, r in zip(pin_pos, tether):
                d = Pn - pp; L = np.linalg.norm(d, axis=1) + 1e-9
                over = L > r * 1.01
                Pn[over] = pp + d[over] * (r[over] * 1.01 / L[over])[:, None]
            for col in colliders: col(Pn, X)
        V = (Pn - X) / dt
        X = Pn
    return X

def box_collider(lo, hi, th=0.012):
    lo = np.array(lo) - th; hi = np.array(hi) + th
    def f(P, Xprev):
        inside = np.all((P > lo) & (P < hi), axis=1)
        if not inside.any(): return
        Q = P[inside]
        dl = Q - lo; dh = hi - Q
        d = np.concatenate([dl, dh], 1)
        k = np.argmin(d, 1)
        for ax in range(3):
            m = k == ax; Q[m, ax] = lo[ax]
            m = k == ax + 3; Q[m, ax] = hi[ax]
        # friction: on the crates' faces the cloth hardly slides (canvas on rough wood)
        Xp = Xprev[inside]
        for ax in range(3):
            onf = (k == ax) | (k == ax + 3)
            for t in range(3):
                if t == ax: continue
                Q[onf, t] = Q[onf, t] * 0.15 + Xp[onf, t] * 0.85
        P[inside] = Q
    return f

def plane_y(y0=0.0, th=0.01):
    def f(P, Xprev):
        m = P[:, 1] < y0 + th
        P[m, 1] = y0 + th
        P[m, 0] = P[m, 0] * 0.4 + Xprev[m, 0] * 0.6      # friction on the mud
        P[m, 2] = P[m, 2] * 0.4 + Xprev[m, 2] * 0.6
    return f

def plane_z(z0=0.0, th=0.012):
    def f(P, Xprev):
        m = P[:, 2] < z0 + th
        P[m, 2] = z0 + th
    return f

def export(X, uv, F, path):
    m = trimesh.Trimesh(vertices=X, faces=F, process=False)
    m.visual = trimesh.visual.TextureVisuals(uv=uv)
    m.remove_unreferenced_vertices()
    m.export(path)
    print(path, len(m.faces), 'faces, bounds', np.round(m.bounds, 3).tolist())

which = sys.argv[1]
if which == "drape":
    # over the crate stack: x -0.5..0.5, y 0..1.26, z -0.2..0.2 (front +Z, toward the camera)
    nx, ny = 27, 70
    P, uv = build(nx, ny, 0.65, 1.75, np.array([-0.25, 1.33, -0.17]), np.array([1.0, 0, 0]), np.array([0, 0, 1.0]))
    P += rng.normal(0, 0.004, P.shape)
    P[:, 1] += 0.01 * np.sin(P[:, 0] * 23.0) * np.cos(P[:, 2] * 17.0)
    cons = constraints(nx, ny)
    X = simulate(P, cons, np.array([], dtype=int), [box_collider([-0.5, 0.0, -0.2], [0.5, 1.26, 0.2]), plane_y(0.0)], steps=1100)
    F = faces(nx, ny)
    export(X, uv, F, "/tmp/cloth/canvas_drape.glb")
else:
    # hung on the wall from three nails, its bottom torn; the wall is z = 0, the canvas in front
    nx, ny = 34, 54
    P, uv = build(nx, ny, 1.05, 1.6, np.array([-0.525, 0.0, 0.035]), np.array([1.0, 0, 0]), np.array([0, -1.0, 0]))
    P[:, 2] += rng.normal(0, 0.006, len(P)) + 0.05 * np.sin(np.linspace(0, 1, len(P)) * 40.0)
    top = np.arange(nx)
    nails = top[[1, nx // 2 - 2, nx - 2]]
    # the nails closer together than the cloth is wide: the slack sags between them
    P[nails[0], 0] += 0.07; P[nails[2], 0] -= 0.07; P[nails, 2] = 0.02
    cons = constraints(nx, ny)
    X = simulate(P, cons, nails, [plane_z(0.0)], steps=900)
    # torn: a ragged bottom edge and a hole or two
    edge = (ny - 1) - (rng.integers(0, 9, nx) * (rng.random(nx) < 0.75))
    holes = [(int(nx * 0.3), int(ny * 0.62), 2.2), (int(nx * 0.72), int(ny * 0.8), 3.0)]
    def keep(i, j):
        if j >= edge[i] - 1 or j >= edge[min(i + 1, nx - 1)] - 1: return False
        for hi, hj, r in holes:
            if (i - hi) ** 2 + ((j - hj) * 0.8) ** 2 < r * r: return False
        return True
    F = faces(nx, ny, keep)
    export(X, uv, F, "/tmp/cloth/canvas_hanging.glb")
