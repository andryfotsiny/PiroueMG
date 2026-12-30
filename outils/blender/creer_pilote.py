"""Construit le pilote (1,68 m) avec son squelette, puis l'enregistre pour Godot.

    BLENDER_USER_RESOURCES=<dossier où MPFB est installé> \\
    blender --background --python-exit-code 1 --python outils/blender/creer_pilote.py [-- --apercu dossier]

Le corps et le squelette viennent de MPFB (MakeHuman pour Blender) : outil libre, corps en licence CC0.
Les habits sont taillés dans le corps : la peau est lissée puis gonflée, donc ils suivent les mêmes os.
Casque, tee-shirt noir, jogging et baskets : comme sur les photos de Michel.
"""
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).parent))
from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.targetservice import TargetService
from formes import boule, bruit, fondre, joindre, lisser, matiere, objet, plaque, triangles, tube

RACINE = Path(__file__).resolve().parents[2]
SORTIE = RACINE / "jeu/moto/pilote/pilote.glb"
TAILLE = 1.68
CHEVILLE_JOGGING = 0.085                      # m : bas du jogging, au-dessus du sol


def corps():
    """Le corps nu et son squelette, tournés vers l'avant du jeu (+y dans Blender)."""
    m = TargetService.get_default_macro_info_dict()
    m.update(gender=1.0, age=0.5, muscle=0.55, weight=0.45, height=0.45, race={"asian": 0.4, "caucasian": 0.0, "african": 0.6})
    peau = HumanService.create_human(macro_detail_dict=m)
    os_ = HumanService.add_builtin_rig(peau, "game_engine")
    # Les réglages du corps sont des « shape keys » : on les fixe, puis on retire les pièces d'aide.
    noms = {g.index: g.name for g in peau.vertex_groups}
    points = np.array([v.co[:] for v in evalue(peau).vertices])
    poids = [{noms[g.group]: g.weight for g in v.groups} for v in peau.data.vertices]
    garde = [i for i, p in enumerate(poids) if "body" in p]
    nouveau = {i: k for k, i in enumerate(garde)}
    faces = [tuple(nouveau[v] for v in f.vertices) for f in peau.data.polygons if all(v in nouveau for v in f.vertices)]
    p = points[garde]
    echelle = TAILLE / (p[:, 2].max() - p[:, 2].min())
    sol = p[:, 2].min()
    tour = Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Scale(echelle, 4) @ Matrix.Translation((0, 0, -sol))
    p = np.array([(tour @ Vector(q))[:] for q in p])
    os_.data.transform(tour)
    os_.matrix_world = Matrix.Identity(4)
    bones = {o.name for o in os_.data.bones}
    poids = [{n: w for n, w in poids[i].items() if n in bones} for i in garde]
    bpy.data.objects.remove(peau)
    os_.name = os_.data.name = "Squelette"
    return p, faces, poids, os_


def evalue(o):
    for m in list(o.modifiers):
        m.show_viewport = False
    bpy.context.view_layer.update()
    return o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()


def piece(nom, p, faces, poids, garder, mat, lissage=0, gonfle=0.0, forme=None, ourlet=None):
    """Découpe une partie du corps. `garder(numéro du point)`. `lissage` et `gonfle` en font un habit.
    `ourlet(numéro, point)` remet un bord bien droit."""
    f = [t for t in faces if all(garder(i) for i in t)]
    utiles = sorted({i for t in f for i in t})
    nouveau = {i: k for k, i in enumerate(utiles)}
    f = [tuple(nouveau[i] for i in t) for t in f]
    q = p[utiles].copy()
    voisins = [set() for _ in q]
    bords = {}
    for t in f:
        for a, c in zip(t, t[1:] + t[:1]):
            voisins[a].add(c)
            voisins[c].add(a)
            bords[frozenset((a, c))] = bords.get(frozenset((a, c)), 0) + 1
    bord = {i for e, n in bords.items() if n == 1 for i in e}
    aretes = np.array([(a, c) for a, v in enumerate(voisins) for c in v])
    nombre = np.bincount(aretes[:, 0], minlength=len(q))[:, None]
    dedans = np.array([i not in bord for i in range(len(q))])
    for _ in range(lissage):
        moyenne = np.zeros_like(q)
        np.add.at(moyenne, aretes[:, 0], q[aretes[:, 1]])
        q[dedans] = (0.4 * q + 0.6 * moyenne / nombre)[dedans]
    if ourlet:
        for i in bord:
            q[i] = ourlet(utiles[i], q[i])
    mesh = bpy.data.meshes.new(nom)
    mesh.from_pydata(q.tolist(), [], f)
    mesh.update()
    normales = np.array([v.normal[:] for v in mesh.vertices])
    for i, v in enumerate(mesh.vertices):
        d = gonfle + (forme(q[i]) if forme else 0.0)
        v.co = q[i] + normales[i] * d
    from formes import MATIERES
    mesh.materials.append(MATIERES[mat])
    o = bpy.data.objects.new(nom, mesh)
    bpy.context.collection.objects.link(o)
    for k, i in enumerate(utiles):
        for n, w in poids[i].items():
            (o.vertex_groups.get(n) or o.vertex_groups.new(name=n)).add([k], w, "REPLACE")
    mesh.shade_smooth()
    return o


def attacher(o, os_nom):
    g = o.vertex_groups.new(name=os_nom)
    g.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
    return o


def casque(c):
    """Casque blanc, visière noire. c : milieu de la tête (repère du jeu)."""
    def surface(lat, lon, r=1.0):
        """Coque : lat 90 = sommet, lon 0 = devant."""
        a, o = math.radians(lat), math.radians(lon)
        if lat < -40:
            a = math.radians(-40 - (-40 - lat) * 0.9)
        x = 0.124 * math.cos(a) * math.sin(o)
        z = -math.cos(a) * math.cos(o) * (0.150 if abs(lon) < 90 else 0.148)
        h = 0.132 * math.sin(a) if lat > 0 else 0.152 * math.sin(a)
        return (c.x + x * r, c.y + h * r, c.z + z * r)
    lats, lons = [-60, -52, -40, -28, -14, 0, 12, 24, 36, 48, 60, 72, 82], list(range(-180, 180, 12))
    points = [surface(la, lo) for la in lats for lo in lons] + [surface(90, 0)]
    n = len(lons)
    faces, noms = [], []
    for i in range(len(lats) - 1):
        for j in range(n):
            faces.append((i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j))
            noms.append("casque")
    faces += [((len(lats) - 1) * n + j, (len(lats) - 1) * n + (j + 1) % n, len(points) - 1) for j in range(n)] + [tuple(range(n))]
    noms += ["casque"] * n + ["plastique"]
    p = [objet("coque", points, faces, noms, 60)]
    def bande(nom, la0, la1, demi, r, mat, k=5):
        """Morceau de coque un peu plus grand, posé dessus (visière, joint)."""
        ls = [la0 + (la1 - la0) * i / k for i in range(k + 1)]
        os = [-demi + 2 * demi * j / 16 for j in range(17)]
        pts = [surface(la, lo * (1 - 0.10 * abs(i / k - 0.5) * 2), r) for i, la in enumerate(ls) for lo in os]
        return objet(nom, pts, [(i * 17 + j, i * 17 + j + 1, (i + 1) * 17 + j + 1, (i + 1) * 17 + j) for i in range(k) for j in range(16)], mat, 60)
    p.append(bande("joint", -18, 38, 86, 1.010, "plastique"))
    p.append(bande("visiere", -14, 34, 82, 1.026, "visiere"))
    for s in (-1, 1):
        x, h, z = surface(10, s * 90, 1.02)
        p.append(tube("pivot", [(x - s * 0.006, h, z), (x + s * 0.006, h, z)], 0.017, "plastique", 14))
    p.append(tube("bord", [surface(-60, lo, 1.0) for lo in range(-180, 181, 12)], 0.006, "plastique", 8, bouts=False))
    p.append(plaque("aeration", [surface(-34, lo, 1.02) for lo in (-14, 0, 14)] + [surface(-42, lo, 1.02) for lo in (12, 0, -12)], 0.006, "plastique", 0.002))
    return p


def chaussure(cheville, pointe):
    """Basket posée au sol, sous la cheville, tournée vers la pointe du pied (repère de Blender)."""
    p = [fondre("chaussure", [boule("talon", (0, 0.051, 0.055), (0.040, 0.046, 0.048), "basket", 14), boule("pied", (0, 0.039, -0.045), (0.044, 0.034, 0.095), "basket", 16),
                              tube("tige", [(0, 0.050, 0.035), (0, 0.110, 0.030)], 0.042, "basket", 14)], "basket", 0.007, 0.25)]
    p.append(plaque("semelle", [(lx, 0.011, -0.010 + lz) for lx, lz in ((-0.036, 0.100), (-0.040, 0.0), (-0.046, -0.080), (-0.022, -0.128), (0.022, -0.128), (0.046, -0.080), (0.040, 0.0), (0.036, 0.100))],
                    0.022, "casque", 0.006))
    for i in range(3):
        z = -0.020 - 0.024 * i
        p.append(tube("lacet", [(-0.020, 0.074 - 0.005 * i, z), (0, 0.079 - 0.005 * i, z), (0.020, 0.074 - 0.005 * i, z)], 0.004, "plastique", 6))
    o = joindre("chaussure", p)
    vers = pointe - cheville
    o.data.transform(Matrix.Translation((cheville.x, cheville.y - 0.030, 0)) @ Matrix.Rotation(math.atan2(-vers.x, vers.y), 4, "Z"))
    return o


def construire():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    matiere("tee_shirt", "17171a", 0.0, 0.92)
    matiere("jogging", "9aa0ba", 0.0, 0.95)
    matiere("peau", "6b4531", 0.0, 0.6)
    matiere("basket", "e4e2dd", 0.0, 0.7)
    matiere("casque", "e9e9e9", 0.0, 0.18)
    matiere("plastique", "26272a", 0.0, 0.62)
    matiere("visiere", "0c0e12", 0.3, 0.06)
    p, faces, poids, os_ = corps()
    tete = {o.name: o.head_local.copy() for o in os_.data.bones}
    def part(i, *debuts):
        return sum(w for n, w in poids[i].items() if n.startswith(debuts))
    def le_long(i, a, c):
        """Place du point le long d'un os : 0 au début, 1 au bout."""
        u, v = tete[a], tete[c]
        return (Vector(p[i]) - u).dot(v - u) / (v - u).length_squared
    def cote(i):
        return "_l" if p[i][0] < 0 else "_r"
    def est_bras(i):
        return part(i, "upperarm", "lowerarm", "hand", "index", "middle", "ring", "pinky", "thumb")
    def manche(i):                                 # manche courte
        return est_bras(i) < 0.5 or (part(i, "upperarm") > 0.4 and le_long(i, "upperarm" + cote(i), "lowerarm" + cote(i)) < 0.66)
    cou, taille = tete["neck_01"].z, tete["spine_01"].z
    def buste(i):
        return p[i][2] < cou + 0.012 and p[i][2] > taille - 0.055 and manche(i) and part(i, "head") < 0.3
    def jambes(i):
        return p[i][2] < taille + 0.03 and p[i][2] > CHEVILLE_JOGGING and est_bras(i) < 0.2
    def bras(i):
        return est_bras(i) > 0.5 and (part(i, "upperarm") < 0.4 or le_long(i, "upperarm" + cote(i), "lowerarm" + cote(i)) > 0.45)
    ample = lambda q: plisse(q, 0.0025) + 0.010 * math.exp(-((q[2] - taille) / 0.09) ** 2)                  # le tee-shirt tombe sur la taille
    bas = lambda q: plisse(q, 0.0030) + 0.014 * math.exp(-((q[2] - 0.16) / 0.10) ** 2)
    def plisse(q, force):
        return force * bruit(q, 0.07) + 0.6 * force * math.sin(q[2] * 95 + 6 * bruit(q, 0.09))
    def ourlet_tee(i, q):
        c = cote(i)
        if part(i, "upperarm") > 0.3:                  # bord de la manche, à 62 % du bras
            u, v = tete["upperarm" + c], tete["lowerarm" + c]
            axe = (v - u).normalized()
            return np.array(Vector(q) + axe * (0.62 * (v - u).length - (Vector(q) - u).dot(axe)))
        return np.array((q[0], q[1], taille - 0.060)) if q[2] < taille else q
    def ourlet_jogging(i, q):
        return np.array((q[0], q[1], CHEVILLE_JOGGING if q[2] < 0.5 else taille + 0.03))
    tee = piece("Buste", p, faces, poids, buste, "tee_shirt", 14, 0.014, ample, ourlet_tee)
    pantalon = piece("Jambes", p, faces, poids, jambes, "jogging", 12, 0.012, bas, ourlet_jogging)
    peau = piece("Bras", p, faces, poids, bras, "peau")
    nuque = piece("Tete", p, faces, poids, lambda i: cou - 0.05 < p[i][2] < cou + 0.09 and est_bras(i) < 0.1 and part(i, "clavicle") < 0.3, "peau", 2)
    sommet = p[:, 2].max()
    crane = p[p[:, 2] > sommet - 0.16]
    milieu = (crane.min(axis=0) + crane.max(axis=0)) / 2
    coque = attacher(joindre("casque", casque(Vector((0, sommet + 0.014 - 0.132, -milieu[1])))), "head")
    chaussures = [attacher(chaussure(tete["foot" + c], tete["ball" + c]), "foot" + c) for c in ("_l", "_r")]
    objets = [tee, joindre("Jambes", [pantalon] + chaussures), peau, joindre("Tete", [nuque, coque])]
    for o in objets:
        o.parent = os_
        o.modifiers.new("Squelette", "ARMATURE").object = os_
    return os_, objets


if __name__ == "__main__":
    squelette, objets = construire()
    for o in objets:
        print(f"  {o.name:10s} {triangles(o):6d} triangles, {len(o.data.materials)} matières")
    print("  TOTAL", sum(triangles(o) for o in objets))
    SORTIE.parent.mkdir(exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(SORTIE), export_format="GLB", export_yup=True, export_animations=False, export_skins=True,
                              export_def_bones=False, export_cameras=False, export_lights=False, export_influence_nb=4)
    if "--apercu" in sys.argv:
        dossier = sys.argv[sys.argv.index("--apercu") + 1]
        sc = bpy.context.scene
        sc.render.engine, sc.cycles.samples, sc.cycles.use_denoising = "CYCLES", 10, True
        sc.render.resolution_x, sc.render.resolution_y = 600, 900
        sc.world = bpy.data.worlds.new("monde")
        sc.world.use_nodes = True
        sc.world.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.8, 0.86, 1)
        cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
        sc.collection.objects.link(cam)
        sc.camera, cam.data.lens = cam, 60
        for nom, place in {"face": (0, 4.0, 1.1), "cote": (4.0, 0, 1.1), "dos": (-1.6, -3.6, 1.3)}.items():
            cam.location = place
            cam.rotation_euler = (Vector((0, 0, 0.86)) - Vector(place)).to_track_quat("-Z", "Y").to_euler()
            sc.render.filepath = f"{dossier}/p_{nom}.png"
            bpy.ops.render.render(write_still=True)
