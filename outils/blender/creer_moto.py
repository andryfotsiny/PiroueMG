"""Construit le scooter Kymco G6, puis l'enregistre pour Godot. Le pilote est dans creer_pilote.py.

    blender --background --python outils/blender/creer_moto.py -- [--sans-fichier] [--apercu dossier [vue...]]

Tailles : site officiel (longueur 1,85 m, largeur 0,735 m, empattement 1,26 m, selle 0,785 m).
Mesures générales et moteur : manuel Kymco G6 150. Formes et couleurs : photos de Michel du 30 décembre 2026 (avant, côtés, arrière, compteur, moteur).
Les objets gardent les noms lus par jeu/moto/visuel/moto_visuel.gd.
"""
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).parent))
from formes import (arrondir, b, bande, biseau, boule, bruit, courbe, ecusson, facettes, fondre, joindre, matiere, miroir, nappe, objet, origine,
                    peau, plaque, poser, ressort, texte, texte_sur, tourne, triangles, tube)

RACINE = Path(__file__).resolve().parents[2]
SORTIE = RACINE / "jeu/moto/visuel/scooter_g6.glb"
# Les points sont donnés par rapport à la carrosserie. Entre les roues : 1,26 m (manuel Kymco). Le milieu des
# roues est 5,5 cm devant le zéro : le jeu recule tout le modèle d'autant (DECALAGE dans moto_visuel.gd).
AVANT, ARRIERE = (0, 0.23, -0.685), (0, 0.243, 0.575)    # pneus 110/70-12 et 130/70-12
HAUT_COLONNE = (0, 1.01, -0.36)          # mêmes valeurs que dans moto_visuel.gd
BAISSE = 0.045                           # m : sur les photos 130, 437 et 442, la tête, le guidon et les rétroviseurs sont plus bas
# Points autour desquels les pièces bougent : mêmes valeurs que dans mouvements.gd
PIVOT_MOTEUR = (0, 0.30, 0.05)           # estimé : le moteur et la roue arrière montent ensemble
AMORTISSEUR_BAS, AMORTISSEUR_HAUT = (0, 0.262, 0.672), (0, 0.600, 0.560)
PIVOT_BEQUILLE = (-0.150, 0.180, -0.020)


def matieres():
    matiere("rouge", "a01226", 0.35, 0.26)
    matiere("noir_brillant", "121214", 0.1, 0.22)
    matiere("plastique", "26272a", 0.0, 0.62)
    matiere("gris", "4a4a4c", 0.25, 0.45)
    matiere("pneu", "161617", 0.0, 0.9)
    matiere("jante", "2b2c30", 0.7, 0.4)
    matiere("metal", "a3a5a8", 0.9, 0.35)
    matiere("bleu", "1238b4", 0.3, 0.35)
    matiere("etrier", "c3201b", 0.2, 0.4)
    matiere("feu", "d00d0c", 0.0, 0.15, 0.12)
    matiere("rouge_sombre", "3c0710", 0.2, 0.25)
    matiere("orange", "f07a10", 0.0, 0.25, 0.3)
    matiere("phare", "b9bdbd", 0.55, 0.12, 0.03)
    # Lampes : une matière par lampe, le jeu les allume par leur nom (jeu/moto/visuel/feux_scooter.gd)
    matiere("feu_stop", "4a0a0c", 0.1, 0.25)
    matiere("feu_position", "e9e9e9", 0.0, 0.18)
    matiere("ampoule", "a3a5a8", 0.8, 0.3)
    for nom in ("cligno_avant_gauche", "cligno_avant_droit", "cligno_arriere_gauche", "cligno_arriere_droit"):
        matiere(nom, "20130e", 0.1, 0.22)
    matiere("miroir", "b9c6d2", 1.0, 0.06)
    matiere("cuir", "141518", 0.0, 0.38)                       # le dessus de la selle, plus brillant que les côtés
    matiere("bleu_clair", "3fa4dc", 0.0, 0.4)
    matiere("sticker", "e8402f", 0.0, 0.4)
    matiere("selle", "1a1a1c", 0.0, 0.55)
    matiere("couture", "c08a5a", 0.0, 0.7)
    matiere("casque", "e9e9e9", 0.0, 0.18)
    matiere("argent", "626366", 0.5, 0.36)
    matiere("clair", "a9b1b3", 0.4, 0.35)
    matiere("carbone", "2c2e33", 0.3, 0.35)
    f = matiere("verre_fume", "15141c", 0.0, 0.05)              # transparent ; le jeu le règle
    f.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.45
    matiere("noir_phare", "0c0c0d", 0.1, 0.3)
    v = matiere("verre", "ece6d2", 0.0, 0.05)                   # transparent, un peu jauni comme le vrai ; le jeu le règle
    v.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.10
    matiere("ecran", "8f957f", 0.0, 0.3, 0.35)


# --- Roues -----------------------------------------------------------------------------------------------

def roue(nom, c, disque):
    pneu = [(-0.040, 0.150), (-0.053, 0.172), (-0.055, 0.195), (-0.044, 0.216), (-0.022, 0.2275), (-0.018, 0.2235),
            (-0.014, 0.229), (0.014, 0.229), (0.018, 0.2235), (0.022, 0.2275), (0.044, 0.216), (0.055, 0.195),
            (0.053, 0.172), (0.040, 0.150)]
    jante = [(-0.043, 0.156), (-0.043, 0.146), (-0.025, 0.136), (0.025, 0.136), (0.043, 0.146), (0.043, 0.156)]
    p = [tourne("pneu", pneu, c, "pneu", 48), tourne("jante", jante, c, "jante", 40),
         tourne("moyeu", [(-0.05, 0.0), (-0.05, 0.034), (0.05, 0.034), (0.05, 0.0)], c, "jante", 20)]
    for i in range(5):                                          # cinq branches doubles
        for ecart in (-0.13, 0.13):
            a0, a1 = 2 * math.pi * i / 5, 2 * math.pi * i / 5 + ecart
            chemin = [(c[0], c[1] + r * math.cos(a), c[2] + r * math.sin(a)) for r, a in ((0.028, a0), (0.143, a1))]
            p.append(tube("branche", chemin, [0.017, 0.012], "jante", 8))
    if disque:
        x = 0.064
        p.append(tourne("disque", [(x - 0.002, 0.062), (x - 0.002, 0.100), (x + 0.002, 0.100), (x + 0.002, 0.062)], c, "metal", 40))
        for i in range(5):
            a = 2 * math.pi * i / 5 + 0.3
            p.append(tube("patte", [(x, c[1] + r * math.cos(a), c[2] + r * math.sin(a)) for r in (0.03, 0.068)], 0.009, "etrier", 6))
    o = origine(joindre(nom, p), c)
    if c is ARRIERE:                                            # pneu plus large et plus haut derrière
        for v in o.data.vertices:
            v.co.x *= 1.16
            v.co.y *= 0.243 / 0.229
            v.co.z *= 0.243 / 0.229
    return o


# --- Partie fixe du scooter ------------------------------------------------------------------------------

def profil(z, large, haut, bas, epaule=0.05):
    """Demi-coupe en travers : dessus plat, flanc bombé, dessous."""
    return miroir([(0, haut, z), (large * 0.78, haut, z), (large, haut - epaule, z),
                   (large * 0.95, (haut + bas) / 2 - 0.01, z), (large * 0.72, bas, z), (0, bas, z)])


def coeur():
    """Le centre noir, sous la selle."""
    return [peau("coeur", [profil(-0.05, 0.085, 0.64, 0.37), profil(0.05, 0.115, 0.65, 0.36), profil(0.20, 0.145, 0.69, 0.38), profil(0.40, 0.150, 0.77, 0.50),
                           profil(0.56, 0.148, 0.85, 0.60), profil(0.63, 0.138, 0.858, 0.67), profil(0.675, 0.122, 0.850, 0.68)], "plastique", vives={2: 0.5, 8: 0.5, 4: 0.5, 6: 0.5})]


# Emblème G6 du flanc, relevé sur la photo 157 : place (z, hauteur) de chaque point, à gauche.
BADGE = {"bord": [(0.2057, 0.5876), (0.3102, 0.6442), (0.3163, 0.6386), (0.3224, 0.6541), (0.3897, 0.6897), (0.3883, 0.6711), (0.3752, 0.6377), (0.3425, 0.6193), (0.3321, 0.619), (0.3321, 0.6122), (0.3181, 0.6029), (0.2959, 0.5932), (0.2375, 0.5859)],
         "g": [(0.2112, 0.5898), (0.3085, 0.6412), (0.3154, 0.6232), (0.3277, 0.614), (0.3181, 0.6068), (0.2959, 0.5971), (0.2376, 0.5889)],
         "six": [(0.3146, 0.6289), (0.3242, 0.6503), (0.3881, 0.686), (0.3849, 0.6719), (0.3726, 0.6414), (0.3425, 0.6232)],
         "g1": [(0.272, 0.6109), (0.3102, 0.6423), (0.3163, 0.6223), (0.2899, 0.6194)],
         "g2": [(0.2567, 0.6025), (0.2783, 0.6121), (0.3128, 0.6153), (0.2871, 0.6066)],
         "six1": [(0.332, 0.6401), (0.3372, 0.6488), (0.3866, 0.6738), (0.3833, 0.6672), (0.3415, 0.6452)],
         "s": [(0.3829, 0.6361), (0.3937, 0.6534), (0.431, 0.6806), (0.4074, 0.6482), (0.4226, 0.6496), (0.394, 0.6355)], "trait": [(0.2949, 0.5744), (0.3831, 0.6246), (0.4342, 0.6547), (0.3847, 0.6285)],
         "six2": [(0.3364, 0.6345), (0.3673, 0.6526), (0.3605, 0.641), (0.3451, 0.6319)]}


def la_plus_proche(cibles, p):
    """Celle des pièces dont la surface est la plus près de p."""
    return min(cibles, key=lambda c: (c.closest_point_on_mesh(b(p))[1] - b(p)).length)


def autocollant(cibles, s, place):
    """Le petit « 150 » bleu et son mot rouge, sous l'emblème."""
    e = (0, 0.47 * -s, 0.88 * -s)
    return [texte_sur(la_plus_proche(cibles, place(*lieu)), "sticker", mot, taille, place(*lieu), e, (0, 0.88, -0.47), mat, 0.0020, penche=0.35, gras=0.0006)
            for mot, taille, lieu, mat in (("150", 0.020, (0.3189, 0.5852), "bleu_clair"), ("VVAC", 0.018, (0.359, 0.6169), "sticker"))]


def badge_flanc(cibles, s):
    """La pointe est toujours à gauche du mot : vers l'avant d'un côté, vers l'arrière de l'autre."""
    e, n = Vector((0.88, 0.47)), Vector((-0.47, 0.88))
    def place(z, h):
        if s < 0:
            return (-0.197, h, z)
        q = Vector((z, h)) - Vector(BADGE["bord"][0])
        r = Vector((0.408, 0.684)) - e * q.dot(e) + n * q.dot(n)
        return (0.197, r.y, r.x)
    def forme(nom, mat, bas, haut):
        pts = [place(z, h) for z, h in BADGE[nom]]
        m = len(pts)
        o = objet(nom, [poser(la_plus_proche(cibles, q), q, bas) for q in pts] + [poser(la_plus_proche(cibles, q), q, haut) for q in pts],
                  [tuple(range(m)), tuple(range(m, 2 * m))] + [(i, (i + 1) % m, m + (i + 1) % m, m + i) for i in range(m)], mat, 20)
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(o.data)
        bm.free()
        return o
    return [forme("bord", "noir_brillant", 0.0, 0.0020)] + [forme(nom, "casque", 0.0, 0.0034) for nom in ("g", "six")] + [forme(nom, "noir_brillant", 0.001, 0.0040) for nom in ("g1", "g2", "six1", "six2")] \
        + [forme("s", "sticker", 0.0, 0.0022), forme("trait", "sticker", 0.0, 0.0018)] + autocollant(cibles, s, place)


def flanc(s):
    """Un côté de l'arrière : rouge, vitre fumée, grande lame grise. Points calculés sur les photos 146, 157, 358 et 407."""
    p = []
    def cote(points):
        return [(s * x, h, z) for x, h, z in points]
    def panneau(nom, haut, bas, mat, bombe=0.008, **k):
        p.append(bande(nom, cote(haut), cote(bas), mat, bombe, **k))
        return p[-1]
    # Vitre fumée du côté : elle part en pointe et rejoint celle de derrière
    panneau("fume", [(0.184, 0.720, 0.455), (0.178, 0.795, 0.560), (0.166, 0.842, 0.615), (0.143, 0.872, 0.664)],
            [(0.187, 0.622, 0.450), (0.181, 0.676, 0.535), (0.169, 0.724, 0.618), (0.150, 0.744, 0.675)], "noir_brillant", 0.004)
    # Rouge : l'aile finit en lance sur la vitre, puis le bas du flanc
    aile_rouge = panneau("aile", [(0.120, 0.474, -0.022), (0.146, 0.548, 0.020), (0.162, 0.618, 0.119), (0.170, 0.672, 0.255), (0.174, 0.722, 0.348), (0.180, 0.764, 0.45), (0.179, 0.790, 0.55), (0.169, 0.815, 0.623)],
                         [(0.122, 0.458, -0.020), (0.160, 0.500, 0.070), (0.180, 0.532, 0.150), (0.189, 0.565, 0.260), (0.192, 0.606, 0.390), (0.191, 0.674, 0.484), (0.183, 0.738, 0.570), (0.170, 0.808, 0.625)], "rouge", 0.010)
    bas_rouge = panneau("bas_flanc", [(0.179, 0.546, 0.120), (0.188, 0.562, 0.190), (0.191, 0.584, 0.260), (0.191, 0.632, 0.385)],
            [(0.177, 0.365, 0.085), (0.187, 0.356, 0.140), (0.192, 0.378, 0.205), (0.193, 0.585, 0.392)], "rouge", 0.008)
    panneau("garniture", [(0.121, 0.456, -0.018), (0.154, 0.494, 0.065), (0.172, 0.522, 0.120)], [(0.119, 0.438, -0.015), (0.150, 0.452, 0.050), (0.170, 0.456, 0.108)], "argent", 0.004)
    for i in range(3):
        h = 0.425 - 0.022 * i
        p.append(tube("ouie", cote([(0.112, h, -0.01), (0.150, h - 0.010, 0.060 - 0.006 * i)]), 0.007, "noir_brillant", 6, 0.6))
    # Grande lame grise, finie en pointe, et son filet clair
    panneau("lame", [(0.195, 0.374, 0.215), (0.197, 0.480, 0.310), (0.194, 0.575, 0.392), (0.190, 0.648, 0.484), (0.178, 0.698, 0.586), (0.154, 0.748, 0.674)],
            [(0.191, 0.350, 0.196), (0.195, 0.376, 0.270), (0.191, 0.464, 0.395), (0.184, 0.540, 0.490), (0.172, 0.616, 0.568), (0.153, 0.728, 0.666)], "argent", 0.008)
    p.append(tube("filet_flanc", courbe(cote([(0.194, 0.650, 0.478), (0.183, 0.699, 0.586), (0.155, 0.751, 0.676)]), 5), [0.003] + [0.0065] * 9 + [0.005], "clair", 6, 0.7))
    # Fourchette grise : elle revient vers la bavette, avec son bord clair et son creux noir
    panneau("fourchette", [(0.180, 0.622, 0.530), (0.172, 0.656, 0.590), (0.157, 0.672, 0.630), (0.132, 0.656, 0.667), (0.104, 0.640, 0.698)],
            [(0.180, 0.575, 0.530), (0.172, 0.592, 0.590), (0.157, 0.604, 0.635), (0.132, 0.602, 0.682), (0.104, 0.592, 0.712)], "argent", 0.003)
    panneau("creux", [(0.183, 0.624, 0.550), (0.177, 0.640, 0.595), (0.164, 0.648, 0.628)], [(0.183, 0.606, 0.550), (0.177, 0.618, 0.595), (0.163, 0.642, 0.632)], "noir_brillant", 0.001)
    panneau("bord_clair", [(0.161, 0.682, 0.634), (0.136, 0.667, 0.670), (0.112, 0.653, 0.704)], [(0.150, 0.664, 0.640), (0.124, 0.647, 0.678), (0.099, 0.630, 0.708)], "clair", 0.0)
    return p + badge_flanc([aile_rouge, bas_rouge], s)


def aileron():
    """La poignée du passager et son dessus, épais, creusé en V derrière. Bout calculé sur les photos 146, 157 et 358."""
    p = []
    # Chaque coupe : dehors en haut, dedans en haut, dedans en bas, dehors en bas
    coupes = [((0.184, 0.706, 0.346), 0.016, 0.022), ((0.198, 0.752, 0.392), 0.026, 0.048), ((0.203, 0.800, 0.455), 0.030, 0.054), ((0.199, 0.857, 0.555), 0.031, 0.052),
              ((0.181, 0.914, 0.668), 0.034, 0.050), ((0.147, 0.948, 0.745), 0.042, 0.046), ((0.104, 0.968, 0.796), 0.046, 0.038), ((0.075, 0.977, 0.815), 0.040, 0.027)]
    for s in (-1, 1):
        anneaux = []
        for (x, h, z), large, haut in coupes:
            anneaux.append([(s * (x - 0.006), h, z), (s * (x - large), h - 0.003, z - 0.010), (s * (x - large + 0.006), h - haut, z - 0.008), (s * (x - 0.004), h - haut, z), (s * x, h - 0.010, z)])
        p.append(peau("poignee", anneaux, "rouge", 1, vives={0: 0.6, 3: 0.7, 4: 0.5}))
    # Dessus : il descend vers la selle au milieu et laisse un trou de chaque côté
    p.append(nappe("plateau", [[(0, 0.898, 0.640), (0.040, 0.899, 0.640), (0.075, 0.898, 0.645), (0.088, 0.896, 0.655)],
                               [(0, 0.922, 0.702), (0.040, 0.926, 0.703), (0.078, 0.928, 0.706), (0.098, 0.928, 0.716)],
                               [(0, 0.937, 0.752), (0.040, 0.944, 0.752), (0.085, 0.950, 0.752), (0.128, 0.950, 0.752)],
                               [(0, 0.953, 0.812), (0.034, 0.964, 0.814), (0.066, 0.975, 0.815), (0.076, 0.974, 0.812)]], "rouge", {0: 0.7}, 0.010))
    p.append(nappe("dessous", [[(0, 0.908, 0.813), (0.034, 0.927, 0.810), (0.066, 0.946, 0.808), (0.076, 0.948, 0.808)],
                               [(0, 0.904, 0.785), (0.040, 0.913, 0.782), (0.080, 0.922, 0.776), (0.110, 0.926, 0.768)],
                               [(0, 0.896, 0.740), (0.040, 0.898, 0.735), (0.080, 0.900, 0.722), (0.100, 0.900, 0.705)]], "rouge_sombre", {0: 0.7}, 0.006))
    return p


def feu_arriere():
    """Le feu en V dans la tranche de l'aileron : cadre noir, bande claire en haut, onze petites lampes."""
    haut = [(0, 0.955, 0.822), (0.034, 0.965, 0.823), (0.068, 0.976, 0.823)]
    milieu = [(0, 0.938, 0.834), (0.034, 0.952, 0.831), (0.067, 0.966, 0.826)]
    bas = [(0, 0.912, 0.820), (0.034, 0.931, 0.817), (0.066, 0.951, 0.813)]
    def vers(a, c, k):
        return [tuple(Vector(u).lerp(Vector(v), k)) for u, v in zip(a, c)]
    def recule(l, d):
        return [(x, h, z - d) for x, h, z in l]
    p = [nappe("cadre_feu", [recule(haut, 0.003), recule(milieu, 0.005), recule(bas, 0.003)], "noir_phare", {0: 1.0}, 0.008, 1)]
    def dedans(l, k=0.93):
        return [(x * k, h - 0.0005 * (x > 0.05), z) for x, h, z in l]
    p.append(nappe("feu_central", [dedans(vers(haut, milieu, 0.12)), dedans(vers(haut, milieu, 0.6)), dedans(vers(milieu, bas, 0.12))], "feu", {0: 1.0}, 0.004, 1))
    p.append(nappe("feu_bas", [dedans(vers(milieu, bas, 0.10)), dedans(vers(milieu, bas, 0.5)), dedans(vers(milieu, bas, 0.90))], "rouge_sombre", {0: 1.0}, 0.003, 1))
    feu = p[-1]
    for i in range(-5, 6):
        t = abs(i) / 5 * 0.90
        q = Vector(vers(milieu, bas, 0.52)[0]).lerp(Vector(vers(milieu, bas, 0.52)[2]), t)
        p.append(boule("led", poser(feu, (math.copysign(q.x, i), q.y, q.z + 0.004), 0.0008), (0.0036, 0.0036, 0.0022), "feu_stop", 8))
    return p


def bloc_fume():
    """Derrière : bordure rouge, grande vitre fumée au bas en W, clignotants dedans, joues grises dessous."""
    p = []
    for s in (-1, 1):
        def cote(points):
            return [(s * x, h, z) for x, h, z in points]
        p.append(bande("bordure", cote([(0.187, 0.775, 0.470), (0.184, 0.818, 0.565), (0.165, 0.864, 0.635), (0.120, 0.894, 0.715), (0.060, 0.905, 0.770), (-0.004, 0.907, 0.786)]),
                       cote([(0.187, 0.735, 0.475), (0.182, 0.796, 0.566), (0.163, 0.846, 0.637), (0.118, 0.880, 0.717), (0.060, 0.893, 0.772), (-0.004, 0.896, 0.788)]), "rouge", 0.003, epais=0.012))
    p.append(nappe("vitre", [[(0, 0.897, 0.790), (0.056, 0.893, 0.776), (0.108, 0.882, 0.728), (0.144, 0.866, 0.664)],
                             [(0, 0.846, 0.773), (0.060, 0.844, 0.762), (0.114, 0.834, 0.722), (0.150, 0.822, 0.666)],
                             [(0, 0.785, 0.743), (0.056, 0.782, 0.736), (0.106, 0.786, 0.708), (0.152, 0.778, 0.672)],
                             [(0, 0.727, 0.712), (0.050, 0.704, 0.692), (0.083, 0.765, 0.711), (0.151, 0.749, 0.673)]], "noir_brillant", {0: 0.3, 1: 0.9, 2: 0.9}, 0.006, 1))
    vitre = p[-1]
    def trait(points, rayon=0.0016, mat="gris", n=4):
        p.append(tube("trait_vitre", [poser(vitre, q, 0.0006) for q in courbe(points, n)], rayon, mat, 5))
    trait([(-0.052, 0.880, 0.79), (-0.030, 0.835, 0.79), (0.030, 0.835, 0.79), (0.052, 0.880, 0.79)])
    trait([(-0.030, 0.835, 0.79), (-0.022, 0.800, 0.77), (0, 0.782, 0.76), (0.022, 0.800, 0.77), (0.030, 0.835, 0.79)])
    for s in (-1, 1):                                           # clignotants derrière la vitre
        trait([(s * 0.066, 0.886, 0.78), (s * 0.072, 0.835, 0.76), (s * 0.070, 0.775, 0.74)])
        haut, bas = [[(s * x, h, z) for x, h, z in l] for l in (((0.082, 0.870, 0.755), (0.100, 0.865, 0.735), (0.116, 0.857, 0.715)), ((0.082, 0.802, 0.740), (0.104, 0.800, 0.722), (0.122, 0.794, 0.704)))]
        p.append(bande("cligno", haut, bas, "cligno_arriere_" + ("droit" if s > 0 else "gauche"), 0.003, cible=vitre))
    w = [(0.151, 0.749, 0.675), (0.083, 0.765, 0.713), (0.050, 0.704, 0.694)]
    p.append(tube("bord_w", [(-x, h, z) for x, h, z in w] + [(0, 0.727, 0.714)] + w[::-1], 0.0028, "gris", 5))
    p.append(nappe("joues", [[(0, 0.729, 0.703), (0.050, 0.706, 0.684), (0.084, 0.768, 0.706), (0.153, 0.752, 0.671)],
                             [(0, 0.690, 0.690), (0.052, 0.682, 0.680), (0.095, 0.708, 0.690), (0.147, 0.700, 0.652)],
                             [(0, 0.640, 0.680), (0.052, 0.640, 0.678), (0.095, 0.640, 0.680), (0.135, 0.640, 0.648)]], "gris", {1: 0.9, 2: 0.9}, 0.006, 1))
    return p


def bavette():
    """Bec noir sous la vitre, puis longue bavette en pointe avec son support de plaque."""
    def z(h):
        return 0.735 + (0.645 - h) * 0.515
    # Bec : large en haut, il finit en bout coupé
    p = [peau("bec", [[(-x0, h0 - 0.006, z0), (-x0 * 0.78, h0 + 0.012, z0), (-x0 * 0.56, h0 + 0.004, z0), (x0 * 0.56, h0 + 0.004, z0), (x0 * 0.78, h0 + 0.012, z0), (x0, h0 - 0.006, z0), (x0 * 0.92, h1, z0 - 0.02), (-x0 * 0.92, h1, z0 - 0.02)]
                      for x0, h0, z0, h1 in ((0.123, 0.702, 0.665, 0.640), (0.100, 0.686, 0.718, 0.616), (0.068, 0.654, 0.764, 0.598), (0.037, 0.624, 0.794, 0.592))],
              "plastique", 0)]
    biseau(p[0], 0.004)
    demi = [(0.118, 0.645), (0.112, 0.560), (0.092, 0.480), (0.086, 0.440), (0.101, 0.405), (0.082, 0.345), (0.045, 0.300), (0, 0.272)]
    contour = [(x, h, z(h)) for x, h in demi] + [(-x, h, z(h)) for x, h in reversed(demi) if x > 0]
    p.append(plaque("bavette", contour, 0.024, "plastique", 0.006))
    for s in (-1, 1):                                           # nervures et pattes percées
        p.append(tube("nervure", [(s * x, h, z(h) + 0.012) for x, h in ((0.080, 0.635), (0.076, 0.52), (0.066, 0.43), (0.056, 0.37))], 0.007, "plastique", 8, 0.6))
        p.append(biseau(objet("patte", *pave((s * 0.082, 0.555, z(0.555) + 0.018), (0.024, 0.011, 0.012)), "plastique"), 0.004))
        p.append(objet("fente", *pave((s * 0.082, 0.555, z(0.555) + 0.029), (0.014, 0.0045, 0.002)), "noir_brillant"))
    relief = [(0.058, 0.60), (0.050, 0.545), (0.022, 0.505), (0, 0.495)]
    p.append(plaque("relief", [(x, h, z(h) + 0.012) for x, h in relief] + [(-x, h, z(h) + 0.012) for x, h in reversed(relief) if x > 0], 0.012, "plastique", 0.004))
    p.append(biseau(objet("support", *pave((0, 0.345, z(0.345) + 0.026), (0.054, 0.018, 0.018)), "plastique"), 0.005))
    for s in (-1, 1):
        p.append(tube("vis", [(s * 0.026, 0.343, z(0.345) + 0.040), (s * 0.026, 0.343, z(0.345) + 0.046)], 0.005, "noir_brillant", 8))
    # Garde-boue intérieur au ras du pneu
    arc = []
    for i in range(9):
        a = math.radians(-35 + 120 * i / 8)
        arc.append([(x, 0.243 + rr * math.cos(a), ARRIERE[2] + rr * math.sin(a)) for x, rr in ((-0.074, 0.244), (-0.072, 0.266), (0, 0.277), (0.072, 0.266), (0.074, 0.244), (0, 0.270))])
    return p, [peau("garde_boue_arriere", arc, "plastique", 1)]


def selle():
    """Contour calculé sur les photos 157 et 407 : assise creuse, dossier qui monte, dos droit."""
    # z, demi-largeur, dessus, couture du côté, bas
    coupes = [(-0.150, 0.070, 0.730, 0.708, 0.655), (-0.110, 0.106, 0.768, 0.742, 0.620), (0.0, 0.130, 0.787, 0.764, 0.610), (0.10, 0.145, 0.800, 0.775, 0.615), (0.20, 0.153, 0.822, 0.788, 0.645),
              (0.258, 0.155, 0.847, 0.806, 0.685), (0.300, 0.153, 0.892, 0.836, 0.710), (0.345, 0.151, 0.920, 0.857, 0.735), (0.440, 0.148, 0.943, 0.889, 0.785), (0.530, 0.139, 0.960, 0.915, 0.825),
              (0.592, 0.121, 0.968, 0.932, 0.860), (0.628, 0.100, 0.957, 0.937, 0.880), (0.640, 0.090, 0.938, 0.922, 0.888)]
    siege = peau("selle", [miroir([(0, t, z), (l * 0.60, t - 0.004, z), (l * 0.93, c, z), (l, c - 0.030, z), (l * 0.97, b_, z), (0, b_, z)]) for z, l, t, c, b_ in coupes], lambda i, j: "cuir" if j in (0, 1, 8, 9) else "selle", vives={2: 0.75, 8: 0.75, 4: 0.5, 6: 0.5})
    p = [siege]
    def fil(points, rayon, mat, n=8):
        p.append(tube("couture", [poser(siege, q, 0.0010) for q in courbe(points, n)], rayon, mat, 5))
    # Jonc clair : le tour du dossier, puis le travers qui descend des deux côtés
    tour = [(l * 0.93, c, z) for z, l, t, c, b_ in coupes[6:12]]
    fil([(-x, h, z) for x, h, z in tour] + [(0, 0.948, 0.640)] + tour[::-1], 0.0032, "couture", 5)
    fil([(-0.158, 0.690, 0.206), (-0.156, 0.767, 0.240), (-0.142, 0.836, 0.300), (-0.085, 0.905, 0.312), (0, 0.908, 0.316), (0.085, 0.905, 0.312), (0.142, 0.836, 0.300), (0.156, 0.767, 0.240), (0.158, 0.690, 0.206)], 0.0032, "couture", 5)
    for i in range(7):                                          # surpiqûres de l'assise, penchées vers l'avant
        z = -0.075 + 0.042 * i
        fil([(-0.112, 0.80, z + 0.022), (0, 0.83, z), (0.112, 0.80, z + 0.022)], 0.0019, "noir_brillant", 5)
    for i in range(6):                                          # dossier : en pointe
        z = 0.345 + 0.046 * i
        fil([(-0.108, 0.97, z + 0.040), (-0.050, 1.0, z + 0.012), (0, 1.0, z), (0.050, 1.0, z + 0.012), (0.108, 0.97, z + 0.040)], 0.0019, "noir_brillant", 4)
    for s in (-1, 1):
        d = (0, 0.42, 1) if s < 0 else (0, -0.42, -1)
        p.append(texte_sur(siege, "selle_mot", "KYMCO", 0.040, (s * 0.16, 0.822, 0.370), d, (0, 1, 0), "plastique", 0.0015))
    return p


def plancher():
    def coupe(z, large, haut, bas):
        return miroir([(0, haut, z), (large * 0.85, haut, z), (large, haut - 0.012, z), (large * 0.95, bas + 0.02, z), (large * 0.7, bas, z), (0, bas, z)])
    fond = peau("plancher", [coupe(-0.43, 0.150, 0.375, 0.27), coupe(-0.36, 0.178, 0.368, 0.24), coupe(-0.12, 0.186, 0.368, 0.225),
                           coupe(0.06, 0.165, 0.40, 0.24), coupe(0.16, 0.130, 0.43, 0.27)], "plastique", vives={1: 0.5, 9: 0.5})
    p = [fond]
    for s in (-1, 1):
        p.append(bande("bas_rouge", [(s * 0.180, 0.285, -0.440), (s * 0.195, 0.330, -0.25), (s * 0.197, 0.348, -0.02), (s * 0.190, 0.366, 0.12), (s * 0.190, 0.366, 0.20)],
                       [(s * 0.150, 0.200, -0.425), (s * 0.176, 0.190, -0.27), (s * 0.184, 0.225, -0.10), (s * 0.182, 0.290, 0.06), (s * 0.188, 0.345, 0.195)], "rouge", 0.008))
        p.append(tube("ouie_basse", [(s * 0.193, 0.268, -0.30), (s * 0.197, 0.285, -0.16)], [0.004, 0.009], "noir_brillant", 6, 0.6))
        for i in range(4):                                      # rainures du plancher
            x = s * (0.045 + 0.030 * i)
            p.append(tube("rainure", [(x, 0.369, -0.33), (x, 0.369, -0.10)], 0.004, "noir_brillant", 6))
    return p


# Le nez : 20 points calculés en 3D sur les photos 130, 437 et 442 (écart de 1 à 5 pixels), côté droit.
NEZ = {
    "c0": (0, 0.846, -0.564), "c1": (0, 0.790, -0.618), "c2": (0, 0.715, -0.690), "c3": (0, 0.655, -0.748), "c4": (0, 0.618, -0.791), "c5": (0, 0.500, -0.880), "c6": (0, 0.392, -0.938),
    "k0": (0.125, 0.829, -0.541), "k1": (0.106, 0.788, -0.592), "k2": (0.086, 0.715, -0.674), "k3": (0.072, 0.652, -0.738), "k4": (0.066, 0.620, -0.766), "k5": (0.044, 0.503, -0.860), "k6": (0.026, 0.404, -0.926),
    "a0": (0.163, 0.826, -0.534), "a1": (0.138, 0.782, -0.572), "a2": (0.109, 0.712, -0.650), "a3": (0.086, 0.650, -0.728),
    "e0": (0.177, 0.828, -0.502), "e1": (0.181, 0.732, -0.552), "e2": (0.130, 0.672, -0.664), "e3": (0.077, 0.611, -0.768), "e4": (0.053, 0.500, -0.852), "e5": (0.033, 0.407, -0.920),
}


def face_avant():
    """Le grand panneau rouge : arête au milieu, pli étroit, puis facette haute où se pose l'emblème."""
    faces = ["c0 k0 k1 c1", "c1 k1 k2 c2", "c2 k2 k3 c3", "c3 k3 k4 c4", "c4 k4 k5 c5", "c5 k5 k6 c6", "k0 a0 a1 k1", "k1 a1 a2 k2", "k2 a2 a3 k3", "k3 a3 e3 k4",
             "a0 e0 e1 a1", "a1 e1 e2 a2", "a2 e2 e3 a3", "k4 e3 e4 k5", "k5 e4 e5 k6"]
    face = facettes("face", NEZ, faces, "rouge", ["c0 c1 c2 c3 c4 c5 c6", "k0 k1 k2 k3 k4 k5 k6", "a0 a1 a2 a3 e3", "c0 k0 a0 e0 e1 e2 e3 e4 e5 k6 c6"], 2, 0.95, 0.007, 16)
    p = [face]
    # Emblème G6, à gauche seulement, comme sur le vrai : dessin relevé sur la photo 437, posé sur la facette
    c = [-0.33620, 0.66750, -1.19766]
    r = [(-0.88674, -0.31048, 0.34250), (0.27694, -0.95001, -0.14419), (0.37014, -0.03301, 0.92839)]
    def sur_face(x, y, dessus):
        u, v = 160 + x / 1.2 - 750, 540 + y / 1.2 - 1000
        d = Vector([r[0][k] * u / 1357 + r[1][k] * v / 1357 + r[2][k] for k in range(3)])
        touche, q, n, _ = face.ray_cast(b(c), b(d).normalized())
        if not touche:
            return poser(face, Vector(c) + d * 0.72, dessus)
        q = q + n * dessus
        return (q.x, q.z, -q.y)
    contour = [(630, 405), (720, 240), (745, 212), (738, 180), (795, 105), (815, 150), (830, 195), (820, 225), (785, 236), (800, 262), (780, 300), (740, 340)]
    mx, my = sum(q[0] for q in contour) / 12, sum(q[1] for q in contour) / 12
    def dessin(nom, pts, mat, bas, haut, k=1.0):
        pts = [(mx + (x - mx) * k, my + (y - my) * k) for x, y in pts]
        n = len(pts)
        o = objet(nom, [sur_face(x, y, bas) for x, y in pts] + [sur_face(x, y, haut) for x, y in pts], [tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], mat, 20)
        p.append(o)
    dessin("emblème_bord", contour, "noir_brillant", -0.001, 0.0025, 1.07)
    dessin("emblème", contour, "metal", 0.001, 0.0045)
    dessin("emblème_6", [(800, 138), (814, 180), (793, 212), (768, 204)], "noir_brillant", 0.003, 0.0052)
    dessin("emblème_g", [(698, 322), (726, 262), (776, 254), (764, 288)], "noir_brillant", 0.003, 0.0052)
    return p


def ecusson_avant():
    """La plaque en carbone, son bord noir et le logo."""
    bord = {"t": (0, 0.852, -0.579), "1": (0.112, 0.833, -0.547), "2": (0.076, 0.793, -0.606), "3": (0.057, 0.730, -0.680), "4": (0.039, 0.666, -0.748), "5": (0, 0.628, -0.787)}
    axe = {"m1": (0, 0.808, -0.625), "m2": (0, 0.732, -0.702), "m3": (0, 0.672, -0.757)}
    def dedans(n, h, z, k=0.80):
        x, hh, zz = bord[n]
        return (x * k, hh + (h - hh) * (1 - k) * 0.5, zz + (z - zz) * (1 - k) - 0.002)
    pts = dict(bord, **axe, i1=(0.088, 0.834, -0.558), i2=dedans("2", 0.79, -0.645), i3=dedans("3", 0.73, -0.704), i4=dedans("4", 0.672, -0.757, 0.72), i5=(0, 0.643, -0.780))
    faces = ["t i1 i2 m1", "m1 i2 i3 m2", "m2 i3 i4 m3", "m3 i4 i5", "1 2 i2 i1", "2 3 i3 i2", "3 4 i4 i3", "4 5 i5 i4", "t 1 i1"]
    mats = ["carbone"] * 4 + ["noir_brillant"] * 4 + ["carbone"]
    p = [facettes("carbone", pts, faces, mats, ["t m1 m2 m3 i5 5", "i1 i2 i3 i4 i5", "t 1 2 3 4 5"], 0, 1.0, 0.007, 16)]
    logo = (0, 0.805, -0.6325)
    p.append(boule("logo", logo, (0.027, 0.0120, 0.0075), "etrier", 18))
    p.append(texte("logo_k", "K", 0.019, (0, logo[1] + 0.0045, logo[2] - 0.0068), (-1, 0, 0), (0, 1, 0.5), "casque", 0.0, 0.001))
    return p


# Optique : bord du haut et bord du bas, de l'arrière vers le bout
OPTIQUE = ([(0.178, 0.721, -0.573), (0.133, 0.667, -0.668), (0.081, 0.606, -0.770), (0.064, 0.532, -0.828), (0.049, 0.458, -0.879)],
           [(0.180, 0.690, -0.580), (0.174, 0.614, -0.668), (0.154, 0.580, -0.718), (0.101, 0.515, -0.803), (0.050, 0.452, -0.880)])


def optique(s):
    """Un verre fumé devant un fond noir : feu de jour avec ses petites lampes, lame claire et clignotant."""
    haut, bas = courbe(OPTIQUE[0], 6), courbe(OPTIQUE[1], 6)
    def dans(u, v, fond=0.0):
        """u : 0 à l'arrière, 1 au bout. v : 0 en haut, 1 en bas. fond : m derrière le verre."""
        a = min(u * (len(haut) - 1), len(haut) - 1.001)
        k = int(a)
        m = haut[k].lerp(haut[k + 1], a - k).lerp(bas[k].lerp(bas[k + 1], a - k), v)
        m.x += 0.011 * math.sin(math.pi * v) - 0.75 * fond
        m.z += 0.65 * fond - 0.004 * math.sin(math.pi * v)
        return (s * m.x, m.y, m.z)
    def ruban(nom, mat, points, fond, epais=0.0):
        """points : (u, v du haut, v du bas)"""
        n = len(points)
        o = objet(nom, [dans(u, v0, fond) for u, v0, _ in points] + [dans(u, v1, fond - epais) for u, _, v1 in points], [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)], mat, 40)
        if sum(f.normal.dot(b((s, 0.2, -1))) * f.area for f in o.data.polygons) < 0:
            o.data.flip_normals()
        return o
    def grille(nom, mat, fond, nu=16, nv=6):
        o = objet(nom, [dans(i / nu, k / nv, fond * min(1, 6 * (k / nv) * (1 - k / nv) + 0.15)) for k in range(nv + 1) for i in range(nu + 1)],
                  [(k * (nu + 1) + i, k * (nu + 1) + i + 1, (k + 1) * (nu + 1) + i + 1, (k + 1) * (nu + 1) + i) for k in range(nv) for i in range(nu)], mat, 30)
        if sum(f.normal.dot(b((s, 0.2, -1))) * f.area for f in o.data.polygons) < 0:
            o.data.flip_normals()
        return o
    p = [grille("fond_optique", "noir_phare", 0.022)]
    p.append(ruban("lame", "clair", [(0.34, 0.03, 0.05), (0.42, 0.04, 0.16), (0.52, 0.05, 0.24), (0.62, 0.06, 0.26), (0.70, 0.08, 0.20), (0.74, 0.10, 0.12)], 0.006))
    milieu = [(0.03, 0.10, 0.20), (0.15, 0.10, 0.22), (0.30, 0.10, 0.24), (0.42, 0.20, 0.34), (0.55, 0.28, 0.44), (0.68, 0.30, 0.50), (0.76, 0.24, 0.55), (0.88, 0.22, 0.60), (0.97, 0.30, 0.62)]
    p.append(ruban("feu_jour", "feu_position", milieu, 0.008, 0.002))
    for i in range(12):                                         # petites lampes le long du feu de jour
        u = 0.06 + 0.86 * i / 11
        k = next(q for q in range(len(milieu) - 1) if milieu[q + 1][0] >= u)
        f = (u - milieu[k][0]) / (milieu[k + 1][0] - milieu[k][0])
        v = (1 - f) * sum(milieu[k][1:]) / 2 + f * sum(milieu[k + 1][1:]) / 2
        p.append(boule("lampe", dans(u, v, 0.006), (0.0034, 0.0034, 0.0026), "gris", 6))
    nom = "cligno_avant_" + ("droit" if s > 0 else "gauche")
    p.append(ruban("clignotant", nom, [(0.36, 0.50, 0.66), (0.44, 0.52, 0.80), (0.52, 0.56, 0.84), (0.58, 0.62, 0.80)], 0.012))
    p.append(grille("verre_fume", "verre_fume", 0.0))
    for ligne in (haut, bas):                                   # joint noir tout autour
        p.append(tube("joint", [(s * q.x, q.y, q.z) for q in ligne], 0.0032, "noir_phare", 5))
    return p


def aile(s):
    """Le côté du nez : bande argentée, aile rouge avec son pli, puis le bas qui passe au-dessus de la roue."""
    def cote(points):
        return [(s * x, h, z) for x, h, z in points]
    p = [bande("bande_argent", cote([(0.178, 0.640, -0.630), (0.176, 0.610, -0.668), (0.155, 0.575, -0.721), (0.102, 0.510, -0.806), (0.051, 0.447, -0.883), (0.035, 0.410, -0.919)]),
               cote([(0.180, 0.630, -0.628), (0.179, 0.604, -0.660), (0.146, 0.550, -0.740), (0.106, 0.490, -0.818), (0.067, 0.431, -0.896), (0.041, 0.400, -0.918)]), "clair", 0.002)]
    pts = {"h": (0.181, 0.652, -0.532), "i1": (0.183, 0.606, -0.655), "i2": (0.149, 0.549, -0.742), "i3": (0.109, 0.489, -0.820), "i4": (0.069, 0.430, -0.898),
           "p1": (0.194, 0.598, -0.592), "p2": (0.193, 0.548, -0.662), "p3": (0.168, 0.497, -0.742), "p4": (0.122, 0.455, -0.815), "b4": (0.064, 0.413, -0.894), "b3": (0.114, 0.436, -0.816),
           "b2": (0.160, 0.466, -0.742), "b1": (0.184, 0.498, -0.668)}
    faces = ["h i1 p2 p1", "i1 i2 p3 p2", "i2 i3 p4 p3", "i3 i4 b4 p4", "p4 b4 b3", "p3 p4 b3 b2", "p2 p3 b2 b1", "p1 p2 b1"]
    o = facettes("aile", pts, faces, "rouge", ["h i1 i2 i3 i4 b4", "h p1 p2 p3 p4 b4", "b4 b3 b2 b1 p1"], 2, 0.9, 0.006, 20)
    bm = bmesh.new()                                            # `facettes` fait les deux côtés : on garde celui-ci
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.x * s < 0], context="VERTS")
    bm.to_mesh(o.data)
    bm.free()
    p.append(o)
    p.append(bande("arche", cote([(0.192, 0.575, -0.596), (0.191, 0.500, -0.545), (0.189, 0.425, -0.490), (0.186, 0.355, -0.440), (0.183, 0.300, -0.400)]),
                   cote([(0.166, 0.470, -0.725), (0.170, 0.438, -0.640), (0.164, 0.365, -0.560), (0.157, 0.280, -0.490), (0.152, 0.200, -0.424)]), "rouge", 0.006, epais=0.010))
    return p


def tablier():
    """L'intérieur noir qui tient les panneaux, et le côté des jambes : vide-poche, bouchon d'essence, clé."""
    def coupe(h, x, milieu, avant, arriere):
        return miroir([(0, h, milieu), (0.092, h, milieu), (x - 0.022, h, avant), (x, h, avant + 0.022), (x, h, arriere), (0, h, arriere)])
    p = [peau("interieur", [coupe(0.868, 0.140, -0.480, -0.470, -0.430), coupe(0.835, 0.164, -0.520, -0.495, -0.410), coupe(0.740, 0.178, -0.540, -0.552, -0.400),
                                coupe(0.640, 0.166, -0.600, -0.640, -0.395), coupe(0.560, 0.160, -0.640, -0.690, -0.385), coupe(0.522, 0.166, -0.600, -0.700, -0.380), coupe(0.472, 0.172, -0.415, -0.620, -0.370),
                                coupe(0.370, 0.174, -0.385, -0.545, -0.345), coupe(0.290, 0.168, -0.370, -0.455, -0.330), coupe(0.215, 0.140, -0.365, -0.420, -0.330)],
                  "plastique", 1, vives={3: 0.6, 7: 0.6, 2: 0.4, 8: 0.4})]
    for s in (-1, 1):                                           # catadioptre orange, à plat sur le côté noir
        p.append(tube("catadioptre", [(s * 0.170, 0.505, -0.500), (s * 0.186, 0.505, -0.501)], [0.025, 0.022], "orange", 20))
        p.append(tube("catadioptre_bord", [(s * 0.168, 0.505, -0.500), (s * 0.182, 0.505, -0.501)], 0.029, "plastique", 20))
    # Côté jambes : vide-poche, bouchon d'essence à gauche, clé à droite
    p.append(peau("vide_poche", [miroir([(0, h, -0.39), (l, h, -0.39), (l * 1.02, h, z + 0.02), (l * 0.75, h, z), (0, h, z)])
                                 for h, l, z in ((0.37, 0.092, -0.300), (0.55, 0.092, -0.312), (0.70, 0.118, -0.292), (0.725, 0.120, -0.290))], "plastique", 1, vives={1: 0.5, 7: 0.5}))
    p.append(plaque("fond_poche", [(-0.105, 0.7265, -0.345), (0.105, 0.7265, -0.345), (0.088, 0.7265, -0.300), (-0.088, 0.7265, -0.300)], 0.002, "noir_brillant", 0))
    p.append(peau("tableau", [miroir([(0, h, -0.40), (l, h, -0.40), (l, h, z), (0, h, z)]) for h, l, z in ((0.730, 0.150, -0.335), (0.800, 0.160, -0.388), (0.875, 0.150, -0.425))], "plastique", 1, vives={1: 0.6, 2: 0.6, 4: 0.6, 5: 0.6}))
    n = Vector((0, 0.60, 0.80))                                 # tablette inclinée : bouchon à gauche, contact à droite
    for x, rayon in ((-0.088, 0.031), (0.088, 0.024)):
        c = Vector((x, 0.768, -0.366))
        p.append(tube("bouchon", [c - n * 0.012, c + n * 0.007], [rayon, rayon * 0.96], "metal", 22))
        p.append(tube("bouchon_creux", [c, c + n * 0.0085], rayon * 0.72, "gris", 18))
        p.append(tube("bouchon_trait", [c + n * 0.009 + Vector((k * rayon * 0.6, 0, 0)) for k in (-1, 1)], 0.0025, "metal", 5))
    c = Vector((0.088, 0.768, -0.366))
    p.append(tube("cle", [c + n * 0.008, c + n * 0.030], 0.0055, "metal", 6))
    return p


def moteur():
    """Le moteur SR30B, d'après le dessin 3D du manuel Kymco (pages 8-1 et 8-3). Rend une liste par objet.
    Le dessin est mis à l'échelle avec la longueur du carter, mesurée sur la photo de côté du manuel."""
    bloc, admission, transmission, echappement = [], [], [], []
    am_haut, am_bas, ressorts = [], [], []
    def d(x, y):                                                # point du dessin -> (z, hauteur)
        return 0.655 - (1225 - x) / 1541, 0.225 + (522 - y) / 1541
    def bloc_plat(nom, contour, x0, x1, mat, bout=0.80, bord=0.007):
        c = [sum(q[k] for q in contour) / len(contour) for k in (0, 1)]
        def tour(x, k):
            return [(x, c[1] + (h - c[1]) * k, c[0] + (z - c[0]) * k) for z, h in contour]
        return biseau(peau(nom, [tour(x0, 1.0), tour(x0 + (x1 - x0) * 0.62, 1.0), tour(x1, bout)], mat, 0), bord)
    def vis(liste, points, x0, x1, mat="argent", rayon=0.0105):  # bossage et sa vis
        for z, h in points:
            liste.append(tube("bossage", [(x0, h, z), (x1, h, z)], rayon, mat, 8))
            liste.append(tube("vis", [(x1, h, z), (x1 + math.copysign(0.004, x1), h, z)], rayon * 0.6, "metal", 6))

    # Côté gauche : grand carter de transmission (CVT)
    t = transmission
    t.append(bloc_plat("carter", [d(*q) for q in ((400, 520), (412, 450), (455, 402), (540, 378), (700, 372), (1000, 378), (1130, 392), (1195, 440), (1222, 520), (1205, 600), (1140, 655),
                                                  (1000, 668), (700, 662), (560, 645), (452, 618), (408, 572))], -0.075, -0.215, "argent", 0.86, 0.010))
    t.append(bloc_plat("relief_haut", [d(*q) for q in ((690, 560), (800, 470), (960, 446), (1150, 436), (1176, 480), (1180, 550), (960, 566))], -0.200, -0.223, "argent", 0.95, 0.004))
    t.append(bloc_plat("relief_bas", [d(*q) for q in ((880, 625), (930, 594), (1140, 588), (1110, 630), (1000, 646), (910, 648))], -0.200, -0.220, "argent", 0.9, 0.004))
    t.append(texte("kymco", "KYMCO", 0.046, (-0.2225, *reversed(d(975, 512))), (0, 0, 1), (0, 1, 0), "gris", 0.0, 0.0010))
    vis(t, [d(*q) for q in ((610, 372), (735, 366), (830, 366), (1020, 372), (1165, 402), (1205, 450), (1216, 598), (1190, 632), (1000, 676), (800, 676), (605, 660), (425, 420))], -0.085, -0.150)
    t.append(tube("soufflet", [(-0.135, 0.262 + 0.0006 * i, 0.128 - 0.0085 * i) for i in range(11)], [0.036 if i % 2 else 0.030 for i in range(11)], "plastique", 14))
    t.append(tube("moyeu_gauche", [(-0.05, 0.243, ARRIERE[2]), (-0.090, 0.243, ARRIERE[2])], [0.060, 0.050], "metal", 20))

    # Filtre à air noir, posé sur le carter
    a = admission
    a.append(bloc_plat("filtre", [(0.262, 0.325), (0.300, 0.405), (0.335, 0.452), (0.420, 0.474), (0.500, 0.488), (0.535, 0.470), (0.580, 0.400), (0.606, 0.350), (0.604, 0.318), (0.431, 0.320)],
                       -0.080, -0.240, "plastique", 0.84, 0.010))
    a.append(bloc_plat("couvercle_filtre", [(0.300, 0.338), (0.390, 0.350), (0.450, 0.392), (0.560, 0.384), (0.578, 0.350), (0.570, 0.334), (0.430, 0.334)], -0.222, -0.247, "plastique", 0.94, 0.004))
    vis(a, [(0.300, 0.420), (0.395, 0.476), (0.503, 0.492), (0.566, 0.424), (0.590, 0.338), (0.455, 0.326)], -0.190, -0.232, "plastique", 0.0095)
    # Du filtre au cylindre : coude, papillon, boîtier, pipe, injecteur
    coude = courbe([(-0.090, 0.392, 0.292), (-0.070, 0.436, 0.258), (-0.045, 0.456, 0.222), (-0.020, 0.446, 0.185), (0.0, 0.420, 0.150)], 4)
    a.append(tube("coude", coude, [0.0255 if i % 2 else 0.0225 for i in range(len(coude))], "gris", 12))
    a.append(tube("manchon_air", [(0.0, 0.400, 0.165), (0.0, 0.386, 0.145)], 0.027, "plastique", 14))
    a.append(tube("papillon", [(-0.040, 0.376, 0.127), (0.038, 0.376, 0.127)], 0.026, "metal", 16))
    a.append(tube("poulie", [(-0.052, 0.376, 0.127), (-0.042, 0.376, 0.127)], 0.023, "gris", 16))
    a.append(biseau(objet("boitier", *pave((0.0, 0.437, 0.105), (0.030, 0.024, 0.036)), "plastique"), 0.005))
    a.append(tube("pipe", courbe([(0, 0.376, 0.115), (0, 0.384, 0.055), (0, 0.366, 0.005), (0, 0.325, -0.022)], 5), 0.019, "metal", 12))
    a.append(tube("injecteur", [(0, 0.398, -0.040), (0, 0.352, -0.012)], [0.009, 0.007], "etrier", 10))
    a.append(tube("prise_injecteur", [(0, 0.412, -0.049), (0, 0.396, -0.039)], 0.010, "bleu", 10))
    a.append(tube("durite_essence", courbe([(0.010, 0.408, -0.110), (0.012, 0.412, -0.030), (0.045, 0.408, 0.080), (0.050, 0.404, 0.240)], 5), 0.0045, "noir_brillant", 6))

    # Bloc : culasse, cylindre à ailettes, carter moteur
    m = bloc
    m.append(biseau(objet("cache_culasse", *pave((0, 0.255, -0.092), (0.058, 0.078, 0.027)), "argent"), 0.012))
    for x in (-0.042, 0.042):
        for h in (0.195, 0.315):
            m.append(tube("vis_culasse", [(x, h, -0.112), (x, h, -0.126)], 0.009, "metal", 6))
    m.append(biseau(objet("culasse", *pave((0, 0.255, -0.038), (0.064, 0.072, 0.028)), "metal"), 0.006))
    m.append(tube("bougie", [(0.060, 0.275, -0.035), (0.098, 0.290, -0.050)], [0.008, 0.011], "noir_brillant", 10))
    m.append(tube("cylindre", [(0, 0.255, -0.010), (0, 0.255, 0.110)], 0.046, "gris", 16))
    for i in range(8):                                          # ailettes de refroidissement
        m.append(objet("ailette", *pave((0, 0.255, 0.002 + 0.0125 * i), (0.066, 0.070, 0.0022)), "metal"))
    m.append(bloc_plat("tole_air", [d(*q) for q in ((135, 500), (370, 500), (375, 640), (350, 668), (160, 645))], -0.072, -0.082, "plastique", 0.96, 0.003))
    m.append(bloc_plat("carter_moteur", [d(*q) for q in ((385, 470), (385, 640), (400, 705), (470, 728), (600, 730), (690, 695), (740, 620), (720, 430), (560, 385), (430, 400))], -0.080, 0.075, "metal", 0.92, 0.008))
    m.append(tube("tuyau", [(-0.088, 0.245, -0.070), (-0.090, 0.336, 0.227)], 0.006, "gris", 8))
    m.append(tube("bouchon_vidange", [(0.0, 0.094, 0.215), (0.0, 0.080, 0.215)], 0.013, "metal", 6))

    # Côté droit : ventilateur à grille, jauge d'huile, bras, frein à disque
    fz, fh = 0.224, 0.264
    m.append(tube("ventilateur", [(0.070, fh, fz), (0.128, fh, fz), (0.140, fh, fz)], [0.092, 0.092, 0.084], "plastique", 32))
    m.append(tube("fond_ventilateur", [(0.139, fh, fz), (0.1405, fh, fz)], 0.070, "noir_brillant", 28))
    def rond(k, x, n=24):
        return [(x, fh + k * math.cos(q), fz + k * math.sin(q)) for q in (2 * math.pi * i / n for i in range(n + 1))]
    for k in (0.030, 0.048, 0.066):
        m.append(tube("grille", rond(k, 0.1435), 0.0026, "couture", 5))
    for i in range(20):
        q = 2 * math.pi * i / 20
        m.append(tube("rayon", [(0.142, fh + k * math.cos(q), fz + k * math.sin(q)) for k in (0.016, 0.070)], 0.0024, "plastique", 4))
    m.append(tube("centre_grille", [(0.139, fh, fz), (0.147, fh, fz)], [0.019, 0.015], "gris", 16))
    vis(m, [(fz + 0.083 * math.sin(q), fh + 0.083 * math.cos(q)) for q in (0.6, 2.2, 3.7, 5.3)], 0.120, 0.139, "plastique", 0.009)
    m.append(tube("puits_jauge", [(0.070, 0.165, 0.140), (0.108, 0.185, 0.132)], 0.014, "metal", 12))
    m.append(tube("jauge", [(0.106, 0.184, 0.132), (0.120, 0.191, 0.129), (0.136, 0.199, 0.126)], [0.015, 0.015, 0.009], "plastique", 10))
    m.append(bloc_plat("bras", [(0.270, 0.330), (0.340, 0.332), (0.450, 0.300), (0.580, 0.283), (0.616, 0.245), (0.580, 0.207), (0.430, 0.226), (0.285, 0.232)], 0.085, 0.116, "metal", 0.94, 0.006))
    m.append(tube("ecrou_roue", [(0.110, 0.243, ARRIERE[2]), (0.126, 0.243, ARRIERE[2])], 0.017, "metal", 6))
    m.append(biseau(objet("etrier_arriere", *pave((0.092, 0.332, 0.522), (0.024, 0.026, 0.042)), "etrier"), 0.006))
    m.append(biseau(objet("etrier_piston", *pave((0.120, 0.334, 0.522), (0.008, 0.019, 0.026)), "etrier"), 0.005))
    for z in (0.491, 0.553):
        m.append(tube("vis_etrier", [(0.112, 0.345, z), (0.122, 0.345, z)], 0.0075, "metal", 6))
    m.append(tube("durite_frein", courbe([(0.118, 0.352, 0.515), (0.128, 0.376, 0.440), (0.120, 0.372, 0.340), (0.100, 0.392, 0.240)], 6), 0.0048, "couture", 6))

    # Amortisseurs : ressorts bleus
    for s in (-1, 1):
        bas, haut = Vector((s * 0.136, 0.262, 0.672)), Vector((s * 0.136, 0.600, 0.560))
        am_bas.append(tube("tige", [bas, bas.lerp(haut, 0.80)], 0.011, "metal", 10))
        am_bas.append(tube("corps", [bas, bas.lerp(haut, 0.35)], 0.019, "metal", 12))
        am_haut.append(tube("chemise", [bas.lerp(haut, 0.25), bas.lerp(haut, 0.95)], 0.021, "plastique", 12))
        ressorts.append(ressort("ressort", bas.lerp(haut, 0.18), bas.lerp(haut, 0.92), 0.031, 0.0062, 11, "bleu"))
        for k in (0.165, 0.935):                                # coupelles qui tiennent le ressort
            (am_bas if k < 0.5 else am_haut).append(tube("coupelle", [bas.lerp(haut, k - 0.012), bas.lerp(haut, k + 0.012)], 0.036, "plastique", 16))
        am_bas.append(tube("oeil", [bas + Vector((-0.018, 0, 0)), bas + Vector((0.018, 0, 0))], 0.019, "metal", 12))
        am_bas.append(tube("vis_oeil", [bas + Vector((s * 0.018, 0, 0)), bas + Vector((s * 0.026, 0, 0))], 0.010, "metal", 6))

    # Échappement : tuyau sous le moteur, puis gros pot noir à huit faces, à droite
    a0, a1 = Vector((0.190, 0.250, 0.22)), Vector((0.232, 0.325, 0.795))
    def coupe(t, rayon, dz=0.0):
        c = a0.lerp(a1, t)
        return [(c.x + rayon * 0.82 * math.cos(q), c.y + rayon * 1.08 * math.sin(q), c.z + dz * math.sin(q)) for q in (math.pi / 8 + math.pi * i / 4 for i in range(8))]
    e = echappement
    e.append(biseau(peau("pot", [coupe(0, 0.034), coupe(0.14, 0.056), coupe(0.62, 0.080), coupe(0.86, 0.096, -0.015), coupe(1.0, 0.082, -0.02)], "plastique", 0), 0.006))
    e.append(peau("sortie", [coupe(0.99, 0.055, -0.02), coupe(1.004, 0.051, -0.02)], "noir_brillant", 0))
    c = a1
    e.append(tube("canule", [(c.x - 0.012, c.y - 0.016, c.z - 0.01), (c.x - 0.012, c.y - 0.016, c.z + 0.022)], [0.017, 0.016], "gris", 16))
    e.append(tube("canule_trou", [(c.x - 0.012, c.y - 0.016, c.z + 0.018), (c.x - 0.012, c.y - 0.016, c.z + 0.0225)], 0.012, "noir_brillant", 14))
    for t_, large, dh in ((0.32, 0.054, 0.006), (0.60, 0.064, 0.004), (0.85, 0.077, 0.004)):    # trois vis de la tôle
        c = a0.lerp(a1, t_)
        e.append(tube("creux", [(c.x + large - 0.016, c.y + dh, c.z), (c.x + large - 0.0005, c.y + dh, c.z)], 0.0125, "noir_brillant", 12))
        e.append(tube("vis", [(c.x + large - 0.004, c.y + dh, c.z), (c.x + large + 0.0015, c.y + dh, c.z)], 0.0065, "metal", 6))
    e.append(tube("coude_pot", courbe([(0.0, 0.185, -0.030), (0.045, 0.118, 0.020), (0.120, 0.120, 0.110), (0.175, 0.185, 0.190), (0.190, 0.250, 0.235)], 7), 0.0165, "metal", 12))
    e.append(tube("patte_pot", [(0.105, 0.285, 0.500), (0.185, 0.300, 0.520)], 0.012, "metal", 8))
    return bloc, admission, transmission, (am_haut, am_bas, ressorts), echappement


def bequilles():
    """Béquilles repliées, repose-pieds du passager et crochets (manuel, pages 2-1, 2-2, 3-11 et 3-12).
    Rend trois pièces : le fixe, la béquille centrale, la béquille latérale."""
    fixe, laterale = [], []
    p = [tube("axe_centrale", [(-0.100, 0.135, 0.125), (0.100, 0.135, 0.125)], 0.011, "plastique", 10)]
    for s in (-1, 1):                                           # béquille centrale : deux jambes et leurs patins
        p.append(tube("jambe", courbe([(s * 0.070, 0.135, 0.125), (s * 0.085, 0.120, 0.220), (s * 0.118, 0.112, 0.330)], 5), 0.0115, "plastique", 10))
        p.append(biseau(objet("patin", *pave((s * 0.121, 0.108, 0.345), (0.016, 0.006, 0.020)), "plastique"), 0.003))
    p.append(tube("traverse", [(-0.090, 0.119, 0.235), (0.090, 0.119, 0.235)], 0.009, "plastique", 8))
    p.append(tube("pedale", courbe([(-0.090, 0.119, 0.235), (-0.150, 0.116, 0.270), (-0.185, 0.122, 0.330)], 5), 0.0085, "plastique", 8))
    p.append(ressort("rappel", (-0.055, 0.128, 0.140), (-0.055, 0.124, 0.215), 0.0075, 0.0018, 9, "metal"))
    # Béquille latérale rouge, couchée sous le plancher à gauche
    centrale = p
    fixe.append(biseau(objet("chape", *pave((-0.135, 0.185, -0.020), (0.012, 0.024, 0.022)), "plastique"), 0.004))
    p = laterale
    p.append(tube("laterale", courbe([(-0.150, 0.180, -0.020), (-0.158, 0.172, -0.110), (-0.160, 0.178, -0.225)], 5), [0.0105] * 10 + [0.009], "etrier", 10, 0.7))
    p.append(biseau(objet("pied_lateral", *pave((-0.165, 0.176, -0.235), (0.007, 0.018, 0.020)), "etrier"), 0.004))
    p.append(tube("ergot", [(-0.158, 0.172, -0.130), (-0.185, 0.182, -0.150)], 0.006, "etrier", 8))
    p = fixe
    for s in (-1, 1):                                           # repose-pieds du passager, repliés
        p.append(biseau(objet("support_pied", *pave((s * 0.190, 0.372, 0.130), (0.010, 0.022, 0.080)), "plastique"), 0.005))
        p.append(biseau(objet("repose_pied", *pave((s * 0.202, 0.383, 0.122), (0.007, 0.016, 0.066)), "argent"), 0.005))
        for i in range(5):
            p.append(objet("strie", *pave((s * 0.2095, 0.383, 0.074 + 0.024 * i), (0.0012, 0.011, 0.005)), "plastique"))
        p.append(tube("axe_pied", [(s * 0.196, 0.360, 0.196), (s * 0.196, 0.398, 0.196)], 0.006, "metal", 8))
    # Crochets à sacs : sous le guidon et devant la selle
    p.append(tube("crochet_avant", courbe([(0, 0.735, -0.312), (0, 0.722, -0.268), (0, 0.690, -0.258), (0, 0.676, -0.232), (0, 0.698, -0.216)], 5), 0.0058, "plastique", 8))
    p.append(tube("crochet_selle", courbe([(0, 0.608, -0.078), (0, 0.602, -0.112), (0, 0.578, -0.118), (0, 0.568, -0.142), (0, 0.584, -0.154)], 5), 0.0055, "plastique", 8))
    return fixe, centrale, laterale


# --- Partie qui tourne avec le guidon --------------------------------------------------------------------

def baisser(objets):
    """Descend le haut de la direction à sa vraie place (voir BAISSE)."""
    for o in objets:
        o.data.transform(Matrix.Translation((0, 0, -BAISSE)))
    return objets


def barre():
    """Le guidon : cintre, poignées, commandes, leviers."""
    p = []
    for s in (-1, 1):
        p.append(tube("cintre", [(s * 0.12, 1.015, -0.375), (s * 0.24, 1.01, -0.36)], 0.012, "plastique", 10))
        p.append(tube("poignee", [(s * 0.238, 1.01, -0.36), (s * 0.244, 1.01, -0.36), (s * 0.360, 1.01, -0.36), (s * 0.3675, 1.01, -0.36)],
                      [0.020, 0.0165, 0.0165, 0.019], "pneu", 14))
        p.append(biseau(objet("commandes", *pave((s * 0.212, 1.018, -0.362), (0.030, 0.026, 0.030)), "plastique"), 0.008))
        p.append(boule("bouton", (s * 0.205, 1.026, -0.336), (0.008, 0.006, 0.006), "gris", 10))
        p.append(tube("pied_retro", [(s * 0.186, 1.060, -0.384), (s * 0.190, 1.120, -0.384)], [0.014, 0.012], "plastique", 10))      # il reste quand le rétroviseur casse
    return p


def levier(s):
    """Levier de frein : avant à droite, arrière à gauche. Une boule au bout, comme le vrai."""
    c = courbe([(s * 0.215, 1.018, -0.385), (s * 0.255, 1.012, -0.418), (s * 0.345, 1.006, -0.425)], 5)
    return [tube("levier", c, 0.0062, "metal", 8), boule("bout_levier", tuple(c[-1]), (0.0095, 0.0095, 0.0095), "metal", 10)]


def direction():
    """Rend deux pièces : ce qui est tenu par le cadre, et le bas de la fourche qui monte et descend avec la roue."""
    p, basse = [], []
    pente = (HAUT_COLONNE[2] - AVANT[2]) / (HAUT_COLONNE[1] - AVANT[1])
    def z(h, devant=0.0):                                       # la fourche suit l'axe du guidon jusqu'à la roue
        return HAUT_COLONNE[2] - (HAUT_COLONNE[1] - h) * pente - devant
    n = math.hypot(1, pente)
    for s in (-1, 1):
        x = s * 0.086
        basse.append(tube("fourche", [(x, 0.195, z(0.195)), (x, 0.42, z(0.42))], 0.0235, "argent", 14))
        basse.append(tube("manchon", [(x, 0.265, z(0.265)), (x, 0.385, z(0.385))], 0.026, "carbone", 14))
        for i in range(10):                                     # damier du manchon, face avant
            for k in (0, 1):
                a = math.radians(-14 + 28 * ((i + k) % 2) + 22 * s)
                h = 0.272 + 0.0115 * i + 0.0055 * k
                basse.append(objet("damier", *pave((x + 0.0262 * math.sin(a), h, z(h, 0.0285 * math.cos(a))), (0.0050, 0.0040, 0.0010)), "metal"))
        basse.append(texte("manchon_mot", "DISK", 0.030, (s * 0.1138, 0.325, z(0.325)), (0, 1 / n, pente / n), (0, -pente / n, 1 / n) if s > 0 else (0, pente / n, -1 / n), "casque", 0.2, 0.0008))
        p.append(tube("tube", [(x, 0.34, z(0.34)), (x, 0.60, z(0.60))], 0.015, "metal", 12))
    basse.append(tube("axe", [(-0.100, 0.23, AVANT[2]), (0.100, 0.23, AVANT[2])], 0.011, "metal", 10))
    p.append(tube("te", [(-0.09, 0.59, z(0.59)), (0.09, 0.59, z(0.59))], 0.020, "plastique", 10))
    p.append(tube("colonne", [(0, 0.60, z(0.60)), (0, 0.80, z(0.80)), (0, 0.88, -0.41), (0, 0.96, -0.395)], [0.020, 0.022, 0.050, 0.066], "plastique", 14))
    basse.append(biseau(objet("etrier", *pave((0.092, 0.300, z(0.300) + 0.045), (0.020, 0.036, 0.024)), "etrier"), 0.006))
    p += baisser(barre())
    return p, basse


# Tête du guidon : 13 points calculés en 3D sur les photos 130, 437 et 442, le profil d'après une photo de G6 pareil.
# Hauteurs avant d'être descendues de BAISSE.
TETE = {
    # couronne rouge, du V vers le compteur
    "V": (0, 1.039, -0.567), "f1": (0.030, 1.053, -0.552), "f2": (0.064, 1.066, -0.532), "f3": (0.104, 1.071, -0.502), "J": (0.131, 1.072, -0.485),
    "C0": (0, 1.093, -0.496), "C1": (0.038, 1.085, -0.487), "t2": (0.068, 1.088, -0.483), "t3": (0.108, 1.084, -0.468),
    "r0": (0, 1.106, -0.440), "r1": (0.036, 1.105, -0.440), "r2": (0.072, 1.102, -0.435), "r3": (0.112, 1.097, -0.428), "Jr": (0.138, 1.092, -0.420),
    # joue : le long du phare, au milieu, puis contre l'aile
    "M": (0.104, 1.002, -0.531), "B": (0.069, 0.932, -0.562),
    "Jm": (0.160, 1.081, -0.458), "Mm": (0.143, 1.014, -0.512), "Bm": (0.114, 0.950, -0.534),
    "Fh": (0.189, 1.079, -0.430), "Fm": (0.170, 1.027, -0.466), "Fb": (0.160, 0.975, -0.496),
    # aile et bout
    "Wh": (0.212, 1.077, -0.416), "Wm": (0.189, 1.033, -0.486),
    "Eh": (0.226, 1.068, -0.402), "Em": (0.224, 1.030, -0.428), "El": (0.216, 0.988, -0.430),
    "Gh": (0.229, 1.064, -0.368), "Gm": (0.228, 1.022, -0.370), "Gl": (0.220, 0.984, -0.372),
    "s1": (0.163, 1.089, -0.400), "s2": (0.192, 1.083, -0.385), "s3": (0.214, 1.077, -0.374),
    # dessous
    "u0": (0.066, 0.924, -0.470), "u1": (0.110, 0.929, -0.450), "u2": (0.156, 0.944, -0.425), "u3": (0.208, 0.962, -0.398), "u4": (0.214, 0.962, -0.372),
}


def tete_avant():
    """La coque rouge : couronne en V, joues à facettes, ailes, dessous et devant du cou."""
    faces = ["V C1 C0", "V f1 C1", "f1 f2 t2 C1", "f2 f3 t3 t2", "f3 J t3", "C0 C1 r1 r0", "C1 t2 r2 r1", "t2 t3 r3 r2", "t3 J Jr r3",
             "J M Mm Jm", "M B Bm Mm", "Jm Mm Fm Fh", "Mm Bm Fb Fm", "Fh Fm Wm Wh", "Fm Fb Wm", "Wh Wm Em Eh", "Wm Fb El Em",
             "Eh Em Gm Gh", "Em El Gl Gm", "J Jm s1 Jr", "Jm Fh s2 s1", "Fh Wh s3 s2", "Wh Eh Gh s3", "B u0 u1 Bm", "Bm u1 u2 Fb", "Fb u2 u3 El", "El u3 u4 Gl"]
    vives = ["V C0 r0", "V C1 r1", "V f1 f2 f3 J", "C0 C1 t2 t3 J", "J M B", "J Jr", "J Jm Fh Wh Eh Gh", "Fh Fm Fb", "Wh Wm Fb", "Eh Em El", "B Bm Fb El Gl", "B u0", "r0 r1 r2 r3 Jr s1 s2 s3 Gh Gm Gl u4 u3 u2 u1 u0"]
    p = [facettes("coque", TETE, faces, "rouge", vives, 2, 1.0, angle=14)]
    for s in (-1, 1):                                           # double nervure le long du phare
        for dx, r in ((0.0015, 0.0030), (0.0085, 0.0022)):
            p.append(tube("nervure", courbe([(s * (x + dx), h, z - 0.0005 + dx * 0.55) for x, h, z in (TETE["J"], TETE["M"], TETE["B"])], 5), r, "rouge", 6))
        p.append(biseau(objet("creux_levier", *pave((s * 0.2235, 1.014, -0.388), (0.0065, 0.018, 0.018)), "noir_phare"), 0.003))
    cou = {"a": (0, 0.940, -0.535), "b": (0.050, 0.940, -0.528), "c": (0.082, 0.945, -0.425), "d": (0, 0.820, -0.500), "e": (0.040, 0.820, -0.492), "f": (0.070, 0.815, -0.440)}
    p.append(facettes("cou", cou, ["a d e b", "b e f c"], "rouge", ["a d", "b e", "a b c f e d"], 2, 0.85))
    return p


def tete_arriere():
    """La coque noire, côté pilote : elle porte le compteur et descend derrière le cou."""
    def coupe(z, large, haut, bas):
        return miroir([(0, haut, z), (large * 0.55, haut - 0.008, z), (large, haut - 0.034, z), (large * 0.97, bas + (haut - bas) * 0.20, z), (large * 0.45, bas, z), (0, bas, z)])
    p = [peau("dos", [coupe(-0.283, 0.100, 1.040, 0.965), coupe(-0.312, 0.158, 1.052, 0.950), coupe(-0.375, 0.212, 1.074, 0.936), coupe(-0.430, 0.196, 1.086, 0.934), coupe(-0.470, 0.120, 1.074, 0.934)],
              "plastique", vives={2: 0.9, 8: 0.9, 3: 0.9, 7: 0.9, 1: 0.5, 9: 0.5})]
    p.append(peau("cou_noir", [[(x * k, h + dh * (z + 0.40), z + dz) for x, z in ((-0.070, -0.445), (-0.066, -0.365), (-0.040, -0.335), (0.040, -0.335), (0.066, -0.365), (0.070, -0.445))]
                               for h, k, dz, dh in ((0.960, 1.0, 0.0, 0), (0.900, 0.94, -0.012, 0), (0.810, 0.84, -0.040, 0))], "plastique", 2, vives={i: 0.7 for i in range(6)}))
    # Entourage du compteur ; la face est une pièce à part (face_compteur), dessinée par le jeu
    def tour(k, dessous):
        return [(x, h - dessous, z) for x, h, z in (sur_compteur(0.5 + (u - 0.5) * k, 0.5 + (v - 0.5) * k) for u, v in BOUCLIER)]
    p.append(peau("entourage", [tour(1.02, 0.004), tour(1.03, -0.003), tour(1.09, -0.002), tour(1.14, 0.010), tour(1.20, 0.050)], "plastique", 0))
    for s in (-1, 1):                                           # baguettes argentées des deux côtés
        p.append(tube("baguette", [(x, h + 0.001, z) for x, h, z in (sur_compteur(0.5 + s * u, v) for u, v in ((0.555, 0.20), (0.545, 0.36), (0.485, 0.54), (0.345, 0.82), (0.250, 0.95)))],
                      [0.003, 0.0055, 0.0055, 0.0055, 0.003], "clair", 8, 0.7))
    # Housse noire sous le compteur, avec G6 KYMCO
    p.append(peau("housse", [[(-0.080, 1.058, -0.296), (0.080, 1.058, -0.296), (0.074, 1.050, -0.330), (-0.074, 1.050, -0.330)],
                             [(-0.078, 1.018, -0.274), (0.078, 1.018, -0.274), (0.074, 1.018, -0.320), (-0.074, 1.018, -0.320)],
                             [(-0.040, 0.953, -0.284), (0.040, 0.953, -0.284), (0.040, 0.953, -0.320), (-0.040, 0.953, -0.320)]], "selle", 1))
    p.append(texte("housse_g6", "G6", 0.044, (0, 1.024, -0.2745), (1, 0, 0), (0, 0.9, -0.42), "casque", 0.0, 0.0015))
    p.append(texte("housse_kymco", "KYMCO", 0.018, (0, 0.994, -0.2745), (1, 0, 0), (0, 1, 0.05), "etrier", 0.0, 0.0006))
    return p


# Le verre, de haut en bas ; chaque ligne va du milieu vers le bord droit
VERRE = [[(0, 1.037, -0.568), (0.032, 1.051, -0.556), (0.066, 1.063, -0.535), (0.096, 1.068, -0.511), (0.127, 1.069, -0.489)],
         [(0, 1.006, -0.590), (0.030, 1.014, -0.584), (0.058, 1.020, -0.570), (0.084, 1.020, -0.549), (0.110, 1.020, -0.522)],
         [(0, 0.966, -0.605), (0.025, 0.970, -0.601), (0.048, 0.973, -0.591), (0.069, 0.974, -0.573), (0.088, 0.975, -0.547)],
         [(0, 0.911, -0.607), (0.020, 0.913, -0.604), (0.038, 0.917, -0.596), (0.054, 0.924, -0.581), (0.067, 0.931, -0.562)]]


def _dans_verre(u, v, recul=0.0):
    """Point du verre : u de -1 (gauche) à 1 (droite), v de 0 (haut) à 1 (bas), reculé de `recul` mètres."""
    a = min(abs(u) * 4, 3.9999)
    c = min(v * 3, 2.9999)
    i, j = int(c), int(a)
    q = [Vector(VERRE[i + k][j]).lerp(Vector(VERRE[i + k][j + 1]), a - j) for k in (0, 1)]
    q = q[0].lerp(q[1], c - i)
    return (math.copysign(q.x, u) if u else 0.0, q.y, q.z + recul)


def verre_phare():
    o = nappe("verre", VERRE, "verre", {0: 0.5}, 0.0015, 1)
    return [o]


def phare():
    """L'intérieur : cadre noir, cuvette à facettes, bande striée en bas et ampoule."""
    def tour(k, recul, bas=1.0):
        """Le contour du phare, rétréci de k autour du milieu."""
        bord = [(u / 6, 0) for u in range(-6, 7)] + [(1, v / 6) for v in range(1, 7)] + [(u / 6, 1) for u in range(5, -7, -1)] + [(-1, v / 6) for v in range(5, 0, -1)]
        return [_dans_verre(u * k, 0.5 + (v - 0.5) * (k if v < 0.5 else k * bas), recul) for u, v in bord]
    def anneau(nom, a, c, mat, angle=35):
        n = len(a)
        o = objet(nom, a + c, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], mat, angle)
        if sum(f.normal.y * f.area for f in o.data.polygons) < 0:       # vers l'avant
            o.data.flip_normals()
        return o
    bord = tour(0.90, 0.006, 0.80)
    p = [anneau("cadre", tour(0.995, 0.003), bord, "noir_phare")]
    # cuvette : facettes plates entre trois contours, pour que chacune renvoie une autre lumière
    centre = (0, 1.001, -0.492)
    def vers(q, k, z):
        return (q[0] * k, centre[1] + (q[1] - centre[1]) * k, q[2] + (z - q[2]) * (1 - k) ** 0.8)
    fond = [vers(q, 0.72 + 0.05 * (i % 2), -0.497) for i, q in enumerate(bord)]
    creux = []
    for q in bord:                                              # un trou rond autour de l'ampoule
        a = math.atan2(q[1] - centre[1], q[0])
        creux.append((0.029 * math.cos(a), centre[1] + 0.029 * math.sin(a), -0.488))
    p += [anneau("cuvette", bord, fond, "phare", 1), anneau("cuvette", fond, creux, "phare", 1)]
    p.append(objet("fond", [(0.027 * math.cos(a), centre[1] + 0.027 * math.sin(a), -0.489) for a in (2 * math.pi * i / 16 for i in range(16))], [tuple(range(16))], "noir_phare"))
    n = 22                                                      # bande striée, en bas
    points = [_dans_verre(-0.70 + 1.4 * i / n, v, 0.011 - 0.003 * (i % 2)) for v in (0.70, 0.86) for i in range(n + 1)]
    p.append(objet("stries", points, [(i, i + 1, n + 2 + i, n + 1 + i) for i in range(n)], "phare", 1))
    p.append(tube("culot", [(0, centre[1], -0.486), (0, centre[1], -0.510)], [0.012, 0.009], "gris", 10))
    p.append(boule("ampoule", (0, centre[1], -0.520), (0.008, 0.008, 0.014), "ampoule", 12))
    return p


# Contour de la glace (x, hauteur), calculé sur les photos 130 et 146, moyenne des deux côtés.
GLACE = [(0.335, 1.400), (0.275, 1.362), (0.235, 1.301), (0.243, 1.235), (0.320, 1.263), (0.354, 1.347)]


def retroviseur(s):
    """Une pièce à part de chaque côté (s = -1 à gauche, 1 à droite) : le jeu la détache quand elle casse.
    Un bras plat percé de deux fentes, une coque à six côtés et la glace."""
    pied, coude, haut = Vector((0.190, 1.118, -0.384)), Vector((0.196, 1.168, -0.386)), Vector((0.268, 1.262, -0.366))
    def d(q):
        return (s * q.x, q.y, q.z)
    p = [tube("tige_retro", [d(pied), d(coude)], [0.0095, 0.0115], "plastique", 8)]
    travers = Vector((0.79, -0.61, 0)) * 0.0085                 # les deux longerons du bras, et trois ponts : il reste deux fentes
    for k in (-1, 1):
        p.append(tube("longeron", [d(coude + travers * k), d(haut + travers * k)], 0.0042, "plastique", 6, 1.3))
    for t in (0.04, 0.50, 0.97):
        q = coude.lerp(haut, t)
        p.append(tube("pont", [d(q - travers), d(q + travers)], 0.0062, "plastique", 6))
    p.append(boule("rotule", d(haut), (0.014, 0.014, 0.012), "plastique", 10))
    mx, mh = sum(x for x, _ in GLACE) / 6, sum(h for _, h in GLACE) / 6
    def retro(k, z):
        return [(s * (mx + (x - mx) * k), mh + (h - mh) * k, -0.332 + z + 0.06 * (x - mx) - 0.06 * (h - mh)) for x, h in GLACE]
    p.append(peau("retro", [retro(0.52, -0.034), retro(0.92, -0.020), retro(1.0, 0.0), retro(0.98, 0.006)], "plastique", 1, vives={i: 0.8 for i in range(6)}))
    p.append(plaque("bord_glace", retro(0.985, 0.0055), 0.002, "plastique", 0))     # le tour noir, visible tout autour
    p.append(plaque("glace", retro(0.90, 0.0085), 0.002, "miroir", 0))
    return p


# Face du compteur : u de gauche à droite, v de haut en bas (de 0 à 1), relevés sur la photo du vrai.
def _bouclier():
    demi = [(0, 0), (0.25, 0.025), (0.42, 0.10), (0.485, 0.17), (0.5, 0.23), (0.485, 0.36), (0.435, 0.52), (0.30, 0.79), (0.20, 0.92), (0.08, 0.99), (0, 1)]
    return [(0.5 + u, v) for u, v in demi] + [(0.5 - u, v) for u, v in reversed(demi[1:-1])]


BOUCLIER = _bouclier()


def sur_compteur(u, v):
    """Point du plan du compteur : 17 cm de large, 14,5 cm de long, penché vers le pilote."""
    return ((u - 0.5) * 0.172, 1.110 - 0.046 * v, -0.428 + 0.136 * v)


def face_compteur():
    o = objet("EcranCompteur", [sur_compteur(u, v) for u, v in BOUCLIER], [tuple(range(len(BOUCLIER)))], "ecran")
    if o.data.polygons[0].normal.z < 0:
        o.data.flip_normals()
    uv = o.data.uv_layers.new(name="UVMap")
    for boucle in o.data.loops:
        u, v = BOUCLIER[boucle.vertex_index]
        uv.data[boucle.index].uv = (u, 1 - v)
    return o


def pave(c, d):
    points = [(c[0] + i * d[0], c[1] + j * d[1], c[2] + k * d[2]) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]
    return points, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]


# --- Assemblage ------------------------------------------------------------------------------------------

# Où chaque pièce est fixée : son point d'origine. Les vraies vis ne sont pas mesurées (estimé).
ATTACHES = {"Tablier": (0, 0.60, -0.42), "FaceAvant": (0, 0.72, -0.60), "Ecusson": (0, 0.74, -0.67), "OptiqueGauche": (-0.15, 0.62, -0.66), "OptiqueDroite": (0.15, 0.62, -0.66),
            "AileGauche": (-0.17, 0.50, -0.60), "AileDroite": (0.17, 0.50, -0.60), "FlancGauche": (-0.17, 0.62, 0.30), "FlancDroit": (0.17, 0.62, 0.30),
            "Aileron": (0, 0.90, 0.66), "FeuArriere": (0, 0.94, 0.81), "BlocFume": (0, 0.80, 0.70), "Bavette": (0, 0.64, 0.70), "Plancher": (0, 0.30, -0.10), "Selle": (0, 0.70, -0.10)}


def piece(nom, objets):
    return origine(joindre(nom, objets), ATTACHES[nom])


def construire():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    matieres()
    # Une pièce = un objet : le futur garage pourra les cacher ou les écarter une par une.
    bloc, admission, transmission, (am_haut, am_bas, ressorts), echappement = moteur()
    arriere, garde_boue = bavette()
    fixe, centrale, laterale = bequilles()
    objets = [joindre("Carenages", coeur()), piece("Plancher", plancher()), piece("Tablier", tablier()), piece("FaceAvant", face_avant()), piece("Ecusson", ecusson_avant()),
              piece("OptiqueGauche", optique(-1)), piece("OptiqueDroite", optique(1)), piece("AileGauche", aile(-1)), piece("AileDroite", aile(1)),
              piece("FlancGauche", flanc(-1)), piece("FlancDroit", flanc(1)), piece("Aileron", aileron()), piece("FeuArriere", feu_arriere()), piece("BlocFume", bloc_fume()), piece("Bavette", arriere),
              piece("Selle", selle()), joindre("Bequilles", fixe),
              origine(joindre("AmortisseursHaut", am_haut), AMORTISSEUR_HAUT), origine(joindre("AmortisseursBas", am_bas), AMORTISSEUR_BAS),
              origine(joindre("Ressorts", ressorts), AMORTISSEUR_HAUT), origine(joindre("BequilleLaterale", laterale), PIVOT_BEQUILLE)]
    # Le moteur du G6 porte la roue arrière : tout ce groupe tourne autour de son pivot.
    groupe = bpy.data.objects.new("GroupeMoteur", None)
    bpy.context.collection.objects.link(groupe)
    groupe.location = b(PIVOT_MOTEUR)
    mobiles = [joindre("Moteur", bloc), joindre("Admission", admission), joindre("Transmission", transmission), joindre("Echappement", echappement),
               joindre("GardeBoueArriere", garde_boue), joindre("BequilleCentrale", centrale), roue("RoueArriere", ARRIERE, True)]
    for o in mobiles:
        o.parent = groupe
        o.location = o.location - groupe.location
    objets += mobiles
    haut, basse = direction()
    guidon = origine(joindre("Direction", haut), HAUT_COLONNE)
    fourche = origine(joindre("FourcheBasse", basse), HAUT_COLONNE)
    fourche.parent = guidon
    fourche.location = (0, 0, 0)
    avant = roue("RoueAvant", AVANT, True)
    avant.parent = guidon
    avant.location = avant.location - guidon.location
    ecran = origine(baisser([face_compteur()])[0], HAUT_COLONNE)
    ecran.parent = guidon
    ecran.location = (0, 0, 0)
    retros = [origine(joindre(nom, baisser(retroviseur(s))), HAUT_COLONNE) for nom, s in (("RetroviseurGauche", -1), ("RetroviseurDroit", 1))]
    for o in retros:
        o.parent = guidon
        o.location = (0, 0, 0)
    tete = [origine(joindre(nom, baisser(pieces)), HAUT_COLONNE) for nom, pieces in
            (("TeteAvant", tete_avant()), ("TeteArriere", tete_arriere()), ("Phare", phare()), ("VerrePhare", verre_phare()))]
    for o in tete:
        o.parent = guidon
        o.location = (0, 0, 0)
    leviers = [origine(joindre(nom, baisser(levier(s))), HAUT_COLONNE) for nom, s in (("LevierGauche", -1), ("LevierDroit", 1))]
    for o in leviers:
        o.parent = guidon
        o.location = (0, 0, 0)
    objets += [guidon, fourche, avant, ecran] + retros + tete + leviers
    return objets


# Le même scooter en gros morceaux, moins chers à dessiner. Le jeu les montre tant que rien n'est cassé, puis les pièces.
# Le nom du lot est aussi dans la fiche de la moto (jeu/moto/fiches/) : l'essai fiche.gd compare les deux.
LOTS = {"LotAvant": ["FaceAvant", "Ecusson", "OptiqueGauche", "OptiqueDroite", "AileGauche", "AileDroite"],
        "LotArriere": ["FlancGauche", "FlancDroit", "Aileron", "FeuArriere", "BlocFume", "Bavette"],
        "LotFixe": ["Carenages", "Plancher", "Tablier", "Selle", "Bequilles"]}
LOTS["LotEntier"] = LOTS["LotAvant"] + LOTS["LotArriere"] + LOTS["LotFixe"]
LOT_TETE = ["Direction", "TeteAvant", "TeteArriere", "Phare", "LevierGauche", "LevierDroit"]
LOT_BAS = ["Moteur", "Admission", "Transmission", "GardeBoueArriere", "BequilleCentrale"]


def lot(nom, noms, deplacer):
    copies = []
    for n in noms:
        o = bpy.data.objects[n].copy()
        o.data = o.data.copy()
        o.parent = None
        if deplacer:                                            # chaque pièce a son point d'attache : on revient au zéro du scooter
            o.data.transform(Matrix.Translation(o.location))
        o.location = (0, 0, 0)
        bpy.context.collection.objects.link(o)
        copies.append(o)
    return joindre(nom, copies)


def regrouper():
    lots = [lot(nom, noms, True) for nom, noms in LOTS.items()]
    for nom, noms, parent in (("LotTete", LOT_TETE, "Direction"), ("LotBas", LOT_BAS, "GroupeMoteur")):
        o = lot(nom, noms, False)
        o.parent = bpy.data.objects[parent]
        o.location = bpy.data.objects[noms[0]].location if parent == "GroupeMoteur" else (0, 0, 0)
        lots.append(o)
    return lots


REGARD, RECUL_FIN = (0.45, 0.45, 1.0), 1.6       # pour regarder.py : d'où on regarde


def etapes():
    """Les étapes montrées par regarder.py : (titre, texte, faire, point regardé, distance)."""
    return [("Le guidon", "Le cintre, les poignées et deux petits pieds pour les rétroviseurs.", lambda: direction()[0], (0, 1.05, -0.38), 1.6),
            ("Les leviers de frein", "Deux pièces à part, avec une boule au bout.", lambda: baisser(levier(-1) + levier(1)), (0, 0.98, -0.40), 1.2),
            ("Les rétroviseurs", "Un bras plat percé de deux fentes, une coque à six côtés et la glace. Mesurés sur tes photos.", lambda: baisser(retroviseur(-1) + retroviseur(1)), (0, 1.15, -0.38), 1.4),
            ("La selle", "Dessus lisse, côtés mats, jonc clair et surpiqûres.", selle, (0, 0.82, 0.25), 1.4)]


def etapes_tete():
    """La tête, pièce par pièce, pour regarder.py."""
    return [("La coque noire", "Elle porte le compteur, côté pilote, et descend derrière le cou.", lambda: baisser(tete_arriere()), (0, 0.98, -0.40), 1.0),
            ("L'intérieur du phare", "Un cadre noir, des miroirs plats qui renvoient la lumière, une bande striée et l'ampoule.", lambda: baisser(phare()), (0, 0.95, -0.52), 0.8),
            ("La coque rouge", "Des points mesurés sur tes photos, reliés par des faces. Les arêtes marquées restent vives.", lambda: baisser(tete_avant()), (0, 0.96, -0.47), 1.0),
            ("Le verre", "Une peau fine et bombée. Le jeu la rend transparente.", lambda: baisser(verre_phare()), (0, 0.95, -0.52), 0.8)]


def etapes_nez():
    """Le nez, pièce par pièce, pour regarder.py."""
    vu = (0, 0.63, -0.68)
    return [("L'intérieur noir", "Il porte tous les panneaux. Côté jambes : vide-poche, bouchon d'essence et clé.", tablier, (0, 0.60, -0.55), 1.5),
            ("Le panneau rouge", "20 points mesurés sur tes photos. Les arêtes vives font le pli du milieu et les plis des côtés.", face_avant, vu, 1.4),
            ("L'écusson", "La plaque en carbone, son bord noir en biseau et le logo.", ecusson_avant, (0, 0.74, -0.66), 0.9),
            ("Les optiques", "Un fond noir, la lame claire, le feu de jour avec ses petites lampes, puis le verre fumé.", lambda: optique(-1) + optique(1), vu, 1.2),
            ("Les ailes", "La bande argentée, l'aile rouge avec son pli, puis le bas qui passe au-dessus de la roue.", lambda: aile(-1) + aile(1), vu, 1.6)]


def etapes_arriere():
    """L'arrière, pièce par pièce, pour regarder.py."""
    vu = (0, 0.78, 0.60)
    return [("Les flancs", "Le rouge finit en lance sur la vitre fumée. Dessous, la grande lame grise et son filet clair.", lambda: flanc(-1) + flanc(1), (0, 0.65, 0.35), 1.8),
            ("Le bloc fumé", "Une vitre noire pliée, au bas en W. Les clignotants sont dedans.", bloc_fume, vu, 1.2),
            ("L'aileron", "Deux poignées épaisses qui se rejoignent derrière. Le bord est creusé en V.", aileron, (0, 0.88, 0.62), 1.2),
            ("Le feu arrière", "Il remplit le V : une bande rouge et onze petites lampes.", feu_arriere, (0, 0.94, 0.81), 0.7),
            ("Le bec et la bavette", "Le bec passe sous la vitre, la bavette descend derrière la roue.", lambda: bavette()[0], (0, 0.58, 0.75), 1.4)]


def enregistrer(objets):
    for o in objets:
        print(f"  {o.name:16s} {triangles(o):6d} triangles, {len(o.data.materials)} matières")
    print("  TOTAL", sum(triangles(o) for o in objets))
    bpy.context.view_layer.update()
    for o in regrouper():
        print(f"  {o.name:16s} {triangles(o):6d} triangles, {len(o.data.materials)} matières (lot)")
    bpy.ops.export_scene.gltf(filepath=str(SORTIE), export_format="GLB", export_apply=True, export_yup=True, export_animations=False,
                              export_cameras=False, export_lights=False)
    fichier = RACINE / "build/scooter_g6.blend"
    fichier.parent.mkdir(exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(fichier))


def apercu(objets, dossier):
    """Quelques images de contrôle."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 10
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = 900, 760
    monde = bpy.data.worlds.new("monde")
    sc.world = monde
    monde.use_nodes = True
    monde.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.70, 0.80, 1)
    bpy.ops.mesh.primitive_plane_add(size=30)
    soleil = bpy.data.lights.new("soleil", "SUN")
    soleil.energy, soleil.angle = 3.0, 0.05
    lampe = bpy.data.objects.new("soleil", soleil)
    lampe.rotation_euler = (0.5, 0.35, 0)
    sc.collection.objects.link(lampe)
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    vues = {"selle": ((-1.5, 1.35, 0.85), (0, 0.80, 0.25), 55), "retro": ((-0.5, 1.45, 0.75), (-0.08, 1.15, -0.36), 62), "retro_f": ((0.5, 1.25, -1.6), (0.05, 1.13, -0.38), 75), "queue": ((0.3, 1.15, 1.95), (0, 0.80, 0.66), 70), "queue_d": ((1.3, 0.95, 1.35), (0.05, 0.78, 0.55), 62), "queue_g": ((-1.5, 1.05, 0.75), (-0.05, 0.76, 0.50), 62), "gauche": ((-3.6, 0.95, 0.0), (0, 0.80, 0), 50), "face": ((0, 1.0, -3.6), (0, 0.80, 0), 50), "cote": ((3.6, 0.95, 0.0), (0, 0.80, 0), 50), "avant": ((1.9, 1.3, -2.7), (0, 0.78, -0.05), 50), "arriere": ((0.35, 1.45, 3.4), (0, 0.80, 0), 50),
            "arriere34": ((-2.0, 1.1, 2.5), (0, 0.78, 0.05), 50), "nez": ((0.75, 0.95, -1.9), (0, 0.63, -0.68), 60), "nez_g": ((-0.45, 0.72, -2.0), (0, 0.63, -0.68), 60), "nez_p": ((1.9, 0.65, -0.68), (0, 0.63, -0.68), 60), "tete": ((0.55, 1.18, -1.35), (0, 1.01, -0.48), 70), "tete_f": ((0, 1.0, -1.6), (0, 1.00, -0.48), 90), "tete_p": ((1.5, 1.05, -0.48), (0, 1.00, -0.46), 90), "guidon": ((0, 1.53, 0.07), (0, 1.12, -1.2), 24), "detail": ((0.6, 0.85, 1.9), (0.02, 0.58, 0.6), 60),
            "compteur": ((0, 1.45, 0.05), (0, 1.09, -0.36), 70), "compteur_c": ((-0.75, 1.25, -0.15), (0, 1.07, -0.38), 70),
            "moteur_g": ((-1.5, 0.62, 0.05), (0, 0.29, 0.25), 60), "moteur_d": ((1.45, 0.60, 0.05), (0, 0.29, 0.28), 60)}
    if "--photo" in sys.argv:                                   # même point de vue qu'une photo : nom F L H puis position et 9 cosinus
        i = sys.argv.index("--photo")
        nom, (f, l, h, *v) = sys.argv[i + 1], [float(x) for x in sys.argv[i + 2].split(",")]
        d, bas, av = b(v[3:6]), b(v[6:9]), b(v[9:12])
        m = Matrix((d, -bas, -av)).transposed().to_4x4()
        m.translation = b(v[:3])
        cam.matrix_world = m
        cam.data.sensor_width, cam.data.sensor_fit = 36, "HORIZONTAL"
        cam.data.lens, cam.data.clip_start = 36 * f / l, 0.02
        sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = int(l), int(h), 50
        for o in objets:
            o.hide_render = False
        sc.render.filepath = f"{dossier}/ph_{nom}.png"
        bpy.ops.render.render(write_still=True)
        return
    if "--nu" in sys.argv:                                      # sans carrosserie ni pilote : pour voir le moteur
        for o in objets:
            o.hide_render = o.name in ("Carenages", "Selle")
    choix = [a for a in sys.argv if a in vues]
    for nom, (pos, vise, focale) in vues.items():
        if choix and nom not in choix:
            continue
        cam.location = b(pos)
        cam.rotation_euler = (b(vise) - b(pos)).to_track_quat("-Z", "Y").to_euler()
        cam.data.lens, cam.data.clip_start = focale, 0.02
        sc.render.filepath = f"{dossier}/bl_{nom}.png"
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    objets = construire()
    if "--sans-fichier" not in sys.argv:
        enregistrer(objets)
    if "--apercu" in sys.argv:
        apercu(objets, sys.argv[sys.argv.index("--apercu") + 1])
