"""Petites fonctions pour construire des formes dans Blender.

Partout, un point s'écrit comme dans Godot : (x à droite, hauteur, z), avec l'avant en -z.
"""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

MATIERES = {}


def b(p):
    """Point de Godot vers Blender (z en haut, avant = +y)."""
    return Vector((p[0], -p[2], p[1]))


def matiere(nom, couleur, metal=0.0, rugueux=0.5, lumiere=0.0):
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    n = m.node_tree.nodes["Principled BSDF"]
    lineaire = [((c / 255) / 12.92 if c / 255 <= 0.04045 else ((c / 255 + 0.055) / 1.055) ** 2.4)
                for c in bytes.fromhex(couleur)]
    n.inputs["Base Color"].default_value = (*lineaire, 1)
    n.inputs["Metallic"].default_value = metal
    n.inputs["Roughness"].default_value = rugueux
    if lumiere:
        n.inputs["Emission Color"].default_value = (*lineaire, 1)
        n.inputs["Emission Strength"].default_value = lumiere
    m.diffuse_color = (*lineaire, 1)
    MATIERES[nom] = m
    return m


def objet(nom, points, faces, mat, angle=35):
    """Crée un objet. `mat` : un nom, ou une liste (un nom par face)."""
    mesh = bpy.data.meshes.new(nom)
    mesh.from_pydata([b(p) for p in points], [], faces)
    noms = [mat] if isinstance(mat, str) else sorted(set(mat))
    for n in noms:
        mesh.materials.append(MATIERES[n])
    if not isinstance(mat, str):
        for f, n in zip(mesh.polygons, mat):
            f.material_index = noms.index(n)
    o = bpy.data.objects.new(nom, mesh)
    bpy.context.collection.objects.link(o)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    lisser(o, angle)
    return o


def lisser(o, angle=35):
    o.data.shade_smooth()
    o.data.set_sharp_from_angle(angle=math.radians(angle))


def modifier(o, genre, **reglages):
    m = o.modifiers.new(genre, genre)
    for cle, valeur in reglages.items():
        setattr(m, cle, valeur)
    bpy.context.view_layer.objects.active = o
    with bpy.context.temp_override(object=o, active_object=o, selected_objects=[o]):
        bpy.ops.object.modifier_apply(modifier=m.name)
    return o


def arrondir(o, niveaux=2, angle=35):
    modifier(o, "SUBSURF", levels=niveaux, render_levels=niveaux)
    lisser(o, angle)
    return o


def biseau(o, largeur, segments=2):
    modifier(o, "BEVEL", width=largeur, segments=segments, limit_method="ANGLE", angle_limit=math.radians(40))
    lisser(o, 50)
    return o


def peau(nom, anneaux, mat, niveaux=2, fermer=True, vives=None):
    """Relie des anneaux de points (même nombre partout). `mat` peut être une fonction (anneau, côté) -> nom.
    `vives` : {numéro de point: force} pour garder des arêtes nettes le long de la pièce."""
    n = len(anneaux[0])
    points = [p for a in anneaux for p in a]
    faces, noms = [], []
    for i in range(len(anneaux) - 1):
        for j in range(n):
            k = (j + 1) % n
            faces.append((i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j))
            noms.append(mat(i, j) if callable(mat) else mat)
    if fermer:
        for i in (0, len(anneaux) - 1):
            faces.append(tuple(range(i * n, i * n + n)))
            noms.append(mat(min(i, len(anneaux) - 2), 0) if callable(mat) else mat)
    o = objet(nom, points, faces, noms if callable(mat) else mat)
    if vives:
        plis = o.data.attributes.new("crease_edge", "FLOAT", "EDGE")
        for e in o.data.edges:
            v, w = e.vertices
            if v % n == w % n and v % n in vives:
                plis.data[e.index].value = vives[v % n]
    return arrondir(o, niveaux) if niveaux else o


def miroir(demi):
    """Demi-anneau (du haut au bas, côté droit) complété à gauche. Les points du milieu ont x = 0."""
    return list(demi) + [(-x, h, z) for x, h, z in reversed(demi) if x > 1e-6]


def tube(nom, chemin, rayons, mat, cotes=12, aplati=1.0, bouts=True):
    """Tube qui suit des points. `rayons` : un nombre ou un par point."""
    pts = [Vector(p) for p in chemin]
    if not isinstance(rayons, (list, tuple)):
        rayons = [rayons] * len(pts)
    anneaux = []
    t0 = (pts[1] - pts[0]).normalized()
    u = t0.cross(Vector((0, 1, 0)) if abs(t0.y) < 0.9 else Vector((1, 0, 0))).normalized()
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        u = (u - t * u.dot(t)).normalized()
        v = t.cross(u)
        r = rayons[i]
        anneaux.append([tuple(p + (u * math.cos(a) + v * math.sin(a) * aplati) * r)
                        for a in (2 * math.pi * k / cotes for k in range(cotes))])
    return peau(nom, anneaux, mat, 0, bouts)


def courbe(points, n=8):
    """Points intermédiaires d'une courbe douce (Catmull-Rom)."""
    p = [Vector(q) for q in points]
    p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
    sortie = []
    for i in range(1, len(p) - 2):
        for k in range(n):
            t = k / n
            sortie.append(0.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t
                                 + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t
                                 + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    return sortie + [p[-2]]


def ressort(nom, bas, haut, rayon, fil, tours, mat):
    bas, haut = Vector(bas), Vector(haut)
    axe = (haut - bas).normalized()
    u = axe.cross(Vector((1, 0, 0))).normalized()
    v = axe.cross(u)
    n = tours * 10
    return tube(nom, [bas.lerp(haut, i / n) + (u * math.cos(2 * math.pi * i / 10) + v * math.sin(2 * math.pi * i / 10)) * rayon
                      for i in range(n + 1)], fil, mat, 6)


def boule(nom, centre, rayons, mat, seg=20):
    points, faces = [], []
    h = seg // 2
    for i in range(1, h):
        for j in range(seg):
            a, c = math.pi * i / h, 2 * math.pi * j / seg
            points.append((centre[0] + rayons[0] * math.sin(a) * math.cos(c), centre[1] + rayons[1] * math.cos(a),
                           centre[2] + rayons[2] * math.sin(a) * math.sin(c)))
    points += [(centre[0], centre[1] + rayons[1], centre[2]), (centre[0], centre[1] - rayons[1], centre[2])]
    haut, bas = len(points) - 2, len(points) - 1
    for j in range(seg):
        k = (j + 1) % seg
        faces.append((haut, j, k))
        faces.append((bas, (h - 2) * seg + k, (h - 2) * seg + j))
        for i in range(h - 2):
            faces.append((i * seg + j, (i + 1) * seg + j, (i + 1) * seg + k, i * seg + k))
    return objet(nom, points, faces, mat)


def plaque(nom, contour, epaisseur, mat, bord=0.004):
    """Contour plein de points (x, h, z), épaissi vers l'arrière et aux bords adoucis."""
    o = objet(nom, contour, [tuple(range(len(contour)))], mat)
    modifier(o, "SOLIDIFY", thickness=epaisseur, offset=0)
    return biseau(o, bord) if bord else o


def poser(cible, p, dessus=0.0):
    """Le point de la surface `cible` le plus proche de p, soulevé de `dessus` mètres."""
    _, q, normale, _ = cible.closest_point_on_mesh(b(p))
    q = q + normale * dessus
    return (q.x, q.z, -q.y)


def ecusson(nom, cible, contour, mat, relief=0.005, coupes=4):
    """Panneau qui épouse la surface d'une autre pièce, un peu en relief."""
    fin = [Vector(contour[i]).lerp(Vector(contour[(i + 1) % len(contour)]), k / coupes) for i in range(len(contour)) for k in range(coupes)]
    centre = sum(fin, Vector()) / len(fin)
    anneaux = [[poser(cible, centre.lerp(q, k), d) for q in fin] for k, d in ((1.0, -0.002), (0.97, relief * 0.7), (0.90, relief), (0.6, relief), (0.25, relief))]
    n = len(fin)
    points = [q for a in anneaux for q in a] + [poser(cible, centre, relief)]
    faces = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(4) for j in range(n)]
    faces += [(4 * n + j, 4 * n + (j + 1) % n, len(points) - 1) for j in range(n)]
    o = objet(nom, points, faces, mat, 40)
    dehors = sum((cible.closest_point_on_mesh(b(q))[2] for q in anneaux[3]), Vector())
    if sum((f.normal * f.area for f in o.data.polygons), Vector()).dot(dehors) < 0:
        o.data.flip_normals()
    return o


def bande(nom, haut, bas, mat, bombe=0.01, epais=0.006, cible=None, n=5, rangs=5):
    """Panneau tendu entre deux bords (haut et bas, même nombre de points), bombé vers l'extérieur du scooter.
    Avec `cible`, il se pose sur cette pièce."""
    h, q = courbe(haut, n), courbe(bas, n)
    lignes = []
    for r in range(rangs + 1):
        t = r / rangs
        ligne = []
        for u, v in zip(h, q):
            m = u.lerp(v, t)
            if cible:
                m = Vector(poser(cible, m, epais))
            else:
                m.x += math.copysign(bombe * math.sin(math.pi * t), (u.x + v.x))
            ligne.append(tuple(m))
        lignes.append(ligne)
    k = len(h)
    o = objet(nom, [p for l in lignes for p in l], [(r * k + i, r * k + i + 1, (r + 1) * k + i + 1, (r + 1) * k + i) for r in range(rangs) for i in range(k - 1)], mat, 40)
    if not cible:
        cote = 1 if sum(p[0] for p in haut) > 0 else -1
        if sum(f.normal.x * f.area for f in o.data.polygons) * cote < 0:
            o.data.flip_normals()
    else:
        dehors = sum((cible.closest_point_on_mesh(b(p))[2] for p in lignes[rangs // 2]), Vector())
        if sum((f.normal * f.area for f in o.data.polygons), Vector()).dot(dehors) < 0:
            o.data.flip_normals()
    modifier(o, "SOLIDIFY", thickness=epais + 0.002, offset=-1)
    lisser(o, 40)
    return o


def nappe(nom, lignes, mat, vives=None, epais=0.006, niveaux=2):
    """Carrosserie symétrique donnée par lignes de haut en bas ; chaque ligne va du milieu (x = 0) vers la droite.
    `vives` : {colonne: force} pour les arêtes."""
    k = len(lignes[0])
    n = 2 * k - 1
    points = [q for l in lignes for q in [(-x, h, z) for x, h, z in reversed(l[1:])] + list(l)]
    m = len(lignes)
    o = objet(nom, points, [(i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j) for i in range(m - 1) for j in range(n - 1)], mat, 40)
    if vives:
        plis = o.data.attributes.new("crease_edge", "FLOAT", "EDGE")
        for e in o.data.edges:
            v, w = e.vertices
            c = abs(v % n - (k - 1))
            if v % n == w % n and c in vives:
                plis.data[e.index].value = vives[c]
    arrondir(o, niveaux, 40)
    # tournée vers l'extérieur : loin du centre du scooter
    if sum(f.normal.dot(f.center - b((0, 0.6, 0))) * f.area for f in o.data.polygons) < 0:
        o.data.flip_normals()
    modifier(o, "SOLIDIFY", thickness=epais, offset=-1)
    lisser(o, 40)
    return o


def facettes(nom, points, faces, mat, vives=(), niveaux=2, pli=0.9, epais=0.004, angle=28):
    """Coque anguleuse : des points nommés, des faces, et les chemins de points où l'arête reste vive.
    Le côté gauche est ajouté en miroir. `mat` : un nom, ou un nom par face."""
    noms = list(points)
    pts = [points[n] for n in noms]
    gauche = [i if abs(p[0]) < 1e-6 else len(pts) + k for k, (i, p) in enumerate((i, p) for i, p in enumerate(pts))]
    tout = pts + [(-x, h, z) for x, h, z in pts]
    fs = [tuple(noms.index(n) for n in f.split()) for f in faces]
    ms = [mat] * len(fs) if isinstance(mat, str) else list(mat)
    o = objet(nom, tout, fs + [tuple(gauche[i] for i in reversed(f)) for f in fs], ms + ms if not isinstance(mat, str) else mat, angle)
    aretes = set()
    for chemin in vives:
        c = [noms.index(n) for n in chemin.split()]
        for i, j in zip(c, c[1:]):
            aretes |= {frozenset((i, j)), frozenset((gauche[i], gauche[j]))}
    plis = o.data.attributes.new("crease_edge", "FLOAT", "EDGE")
    for e in o.data.edges:
        plis.data[e.index].value = pli if frozenset(e.vertices) in aretes else 0.0
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(o.data)
    bm.free()
    if niveaux:
        arrondir(o, niveaux, angle)
    milieu = b(tuple(sum(q[k] for q in tout) / len(tout) for k in range(3))) + Vector((0, -0.06, 0))
    if sum(f.normal.dot(f.center - milieu) * f.area for f in o.data.polygons) < 0:
        o.data.flip_normals()
    if epais:
        modifier(o, "SOLIDIFY", thickness=epais, offset=-1)
        lisser(o, angle)
    return o


def texte(nom, mot, taille, centre, droite, haut, mat, penche=0.0, gras=0.0):
    """Mot en relief, posé au point `centre` ; `droite` et `haut` donnent le sens de lecture."""
    c = bpy.data.curves.new(nom, "FONT")
    c.body, c.size, c.shear, c.offset, c.extrude, c.resolution_u = mot, taille, penche, gras, 0.0008, 2
    c.align_x, c.align_y = "CENTER", "CENTER"
    tmp = bpy.data.objects.new(nom, c)
    bpy.context.collection.objects.link(tmp)
    bpy.context.view_layer.update()
    mesh = bpy.data.meshes.new_from_object(tmp.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(tmp)
    x = b(droite).normalized()
    y = b(haut)
    y = (y - x * y.dot(x)).normalized()
    m = Matrix((x, y, x.cross(y))).transposed().to_4x4()
    m.translation = b(centre)
    mesh.transform(m)
    mesh.materials.clear()
    mesh.materials.append(MATIERES[mat])
    o = bpy.data.objects.new(nom, mesh)
    bpy.context.collection.objects.link(o)
    return o


def texte_sur(cible, nom, mot, taille, p, droite, haut, mat, dessus=0.006, **k):
    """Mot couché sur la surface d'une autre pièce."""
    _, _, n, _ = cible.closest_point_on_mesh(b(p))
    n = Vector((n.x, n.z, -n.y))
    d = Vector(droite)
    return texte(nom, mot, taille, poser(cible, p, dessus), d - n * d.dot(n), haut, mat, **k)


def tourne(nom, profil, centre, mat, cotes=40, angle=35):
    """Pièce ronde autour de l'axe x (roue). Profil fermé : (x, rayon). `mat` : nom, ou fonction (côté) -> nom."""
    points, faces, noms = [], [], []
    n = len(profil)
    for i in range(cotes):
        a = 2 * math.pi * i / cotes
        points += [(centre[0] + x, centre[1] + r * math.cos(a), centre[2] + r * math.sin(a)) for x, r in profil]
    for i in range(cotes):
        for j in range(n):
            k, s = (j + 1) % n, (i + 1) % cotes
            faces.append((i * n + j, i * n + k, s * n + k, s * n + j))
            noms.append(mat(j) if callable(mat) else mat)
    return objet(nom, points, faces, noms if callable(mat) else mat, angle)


def joindre(nom, objets):
    with bpy.context.temp_override(active_object=objets[0], object=objets[0], selected_objects=objets,
                                   selected_editable_objects=objets):
        bpy.ops.object.join()
    objets[0].name = nom
    objets[0].data.name = nom
    return objets[0]


def fondre(nom, objets, mat, finesse=0.011, garder=0.3, plis=None):
    """Soude plusieurs formes en une seule peau lisse (tissu, corps). `plis(point) -> mètres` ajoute des plis."""
    o = joindre(nom, objets)
    modifier(o, "REMESH", mode="VOXEL", voxel_size=finesse)
    modifier(o, "SMOOTH", factor=0.5, iterations=8)
    if plis:
        normales = [v.normal.copy() for v in o.data.vertices]
        for v, normale in zip(o.data.vertices, normales):
            v.co += normale * plis((v.co.x, v.co.z, -v.co.y))
    modifier(o, "DECIMATE", ratio=garder)
    o.data.materials.clear()
    o.data.materials.append(MATIERES[mat])
    for f in o.data.polygons:
        f.material_index = 0
    lisser(o, 80)
    return o


def bruit(p, taille):
    return noise.noise(Vector(p) / taille)


def origine(o, p):
    """Déplace le point d'origine de l'objet, sans bouger la forme."""
    d = b(p)
    o.data.transform(Matrix.Translation(-d))
    o.location = d
    return o


def triangles(o):
    return sum(len(f.vertices) - 2 for f in o.data.polygons)
