"""Construit les modèles du paysage de la piste et les enregistre pour Godot (jeu/monde/piste/paysage.glb).

    blender --background --python outils/blender/creer_paysage.py -- [--apercu dossier]

Peu de modèles : le jeu les répète avec d'autres tailles et d'autres directions (jeu/monde/piste/paysage_3d.gd).
Tout est inventé pour le jeu. La silhouette de la montagne suit seulement l'ambiance d'une photo de route : ce n'est pas un relevé.

Objets : eucalyptus, jeune, touffu, buisson, maison_toit, maison_plate, collines, montagne.
Les points sont écrits comme dans Godot : (x, hauteur, z). Les matières « feuilles », « briques »... sont remplacées dans le jeu.
"""
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from formes import MATIERES, b, bruit, courbe, matiere, triangles

RACINE = Path(__file__).resolve().parents[2]
SORTIE = RACINE / "jeu/monde/piste/paysage.glb"
TEXTURES = RACINE / "jeu/monde/piste/textures"
ECORCE, ECORCE_BAS = "b9ab98", "8a7763"
TOLE, TOLE_ROUILLE, CHAUME = "9a8f86", "8a5a44", "8d7650"
BRIQUE, BRIQUE_CLAIRE = "b67350", "c08760"


def lineaire(couleur, k=1.0):
    return tuple(min(1.0, k * ((c / 255) / 12.92 if c / 255 <= 0.04045 else ((c / 255 + 0.055) / 1.055) ** 2.4)) for c in bytes.fromhex(couleur)) + (1.0,)


def matieres():
    matiere("uni", "ffffff", 0.0, 0.9)
    for nom, image in (("feuilles", "feuilles"), ("briques", "briques"), ("granite", "granite")):
        m = matiere(nom, "ffffff", 0.0, 0.95)
        n = m.node_tree
        t = n.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(str(TEXTURES / f"{image}.png"))
        c = n.nodes.new("ShaderNodeVertexColor")
        fois = n.nodes.new("ShaderNodeMix")
        fois.data_type, fois.blend_type = "RGBA", "MULTIPLY"
        fois.inputs[0].default_value = 1.0
        n.links.new(t.outputs["Color"], fois.inputs[6])
        n.links.new(c.outputs["Color"], fois.inputs[7])
        bsdf = n.nodes["Principled BSDF"]
        n.links.new(fois.outputs[2], bsdf.inputs["Base Color"])
        if nom == "feuilles":
            n.links.new(t.outputs["Alpha"], bsdf.inputs["Alpha"])
    n = MATIERES["uni"].node_tree
    c = n.nodes.new("ShaderNodeVertexColor")
    n.links.new(c.outputs["Color"], n.nodes["Principled BSDF"].inputs["Base Color"])


class Forme:
    """Réunit des morceaux dans un seul objet, avec couleur et place dans l'image pour chaque coin."""

    def __init__(self):
        self.points, self.faces, self.coins, self.mats = [], [], [], []

    def face(self, points, mat, couleurs, uv=None):
        d = len(self.points)
        self.points += [b(p) for p in points]
        self.faces.append(tuple(range(d, d + len(points))))
        couleurs = couleurs if isinstance(couleurs, list) else [couleurs] * len(points)
        self.coins += list(zip(couleurs, uv or [(0, 0)] * len(points)))
        self.mats.append(mat)

    def creer(self, nom, lisse=False):
        mesh = bpy.data.meshes.new(nom)
        mesh.from_pydata(self.points, [], self.faces)
        noms = sorted(set(self.mats))
        for n in noms:
            mesh.materials.append(MATIERES[n])
        c = mesh.color_attributes.new("couleur", "FLOAT_COLOR", "CORNER")
        u = mesh.uv_layers.new(name="UVMap")
        for i, (couleur, uv) in enumerate(self.coins):
            c.data[i].color = couleur
            u.data[i].uv = uv
        for f, n in zip(mesh.polygons, self.mats):
            f.material_index = noms.index(n)
        mesh.color_attributes.active_color = c
        o = bpy.data.objects.new(nom, mesh)
        bpy.context.collection.objects.link(o)
        if lisse:                                # les faces voisines partagent leurs points : la lumière glisse
            import bmesh
            bm = bmesh.new()
            bm.from_mesh(mesh)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
            bm.to_mesh(mesh)
            bm.free()
            mesh.shade_smooth()
        return o


def branche(f, points, r0, r1, cotes=6):
    """Tronc ou branche : un tube qui s'amincit, plus sombre en bas."""
    points = [Vector(p) for p in points]
    anneaux = []
    for i, p in enumerate(points):
        axe = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        u = axe.cross(Vector((0.31, 0.12, 0.94))).normalized()
        v = axe.cross(u)
        r = r0 + (r1 - r0) * i / (len(points) - 1)
        anneaux.append([p + u * (r * math.cos(2 * math.pi * k / cotes)) + v * (r * math.sin(2 * math.pi * k / cotes)) for k in range(cotes)])
    for i in range(len(points) - 1):
        for k in range(cotes):
            q = [anneaux[i][k], anneaux[i][(k + 1) % cotes], anneaux[i + 1][(k + 1) % cotes], anneaux[i + 1][k]]
            teintes = [lineaire(ECORCE_BAS if p.y < 0.8 else ECORCE, 0.75 + 0.25 * math.cos(1.0 * k)) for p in q]
            f.face(q, "uni", teintes)


def feuillage(f, r, centre, rayons, nombre, taille, couleurs):
    """Des petites cartes de feuilles autour d'un centre. Au milieu et en bas elles sont plus sombres."""
    for _ in range(nombre):
        d = Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized() * r.random() ** 0.45
        c = Vector(centre) + Vector((d.x * rayons[0], d.y * rayons[1], d.z * rayons[2]))
        a = r.uniform(0, math.pi)
        u = Vector((math.cos(a), r.uniform(-0.25, 0.25), math.sin(a))).normalized() * taille * r.uniform(0.75, 1.2) / 2
        v = (Vector((0, 1, 0)) + Vector((r.uniform(-0.45, 0.45), 0, r.uniform(-0.45, 0.45)))).normalized() * u.length
        lumiere = 0.52 + 0.30 * d.length + 0.22 * d.y
        teinte = lineaire(r.choice(couleurs), lumiere)
        f.face([c - u - v, c + u - v, c + u + v, c - u + v], "feuilles", teinte, [(0, 0), (1, 0), (1, 1), (0, 1)])


VERTS = ["8a9a5c", "7d8f55", "95a066", "6f8450"]
VERTS_FONCES = ["5f7a42", "6b8248", "55703c"]


def eucalyptus():
    """Grand et maigre : un tronc clair, des bouquets espacés tout en haut. 11 m."""
    r, f = random.Random(3), Forme()
    tronc = courbe([(0, -0.1, 0), (0.15, 2.6, 0.05), (-0.1, 5.4, 0.1), (0.25, 8.0, -0.1), (0.1, 10.0, 0)], 3)
    branche(f, tronc, 0.20, 0.05, 7)
    for h, a, long in ((4.6, 0.4, 1.7), (5.6, 2.7, 1.9), (6.6, 4.6, 1.6), (7.5, 1.4, 1.6), (8.3, 3.6, 1.2)):
        p = min(tronc, key=lambda q: abs(q[1] - h))
        bout = Vector(p) + Vector((math.cos(a) * long, 1.25, math.sin(a) * long))
        branche(f, courbe([p, Vector(p).lerp(bout, 0.5) + Vector((0, -0.12, 0)), bout], 2), 0.06, 0.025, 4)
        feuillage(f, r, bout + Vector((0, 0.2, 0)), (0.95, 0.85, 0.95), 9, 1.15, VERTS)
    feuillage(f, r, (0.1, 9.9, 0), (1.05, 1.25, 1.05), 15, 1.2, VERTS)
    return f.creer("eucalyptus")


def jeune():
    """Mince, avec des feuilles presque jusqu'en bas. 6,5 m."""
    r, f = random.Random(8), Forme()
    for x, z, h in ((-0.12, 0, 6.0), (0.22, 0.12, 5.1)):
        branche(f, courbe([(x, -0.1, z), (x * 1.8, h * 0.45, z), (x * 2.4, h, z * 2)], 3), 0.075, 0.02, 5)
    for i in range(7):
        h = 1.5 + 0.75 * i
        large = 0.95 - 0.09 * i
        feuillage(f, r, (r.uniform(-0.25, 0.25), h, r.uniform(-0.25, 0.25)), (large, 0.6, large), 6, 1.0, VERTS)
    return f.creer("jeune")


def touffu():
    """Un arbre rond et vert foncé, comme ceux des villages. 6 m."""
    r, f = random.Random(14), Forme()
    branche(f, courbe([(0, -0.1, 0), (0.1, 1.2, 0), (0, 2.6, 0.1)], 3), 0.22, 0.13, 6)
    for x, h, z, k in ((0, 4.3, 0, 1.0), (1.2, 3.5, 0.4, 0.8), (-1.1, 3.6, -0.5, 0.85), (0.2, 3.4, 1.2, 0.75), (-0.2, 3.5, -1.2, 0.75)):
        feuillage(f, r, (x, h, z), (1.35 * k, 1.15 * k, 1.35 * k), 11, 1.45, VERTS_FONCES)
    return f.creer("touffu")


def buisson():
    r, f = random.Random(17), Forme()
    for x, z, k in ((0, 0, 1.0), (0.7, 0.3, 0.7), (-0.6, 0.35, 0.75)):
        feuillage(f, r, (x, 0.38 * k, z), (0.75 * k, 0.42 * k, 0.75 * k), 10, 0.85, VERTS_FONCES + ["8a8a50"])
    return f.creer("buisson")


def pave(f, x0, x1, h0, h1, z0, z1, mat, couleur, dessous=False):
    """Une boîte. L'image se répète tous les 2 m."""
    c = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
    for i in range(4):
        (xa, za), (xb, zb) = c[i], c[(i + 1) % 4]
        l = math.hypot(xb - xa, zb - za)
        f.face([(xb, h0, zb), (xa, h0, za), (xa, h1, za), (xb, h1, zb)], mat, couleur, [(l / 2, h0 / 2), (0, h0 / 2), (0, h1 / 2), (l / 2, h1 / 2)])
    f.face([(x, h1, z) for x, z in c][::-1], mat, couleur, [(x / 2, z / 2) for x, z in c][::-1])
    if dessous:
        f.face([(x, h0, z) for x, z in c], mat, couleur)


def ouvertures(f, large, prof, etage):
    """Portes et volets en bois, un peu en relief, sur les deux grands côtés."""
    bois, cadre = lineaire("4f3b30"), lineaire("9c7b5e")
    for z, s in ((prof / 2, 1), (-prof / 2, -1)):
        trous = [(-0.45, 0.0, 0.9, 2.0), (-large * 0.36, 0.95, 0.8, 1.0), (large * 0.24, 0.95, 0.8, 1.0)]
        if etage:
            trous += [(-large * 0.30, 2.95, 0.75, 0.85), (large * 0.14, 2.95, 0.75, 0.85)]
        for x, h, l, haut in trous:
            for marge, sort, couleur in ((0.09, 0.03, cadre), (0.0, 0.05, bois)):
                a, c, bas, y = x - marge, x + l + marge, max(h - marge, 0), h + haut + marge
                p = [(a, bas, z + s * sort), (c, bas, z + s * sort), (c, y, z + s * sort), (a, y, z + s * sort)]
                f.face(p if s > 0 else p[::-1], "uni", couleur)


def maison_toit():
    """Maison haute en brique, toit à deux pentes en chaume ou en tôle rouillée. 6,5 × 4,5 m."""
    f, l, p, h, faite = Forme(), 6.5, 4.5, 4.4, 6.3
    pave(f, -l / 2, l / 2, 0, h, -p / 2, p / 2, "briques", lineaire(BRIQUE))
    for x, s in ((-l / 2, -1), (l / 2, 1)):          # les pignons
        t = [(x, h, p / 2 * s), (x, h, -p / 2 * s), (x, faite, 0)]
        f.face(t, "briques", lineaire(BRIQUE), [(0, h / 2), (p / 2, h / 2), (p / 4, faite / 2)])
    bord, avance = 0.55, 0.45
    for s in (1, -1):
        pente = (faite - h) / (p / 2)
        bas, zb = h - pente * bord, s * (p / 2 + bord)
        dessus = [(-l / 2 - avance, bas + 0.14, zb), (l / 2 + avance, bas + 0.14, zb), (l / 2 + avance, faite + 0.14, 0), (-l / 2 - avance, faite + 0.14, 0)]
        dessous = [(x, y - 0.14, z) for x, y, z in dessus]
        f.face(dessus if s > 0 else dessus[::-1], "uni", [lineaire(CHAUME, 0.8), lineaire(CHAUME, 0.8), lineaire(CHAUME, 1.1), lineaire(CHAUME, 1.1)])
        f.face(dessous[::-1] if s > 0 else dessous, "uni", lineaire(CHAUME, 0.4))
        for i in range(4):
            j = (i + 1) % 4
            if i != 2:
                q = [dessous[i], dessous[j], dessus[j], dessus[i]]
                f.face(q if s > 0 else q[::-1], "uni", lineaire(CHAUME, 0.6))
    ouvertures(f, l, p, True)
    return f.creer("maison_toit")


def maison_plate():
    """Petite maison en brique, toit en tôle à une pente. 5,5 × 4 m."""
    f, l, p, h = Forme(), 5.5, 4.0, 2.7
    pave(f, -l / 2, l / 2, 0, h, -p / 2, p / 2, "briques", lineaire(BRIQUE_CLAIRE))
    for x, s in ((-l / 2, -1), (l / 2, 1)):
        q = [(x, h, p / 2), (x, h, -p / 2), (x, h + 0.65, -p / 2)]
        f.face(q[::-1] if s < 0 else q, "briques", lineaire(BRIQUE_CLAIRE), [(0, 0), (2, 0), (2, 0.3)])
    f.face([(l / 2, h, -p / 2), (-l / 2, h, -p / 2), (-l / 2, h + 0.65, -p / 2), (l / 2, h + 0.65, -p / 2)], "briques", lineaire(BRIQUE_CLAIRE), [(0, 0), (l / 2, 0), (l / 2, 0.3), (0, 0.3)])
    n = 11                                            # la tôle en bandes : quelques-unes sont rouillées
    r = random.Random(5)
    for i in range(n):
        x0, x1 = -l / 2 - 0.3 + (l + 0.6) * i / n, -l / 2 - 0.3 + (l + 0.6) * (i + 1) / n
        z0, z1 = p / 2 + 0.4, -p / 2 - 0.25
        c = lineaire(TOLE_ROUILLE if r.random() < 0.35 else TOLE, r.uniform(0.8, 1.05))
        dessus = [(x0, h - 0.02, z0), (x1, h - 0.02, z0), (x1, h + 0.75, z1), (x0, h + 0.75, z1)]
        f.face(dessus, "uni", c)
        f.face([(x, y - 0.05, z) for x, y, z in dessus][::-1], "uni", lineaire(TOLE, 0.35))
        f.face([(x0, h - 0.07, z0), (x1, h - 0.07, z0), dessus[1], dessus[0]], "uni", lineaire(TOLE, 0.6))
    ouvertures(f, l, p, False)
    return f.creer("maison_plate")


def relief(nom, xs, zs, hauteur, couleur, mat="uni", image=None):
    """Un terrain vu seulement de devant : une grille, une hauteur par point."""
    f = Forme()
    grille = [[Vector((x, hauteur(x, z), z)) for x in xs] for z in zs]
    for i in range(len(zs) - 1):
        for j in range(len(xs) - 1):
            q = [grille[i][j], grille[i][j + 1], grille[i + 1][j + 1], grille[i + 1][j]]
            if max(p.y for p in q) <= -5:
                continue                         # sous le sol : jamais vu
            f.face(q, mat, [couleur(p) for p in q], [image(p) for p in q] if image else None)
    return f.creer(nom, True)


def pas(a, c, n):
    return [a + (c - a) * i / n for i in range(n + 1)]


def dome(x, z, cx, cz, rx, rz, haut, raide):
    """Une masse arrondie : plate au milieu, à pic au bord. `raide` : plus grand = plus à pic."""
    d = math.hypot((x - cx) / rx, (z - cz) / rz)
    return haut * max(0.0, 1 - d ** raide)


def montagne():
    """Le grand dôme de granite : un socle long, un deuxième dôme posé dessus, deux tours rondes à gauche. Un seul maillage."""
    def hauteur(x, z):
        n = 12 * bruit((x, z, 0), 210) + 7 * bruit((x, z, 5), 70)
        socle = dome(x, z, -190, -2350, 1180, 330, 270, 5.0) * (1 - 0.45 * max(0.0, (x - 60) / 930) ** 1.6) * (1 - 0.50 * max(0.0, -(x + 420) / 950) ** 1.3)
        dessus = dome(x, z, -110, -2400, 400, 250, 125, 4.0)
        tours = max(dome(x, z, -1560, -2300, 190, 190, 285, 3.4), dome(x, z, -1330, -2330, 150, 160, 245, 3.0))
        h = max(socle + (dessus if socle > 1 else 0), tours)
        return h + n * min(1, h / 90) - 12

    def couleur(p):
        k = max(0.0, min(1.0, p.y / 330))
        k = k * 0.8 + 0.2 * (0.5 + 0.5 * bruit((p.x, p.y, 9), 160))
        a, c = lineaire("8fa2b4"), lineaire("a9b9c6")          # déjà bleuie par la distance
        return tuple(a[i] + (c[i] - a[i]) * k for i in range(4))
    xs = pas(-1800, -1180, 26) + pas(-1130, 950, 52)
    return relief("montagne", xs, pas(-1990, -2420, 15), hauteur, couleur, "granite", lambda p: (p.x / 900, p.y / 900))


def collines():
    """Les collines sèches devant la montagne. Un seul maillage."""
    def hauteur(x, z):
        k = math.sin(math.pi * max(0.0, min(1.0, (-z - 1150) / 620)))
        bosses = sum(h * math.exp(-((x - cx) / rx) ** 2 - ((z - cz) / 130) ** 2) for cx, cz, rx, h in
                     ((-780, -1480, 210, 62), (-330, -1430, 170, 74), (90, -1520, 230, 40), (620, -1490, 260, 46), (1150, -1450, 230, 60), (-1300, -1460, 260, 56)))
        return bosses + k * (22 + 13 * bruit((x, z, 2), 190) + 5 * bruit((x, z, 7), 60)) - 6

    def couleur(p):
        k = max(0.0, min(1.0, 0.5 + 1.1 * bruit((p.x, p.z, 4), 90) + 0.004 * (p.y - 30)))      # herbe rase en bas, roche en haut
        a, c = lineaire("8b8465"), lineaire("ab9781")
        return tuple(a[i] + (c[i] - a[i]) * k for i in range(4))
    return relief("collines", pas(-1900, 1900, 76), pas(-1130, -1780, 11), hauteur, couleur)


MODELES = [eucalyptus, jeune, touffu, buisson, maison_toit, maison_plate, collines, montagne]
REGARD = Vector((0.35, 0.22, 1.0))               # pour regarder.py : d'où l'on regarde
RECUL_FIN = 22.0


def etapes():
    """Les étapes montrées par regarder.py. Les modèles sont rangés côte à côte ; la montagne est réduite pour tenir à côté."""
    def range_a(modele, x, z=0.0, echelle=1.0):
        def faire():
            o = modele()
            o.location = b(Vector((x, 0, z)))
            o.scale = (echelle,) * 3
            return [o]
        return faire
    return [("L'eucalyptus", "Un tronc clair et mince, cinq branches. Chaque bouquet est fait de petites images de feuilles posées dans tous les sens.", range_a(eucalyptus, 0), (0, 5.5, 0), 17),
            ("Le jeune arbre", "Deux troncs fins, avec des feuilles presque jusqu'en bas.", range_a(jeune, 5), (5, 3.2, 0), 11),
            ("L'arbre du village", "Rond et vert foncé. Le milieu est plus sombre : il paraît épais avec peu de feuilles.", range_a(touffu, 10), (10, 3, 0), 12),
            ("Le buisson", "Le même travail, en tout petit. Le jeu le répète avec d'autres tailles.", range_a(buisson, 14), (14, 0.6, 0), 5),
            ("La maison haute", "Des murs en brique, deux pignons, un toit qui dépasse. Portes et volets sont de simples plaques.", range_a(maison_toit, 20), (20, 3.2, 0), 16),
            ("La petite maison", "Un toit en tôle à une seule pente, avec quelques bandes rouillées.", range_a(maison_plate, 28), (28, 1.6, 0), 12),
            ("Les collines", "Une grille plate que l'on soulève point par point. Ici, elles sont 100 fois plus petites.", range_a(collines, 65, 15, 0.01), (65, 0, 1), 30),
            ("La montagne", "La même méthode : un grand socle, un dôme dessus, deux tours à gauche. Un seul maillage très simple.", range_a(montagne, 65, 15, 0.01), (65, 2, -7), 36)]


def construire():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    matieres()
    return [m() for m in MODELES]


if __name__ == "__main__":
    objets = construire()
    for o in objets:
        print(f"  {o.name:14s} {triangles(o):5d} triangles, {len(o.data.materials)} matières")
    bpy.ops.export_scene.gltf(filepath=str(SORTIE), export_format="GLB", export_yup=True, export_animations=False, export_cameras=False, export_lights=False,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_image_format="NONE")
    print("  fichier", SORTIE.stat().st_size // 1024, "Ko")
