"""Essai : mêmes sculptures que le jeu, rendues par Blender (pip install bpy pillow). Usage : python rendu3d.py sortie.png largeur échantillons"""
import sys, math, random
import os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, bpy, bmesh
from mathutils import Matrix, Vector, noise
import hd_heros, hd_creatures as hc
out, px, spp = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
random.seed(4)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene; K = 0.1

def lin(c):
    c = np.array(c, float) / 255; return tuple(np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)) + (1,)

METAL = {'acier': .28, 'lame': .16, 'or': .3}; PEAU = {'peau', 'chapeau', 'pied', 'tache', 'chair', 'peauv', 'petale', 'lamelle'}
TISSU = {'rouge', 'chemise', 'sombre', 'poil', 'clair', 'cerf', 'mousse'}; cache = {}

def mat(nom, tons, lum):
    if nom in cache: return cache[nom]
    m = bpy.data.materials.new(nom); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; L = t.links.new
    n = t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = 3.2; n.inputs['Detail'].default_value = 8
    co = t.nodes.new('ShaderNodeTexCoord'); L(co.outputs['Object'], n.inputs['Vector'])
    r = t.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position = .32; r.color_ramp.elements[1].position = .7
    r.color_ramp.elements[0].color = lin(tons[1]); r.color_ramp.elements[1].color = lin(tons[3 if nom in METAL else 2])
    L(n.outputs['Fac'], r.inputs['Fac']); L(r.outputs['Color'], b.inputs['Base Color'])
    f = t.nodes.new('ShaderNodeTexNoise'); f.inputs['Detail'].default_value = 6; f.inputs['Scale'].default_value = 70 if nom in TISSU else 30; L(co.outputs['Object'], f.inputs['Vector'])
    if nom in ('ecorce', 'cheveu', 'poil', 'clair', 'cerf'):
        mp = t.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (3, 3, .35); L(co.outputs['Object'], mp.inputs['Vector']); L(mp.outputs['Vector'], f.inputs['Vector'])
    bu = t.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value = .08 if nom in METAL else .45; bu.inputs['Distance'].default_value = .035; L(f.outputs['Fac'], bu.inputs['Height']); L(bu.outputs['Normal'], b.inputs['Normal'])
    b.inputs['Roughness'].default_value = METAL.get(nom, .82 if nom in TISSU else .5); b.inputs['Metallic'].default_value = float(nom in METAL)
    if nom in PEAU:
        b.inputs['Subsurface Weight'].default_value = .35; b.inputs['Subsurface Radius'].default_value = (.35, .16, .2); b.inputs['Coat Weight'].default_value = .25 if nom == 'chapeau' else 0; b.inputs['Coat Roughness'].default_value = .25
    if nom in TISSU: b.inputs['Sheen Weight'].default_value = .35
    if lum: L(r.outputs['Color'], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = 1.5 if nom in ('flamme', 'coeur', 'braise') else 1.1
    cache[nom] = m; return m

def V(p): return Vector((-p[0], p[2], p[1])) * K

def pose(s, pos, ry, vox=.035):
    T = Matrix.Translation(pos) @ Matrix.Rotation(math.radians(ry), 4, 'Z'); lots = {}
    for q in s.p:
        lots.setdefault((q[-1], q[-2]), []).append(q)
    for (g, m), l in lots.items():
        bm = bmesh.new(); plat = all(q[0] == 't' for q in l)
        for q in l:
            if q[0] == 'c':
                a, b = V(q[1]), V(q[2]); d = b - a; n = max(1, min(40, int(d.length / (.3 * min(q[3], q[4]) * K + .01))))
                for i in range(n + 1):
                    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=(q[3] + (q[4] - q[3]) * i / n) * K, matrix=Matrix.Translation(a + d * i / n))
            elif q[0] == 'e':
                A = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0))); M = (A @ Matrix(q[2].tolist()) @ Matrix.Diagonal(Vector(q[3] * K))).to_4x4(); M.translation = V(q[1])
                bmesh.ops.create_icosphere(bm, subdivisions=4, radius=1, matrix=M)
            else:
                bm.faces.new([bm.verts.new(V(p)) for p in q[1]])
        if plat: bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.002)
        me = bpy.data.meshes.new('m'); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
        o = bpy.data.objects.new('o', me); sc.collection.objects.link(o); o.matrix_world = T; nom = s.noms[m]
        me.materials.append(mat(nom, s.mats[nom][0], s.mats[nom][1].get('lum', False)))
        if plat:
            x = o.modifiers.new('s', 'SOLIDIFY'); x.thickness = .05; x = o.modifiers.new('b', 'BEVEL'); x.width = .012
        else:
            x = o.modifiers.new('r', 'REMESH'); x.mode = 'VOXEL'; x.voxel_size = vox; x.use_smooth_shade = True
            x = o.modifiers.new('l', 'SMOOTH'); x.factor = .5; x.iterations = 26 if nom in ('rouge', 'chemise', 'sombre') else 6
    vus = set()
    for p, n, motif, pal, marge in s.tampons:  # yeux : billes sombres et brillantes
        r = (.09 + .022 * len(callable(motif) and motif(np.array([0, 0, 1])) or motif))
        me = bpy.data.meshes.new('y'); bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=16, radius=r); bm.to_mesh(me); bm.free()
        for f in me.polygons: f.use_smooth = True
        o = bpy.data.objects.new('y', me); sc.collection.objects.link(o); o.matrix_world = T @ Matrix.Translation(V(p) - V(n).normalized() * r * .45) @ Matrix.Diagonal((1, .8, 1.25, 1))
        me.materials.append(oeil)

oeil = bpy.data.materials.new('oeil'); oeil.use_nodes = True; b = oeil.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (.01, .005, .02, 1); b.inputs['Roughness'].default_value = .05

# --- sol : terre et mousse, avec une flaque dans les creux
n = 220; T = 34.; h = lambda x, y: .42 * noise.fractal(Vector((x * .16, y * .16, 3)), 1, 2, 6) + .05 * noise.noise(Vector((x * 2.1, y * 2.1, 0)))
me = bpy.data.meshes.new('sol'); vs = [(T * (i / n - .5), T * (j / n - .5) + 4, 0) for j in range(n + 1) for i in range(n + 1)]
vs = [(x, y, h(x, y)) for x, y, _ in vs]; me.from_pydata(vs, [], [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(n) for i in range(n)])
for f in me.polygons: f.use_smooth = True
o = bpy.data.objects.new('sol', me); sc.collection.objects.link(o)
m = bpy.data.materials.new('sol'); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; L = t.links.new; co = t.nodes.new('ShaderNodeTexCoord')
a = t.nodes.new('ShaderNodeTexNoise'); a.inputs['Scale'].default_value = .5; a.inputs['Detail'].default_value = 12; L(co.outputs['Object'], a.inputs['Vector'])
r = t.nodes.new('ShaderNodeValToRGB'); e = r.color_ramp.elements; e[0].position = .42; e[0].color = lin((44, 30, 26)); e[1].position = .6; e[1].color = lin((40, 78, 34)); L(a.outputs['Fac'], r.inputs['Fac']); L(r.outputs['Color'], b.inputs['Base Color'])
f = t.nodes.new('ShaderNodeTexNoise'); f.inputs['Scale'].default_value = 7; f.inputs['Detail'].default_value = 14; L(co.outputs['Object'], f.inputs['Vector']); bu = t.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value = .9; bu.inputs['Distance'].default_value = .12; L(f.outputs['Fac'], bu.inputs['Height']); L(bu.outputs['Normal'], b.inputs['Normal']); b.inputs['Roughness'].default_value = .7; me.materials.append(m)
bpy.ops.mesh.primitive_plane_add(size=40, location=(0, 4, -.10)); w = bpy.context.object; m = bpy.data.materials.new('eau'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (.006, .012, .016, 1); b.inputs['Roughness'].default_value = .04; w.data.materials.append(m)
# --- herbe : brins courbes, par touffes
bm = bmesh.new()
for _ in range(2600):
    x, y = random.uniform(-11, 11), random.uniform(-6, 15)
    if noise.noise(Vector((x * .5, y * .5, 9))) < .02 or h(x, y) < -.02: continue
    for _ in range(5):
        u, v = x + random.gauss(0, .16), y + random.gauss(0, .16); a = random.uniform(0, 6.28); l = random.uniform(.25, .75); c = Vector((math.cos(a), math.sin(a), 0)); p = Vector((u, v, h(u, v) - .03)); d = Vector((-c.y, c.x, 0)) * .025; pr = None
        for i in range(4):
            q = p + c * l * .5 * (i / 3) ** 2 + Vector((0, 0, l * (i / 3))); w1 = 1 - i / 3 * .92; k = (bm.verts.new(q - d * w1), bm.verts.new(q + d * w1))
            if pr: bm.faces.new((pr[0], pr[1], k[1], k[0]))
            pr = k
me = bpy.data.meshes.new('herbe'); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new('herbe', me); sc.collection.objects.link(o); m = bpy.data.materials.new('herbe'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = lin((58, 112, 44)); b.inputs['Roughness'].default_value = .45; b.inputs['Transmission Weight'].default_value = .15; me.materials.append(m)

A = hd_heros.poses(); at = lambda x, y: Vector((x, y, h(x, y) - .03))
pose(hd_heros.heros(A['repos'][0]), at(-2.4, .3), 128)
P = hc.poses_champignon(); pose(hc.champignon(P['marche'][0]), at(2.7, .2), -24)
P = hc.poses_feu(); pose(hc.feu_follet(P['marche'][0]), at(6.4, 4.6) + Vector((0, 0, .4)), -30)
P = hc.poses_dryade(); pose(hc.dryade(P['marche'][0]), at(-6.4, 4.6), 26)
P = hc.poses_lapin(); pose(hc.lapin(P['marche'][0]), at(.6, 5.4), -10)
tr = bpy.data.materials.new('tronc'); tr.use_nodes = True; b = tr.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = lin((52, 38, 40)); b.inputs['Roughness'].default_value = .9
for _ in range(34):
    x, y = random.uniform(-17, 17), random.uniform(11, 20); ra = random.uniform(.35, .9)
    bpy.ops.mesh.primitive_cone_add(vertices=40, radius1=ra * 1.5, radius2=ra * .8, depth=16, location=(x, y, 7.4), rotation=(random.gauss(0, .04), random.gauss(0, .04), 0)); q = bpy.context.object; q.data.materials.append(tr)
    for f in q.data.polygons: f.use_smooth = True
    u = q.modifiers.new('u', 'SUBSURF'); u.subdivision_type = 'SIMPLE'; u.levels = u.render_levels = 5; tx = bpy.data.textures.get('ec') or bpy.data.textures.new('ec', 'CLOUDS'); tx.noise_scale = .5; dd = q.modifiers.new('d', 'DISPLACE'); dd.texture = tx; dd.strength = .4

def lampe(ty, pos, e, c, t=1, vers=(0, 0, 1.5)):
    d = bpy.data.lights.new('l', ty); d.energy = e; d.color = c
    if ty == 'AREA': d.size = t
    if ty == 'POINT': d.shadow_soft_size = t
    o = bpy.data.objects.new('l', d); sc.collection.objects.link(o); o.location = pos; o.rotation_euler = (Vector(vers) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
lampe('AREA', (-9, -5, 11), 1700, (1, .80, .58), 2.5); lampe('AREA', (8, 14, 9), 2300, (.42, .62, 1), 4); lampe('POINT', (6.3, 2.2, 2.2), 300, (1, .5, .14), .5); lampe('POINT', (-9.5, 3, 1.4), 200, (.1, .9, .8), .4)
wd = bpy.data.worlds.new('w'); sc.world = wd; wd.use_nodes = True; wd.node_tree.nodes['Background'].inputs[0].default_value = (.035, .06, .12, 1); wd.node_tree.nodes['Background'].inputs[1].default_value = .8
c = bpy.data.cameras.new('c'); c.lens = 47; o = bpy.data.objects.new('c', c); sc.collection.objects.link(o); o.location = (0, -21, 14.5); cible = Vector((.1, 3.2, 1.9)); o.rotation_euler = (cible - o.location).to_track_quat('-Z', 'Y').to_euler(); sc.camera = o; c.dof.use_dof = True; c.dof.focus_distance = (Vector((0, .3, 2)) - o.location).length; c.dof.aperture_fstop = .5
sc.render.engine = 'CYCLES'; sc.cycles.samples = spp; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 5; sc.render.threads_mode = 'FIXED'; sc.render.threads = 3
sc.render.resolution_x = px; sc.render.resolution_y = px * 9 // 16; sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; sc.view_settings.exposure = .7
sc.render.filepath = out; bpy.ops.render.render(write_still=True)
