"""Construit les échappements de l'atelier et les enregistre pour Godot (jeu/moto/visuel/echappements.glb).

    blender --background --python outils/blender/creer_echappements.py -- [--sans-fichier] [--apercu dossier]

Les cotes viennent du catalogue jeu/donnees/pieces.json (écrit par outils/creer_pieces.py) : la 3D et la fiche disent la même chose.
Formes dessinées pour le jeu, sans copier une marque ni une photo. Le pot d'origine est celui de creer_moto.py, coupé en deux.

Objets : origine_tuyau, origine_silencieux, tuyau_<court|long>_<calibre>, <modèle>, <modèle>_chicane.
Les points sont dans le même repère que creer_moto.py. Le jeu donne la couleur selon la matière choisie
(jeu/moto/visuel/echappement_visuel.gd) : ici, « corps », « embout » et « tuyau » sont seulement des noms.
"""
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
import creer_moto as moto
import formes
from formes import b, biseau, courbe, joindre, matiere, objet, origine, peau, triangles, tube

RACINE = Path(__file__).resolve().parents[2]
SORTIE = RACINE / "jeu/moto/visuel/echappements.glb"
CATALOGUE = json.loads((RACINE / "jeu/donnees/pieces.json").read_text(encoding="utf-8"))["echappements"]

CULASSE = Vector((0.0, 0.185, -0.030))           # sortie du moteur, comme sur le pot d'origine
RACCORD = Vector((0.190, 0.250, 0.235))          # le tuyau entre dans le silencieux ici
AXE = Vector((0.050, 0.105, 0.575)).normalized()    # le silencieux monte un peu vers l'arrière
COTE = (Vector((1, 0, 0)) - AXE * AXE.x).normalized()
HAUT = AXE.cross(COTE) * (1 if AXE.cross(COTE).y > 0 else -1)
PATTE_MOTEUR = (0.105, 0.285, 0.500)             # comme sur le pot d'origine : entraxe du vrai inconnu
CONE = 0.055                                     # m, entre le raccord et le corps
SECTIONS = {"rond": (28, 0.5, 0.5), "ovale": (28, 0.40, 0.5), "hexagonal": (6, 0.5, 0.5)}      # côtés, demi-largeur, demi-hauteur


def matieres():
    moto.matieres()
    matiere("corps", "b4b6b8", 0.9, 0.3)
    matiere("embout", "8d8f92", 0.9, 0.35)
    matiere("tuyau", "a3a5a8", 0.9, 0.3)


def anneau(s, rayon, forme="rond", cotes=None):
    """Un tour du silencieux, à `s` mètres du raccord. `rayon` : moitié de la largeur."""
    n, kx, ky = SECTIONS[forme]
    n = cotes or n
    c = RACCORD + AXE * s
    return [tuple(c + COTE * (2 * kx * rayon * math.cos(a)) + HAUT * (2 * ky * rayon * math.sin(a)))
            for a in (2 * math.pi * (i + (0.5 if forme == "hexagonal" else 0)) / n for i in range(n))]


def longueur(points):
    return sum((q - p).length for p, q in zip(points, points[1:]))


def chemin(mm):
    """Le tuyau, du moteur au silencieux. Plus long, il descend et s'écarte davantage."""
    def trace(k):
        return courbe([CULASSE, (0.030 + 0.02 * k, 0.150 - 0.030 * k, -0.045 - 0.060 * k), (0.085 + 0.05 * k, 0.125 - 0.020 * k, 0.010 - 0.075 * k),
                       (0.150 + 0.05 * k, 0.145 - 0.015 * k, 0.110 - 0.020 * k), RACCORD - AXE * 0.045, RACCORD], 7)
    bas, haut = -1.0, 3.0
    for _ in range(30):
        milieu = (bas + haut) / 2
        bas, haut = (milieu, haut) if longueur(trace(milieu)) < mm / 1000 else (bas, milieu)
    points = trace(bas)
    assert abs(longueur(points) - mm / 1000) < 0.002, (mm, longueur(points))
    assert min(p.y for p in points) > 0.075, "le tuyau touche presque le sol"
    return points


def tuyau(sorte, calibre):
    dehors = (calibre / 2 + CATALOGUE["paroi_mm"]) / 1000
    points = chemin(CATALOGUE["tuyaux"][sorte]["mm"])
    sens = (points[1] - points[0]).normalized()
    p = [tube("tube", points, dehors, "tuyau", 14)]
    p.append(tube("bride", [points[0] - sens * 0.002, points[0] + sens * 0.007], dehors + 0.012, "embout", 16))
    for cote in (-1, 1):                         # les deux écrous de la bride (place estimée)
        c = points[0] + Vector((cote * (dehors + 0.010), 0, 0))
        p.append(tube("oreille", [c - sens * 0.002, c + sens * 0.007], 0.011, "embout", 12))
        p.append(tube("ecrou", [c + sens * 0.006, c + sens * 0.014], 0.0065, "metal", 6))
    return joindre(f"tuyau_{sorte}_{calibre}", p)


def derouler(o, long):
    """Coordonnées de texture : u autour du silencieux, v le long (0 au raccord, 1 au bout). Sert au bleu du titane et au carbone."""
    uv = o.data.uv_layers.new(name="UVMap")
    centre = b(RACCORD)
    axe, cote, haut = b(AXE), b(COTE), b(HAUT)
    for face in o.data.polygons:
        tours = []
        for k in face.loop_indices:
            d = o.data.vertices[o.data.loops[k].vertex_index].co - centre
            tours.append((k, math.atan2(d.dot(haut), d.dot(cote)) / (2 * math.pi), d.dot(axe) / long))
        debut = tours[0][1]
        for k, u, v in tours:                    # une face ne traverse jamais toute l'image
            uv.data[k].uv = (u - round(u - debut), v)


def silencieux(m):
    forme, (long, large), (avec, sans) = m["forme"], (x / 1000 for x in m["silencieux"]), (x / 2000 for x in m["sortie"])
    r = large / 2
    debut, fin = CONE, CONE + long
    p = [tube("raccord", [RACCORD - AXE * 0.022, RACCORD + AXE * 0.012], 0.0225, "embout", 18),
         tube("collier", [RACCORD - AXE * 0.014, RACCORD - AXE * 0.004], 0.0255, "metal", 18)]
    n = SECTIONS[forme][0]
    p.append(peau("cone", [anneau(0.0, 0.021, "rond", n) if forme != "hexagonal" else anneau(0.0, 0.021, forme), anneau(debut * 0.55, r * 0.62, forme),
                           anneau(debut, r * 0.95, forme)], "embout", 0))
    corps = peau("corps", [anneau(debut, r * 0.985, forme), anneau(fin, r * 0.985, forme)], "corps", 0)
    p.append(biseau(corps, 0.004) if forme == "hexagonal" else corps)
    for s in (debut, fin - 0.014):               # un cercle à chaque bout du corps
        cercle = peau("cercle", [anneau(s - 0.001, r * 0.99, forme), anneau(s + 0.001, r * 1.015, forme), anneau(s + 0.013, r * 1.015, forme), anneau(s + 0.015, r * 0.99, forme)], "embout", 0)
        p.append(cercle)
        for i in range(6):                       # les rivets
            a = 2 * math.pi * (i + 0.5) / 6
            _, kx, ky = SECTIONS[forme]
            creux = math.cos(math.pi / 6) if forme == "hexagonal" else 1.0
            a -= math.pi / 6 if forme == "hexagonal" else 0
            sens = COTE * (2 * kx * math.cos(a)) + HAUT * (2 * ky * math.sin(a))
            c = RACCORD + AXE * (s + 0.007) + sens * r * creux
            p.append(tube("rivet", [c, c + sens.normalized() * 0.0035], [0.0035, 0.002], "metal", 6))
    p.append(peau("fond", [anneau(fin, r * 0.985, forme), anneau(fin + 0.012, r * 0.86, forme), anneau(fin + 0.013, r * 0.60, forme)], "embout", 0))
    bout = fin + 0.030                           # la canule, ouverte
    p.append(tube("canule", [RACCORD + AXE * (fin + 0.010), RACCORD + AXE * bout], sans + 0.0025, "embout", 24))
    p.append(tube("trou", [RACCORD + AXE * (bout - 0.002), RACCORD + AXE * (bout + 0.0006)], sans, "noir_brillant", 24))
    s = debut + long * 0.42                      # la patte de fixation : un collier et une barre vers le moteur
    p.append(peau("sangle", [anneau(s - 0.011, r, forme), anneau(s - 0.010, r * 1.04, forme), anneau(s + 0.010, r * 1.04, forme), anneau(s + 0.011, r, forme)], "embout", 0))
    appui = RACCORD + AXE * s - COTE * r * 2 * SECTIONS[forme][1] * 0.9
    p.append(tube("patte", [PATTE_MOTEUR, appui], 0.010, "metal", 8))
    p.append(tube("vis", [Vector(PATTE_MOTEUR) - Vector((0.012, 0, 0)), Vector(PATTE_MOTEUR) + Vector((0.012, 0, 0))], 0.014, "metal", 6))
    o = joindre(m["id"], p)
    derouler(o, bout)
    sortie = [o]
    if avec < sans:                              # la chicane bouche une partie de la sortie
        c = [tube("bague", [RACCORD + AXE * (bout - 0.006), RACCORD + AXE * (bout + 0.003)], sans + 0.001, "embout", 24),
             tube("petit_tube", [RACCORD + AXE * bout, RACCORD + AXE * (bout + 0.007)], avec + 0.002, "embout", 20),
             tube("petit_trou", [RACCORD + AXE * (bout + 0.006), RACCORD + AXE * (bout + 0.0076)], avec, "noir_brillant", 20)]
        sortie.append(joindre(m["id"] + "_chicane", c))
    return sortie


def pot_origine():
    """Le pot de creer_moto.py, en deux morceaux."""
    *autres, pieces = moto.moteur()
    for groupe in autres:
        for o in groupe if isinstance(groupe, list) else [o for g in groupe for o in g]:
            bpy.data.objects.remove(o)
    coude = [o for o in pieces if o.name.startswith("coude_pot")]
    return [joindre("origine_tuyau", coude), joindre("origine_silencieux", [o for o in pieces if o not in coude])]


def tuyaux():
    return [tuyau(sorte, c["mm"]) for sorte in CATALOGUE["tuyaux"] for c in CATALOGUE["calibres"]]


REGARD = Vector((1.0, 0.35, 0.45))               # pour regarder.py : d'où l'on regarde (côté droit, un peu de l'arrière)
RECUL_FIN = 2.4


def etapes():
    """Les étapes montrées par regarder.py : (titre, texte, faire, point regardé, distance)."""
    ancien = []

    def scooter():
        avant = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(moto.SORTIE))
        nouveaux = [o for o in bpy.data.objects if o not in avant and o.type == "MESH"]
        for o in nouveaux:
            if o.name.startswith("Echappement"):
                bpy.data.objects.remove(o)
        return [o for o in bpy.data.objects if o not in avant and o.type == "MESH"]

    def origine_montee():
        ancien.extend(pot_origine())
        return ancien

    def demonter():
        for o in ancien:
            bpy.data.objects.remove(o)
        return []

    def modele(numero, couleur, metal, rugosite, ecart):
        def faire():
            m = CATALOGUE["modeles"][numero]
            matiere("corps_" + m["id"], couleur, metal, rugosite)
            pieces = silencieux(m)
            for o in pieces:
                o.location += b(Vector((ecart, 0, 0)))
                for case in o.material_slots:
                    if case.material.name == "corps":
                        case.material = bpy.data.materials["corps_" + m["id"]]
            return pieces
        return faire

    pot, loin = (0.19, 0.30, 0.42), (0.45, 0.30, 0.42)
    return [("Le scooter", "On part du G6 déjà construit, sans son échappement.", scooter, pot, 2.6),
            ("Le pot d'origine", "Il est coupé en deux : le tuyau, et le silencieux. Comme ça, le jeu peut les démonter.", origine_montee, pot, 1.5),
            ("On l'enlève", "Pour monter un nouveau pot, il faut d'abord enlever l'ancien.", demonter, pot, 1.5),
            ("Le tuyau", "Une ligne courbe, puis on lui donne une épaisseur. La bride et ses deux écrous le tiennent au moteur.", lambda: [tuyau("court", 28)], (0.12, 0.16, 0.10), 0.9),
            ("Ligne noire", "Un corps ovale, un cône à l'entrée, des rivets, et une patte vissée au moteur.", modele(0, "1c1c1e", 0.3, 0.5, 0.0), pot, 1.2),
            ("Rond long", "Le même travail, avec un corps rond et plus long. La chicane est la petite bague au bout.", modele(1, "c4c6c8", 0.9, 0.25, 0.26), loin, 1.6),
            ("Hexa bleu", "Un corps à six faces. Le bleu dégradé du titane est ajouté dans le jeu.", modele(2, "3f62b8", 0.85, 0.25, 0.52), loin, 1.9)]


def construire():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    matieres()
    return pot_origine() + tuyaux() + [o for m in CATALOGUE["modeles"] for o in silencieux(m)]


def enregistrer(objets):
    for o in objets:
        print(f"  {o.name:22s} {triangles(o):5d} triangles, {len(o.data.materials)} matières")
    print("  TOTAL", sum(triangles(o) for o in objets))
    bpy.ops.export_scene.gltf(filepath=str(SORTIE), export_format="GLB", export_apply=True, export_yup=True, export_animations=False,
                              export_cameras=False, export_lights=False)


if __name__ == "__main__":
    pieces = construire()
    if "--sans-fichier" not in sys.argv:
        enregistrer(pieces)
    if "--apercu" in sys.argv:
        dossier = sys.argv[sys.argv.index("--apercu") + 1]
        avant = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(moto.SORTIE))
        scooter = [o for o in bpy.data.objects if o not in avant]
        next(o for o in scooter if o.name.startswith("Echappement")).hide_render = True
        moto_apercu = {"origine": ["origine_tuyau", "origine_silencieux"], "noir": ["fosa_noir", "tuyau_court_28"],
                       "rond": ["vorona_rond", "vorona_rond_chicane", "tuyau_long_32"], "bleu": ["tsiory_bleu", "tuyau_long_35"]}
        for nom, vus in moto_apercu.items():
            for o in pieces:
                o.hide_render = o.name not in vus
            sys.argv = [a for a in sys.argv if a not in ("moteur_d", "arriere")] + ["moteur_d"]
            import os
            moto.apercu(pieces, dossier)
            os.replace(f"{dossier}/bl_moteur_d.png", f"{dossier}/pot_{nom}.png")
