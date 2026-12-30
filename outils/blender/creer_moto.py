"""Construit le scooter Kymco G6 et son pilote, puis les enregistre pour Godot.

    blender --background --python outils/blender/creer_moto.py -- [--sans-fichier] [--apercu dossier [vue...]]

Tailles : site officiel (longueur 1,85 m, largeur 0,735 m, empattement 1,26 m, selle 0,785 m), pilote de 1,68 m.
Mesures générales et moteur : manuel Kymco G6 150. Formes et couleurs : photos de Michel du 30 décembre 2026 (avant, côtés, arrière, compteur, moteur).
Les objets gardent les noms lus par jeu/moto/visuel/moto_visuel.gd.
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from formes import (arrondir, b, bande, biseau, boule, bruit, courbe, ecusson, fondre, joindre, matiere, miroir, nappe, objet, origine,
                    peau, plaque, poser, ressort, texte, texte_sur, tourne, triangles, tube)

RACINE = Path(__file__).resolve().parents[2]
SORTIE = RACINE / "jeu/moto/visuel/scooter_g6.glb"
# Les points sont donnés par rapport à la carrosserie. Entre les roues : 1,26 m (manuel Kymco). Le milieu des
# roues est 5,5 cm devant le zéro : le jeu recule tout le modèle d'autant (DECALAGE dans moto_visuel.gd).
AVANT, ARRIERE = (0, 0.23, -0.685), (0, 0.243, 0.575)    # pneus 110/70-12 et 130/70-12
HAUT_COLONNE = (0, 1.01, -0.36)          # mêmes valeurs que dans moto_visuel.gd
COUDE, MAIN = (0.27, 1.08, -0.06), (0.30, 1.02, -0.35)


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
    matiere("miroir", "b9c6d2", 1.0, 0.06)
    matiere("selle", "1a1a1c", 0.0, 0.55)
    matiere("couture", "c08a5a", 0.0, 0.7)
    matiere("tee_shirt", "17171a", 0.0, 0.92)
    matiere("jogging", "9aa0ba", 0.0, 0.95)
    matiere("peau", "6b4531", 0.0, 0.6)
    matiere("basket", "e4e2dd", 0.0, 0.7)
    matiere("casque", "e9e9e9", 0.0, 0.18)
    matiere("argent", "626366", 0.5, 0.36)
    matiere("clair", "a9b1b3", 0.4, 0.35)
    matiere("carbone", "2c2e33", 0.3, 0.35)
    matiere("ecran", "8f957f", 0.0, 0.3, 0.35)
    matiere("vert", "0fa36b", 0.0, 0.3, 0.3)
    matiere("visiere", "0c0e12", 0.3, 0.06)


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


def coque_arriere():
    """Panneaux séparés. Les points viennent du calcul 3D fait sur 7 photos (voir docs/DECISIONS.md, 39)."""
    p = [peau("coeur", [profil(-0.05, 0.085, 0.64, 0.37), profil(0.05, 0.115, 0.65, 0.36), profil(0.20, 0.145, 0.69, 0.38), profil(0.40, 0.150, 0.77, 0.50),
                        profil(0.56, 0.152, 0.86, 0.60), profil(0.66, 0.134, 0.885, 0.68)], "plastique", vives={2: 0.5, 8: 0.5, 4: 0.5, 6: 0.5})]
    for s in (-1, 1):
        def cote(points):
            return [(s * x, h, z) for x, h, z in points]
        def panneau(nom, haut, bas, mat, bombe=0.008, **k):
            p.append(bande(nom, cote(haut), cote(bas), mat, bombe, **k))
        # Rouge : l'aile qui monte vers l'arrière, puis le bas du flanc
        panneau("aile", [(0.120, 0.474, -0.022), (0.146, 0.548, 0.020), (0.162, 0.618, 0.119), (0.170, 0.672, 0.255), (0.172, 0.722, 0.348), (0.170, 0.778, 0.45), (0.163, 0.828, 0.55), (0.155, 0.852, 0.628)],
                [(0.122, 0.458, -0.020), (0.160, 0.500, 0.070), (0.180, 0.532, 0.150), (0.189, 0.565, 0.260), (0.190, 0.618, 0.375), (0.183, 0.692, 0.490), (0.167, 0.782, 0.592), (0.156, 0.835, 0.640)], "rouge", 0.012)
        panneau("flanc", [(0.179, 0.546, 0.120), (0.188, 0.562, 0.190), (0.191, 0.584, 0.260), (0.191, 0.632, 0.385)],
                [(0.177, 0.365, 0.085), (0.187, 0.356, 0.140), (0.192, 0.378, 0.205), (0.193, 0.585, 0.392)], "rouge", 0.008)
        panneau("garniture", [(0.121, 0.456, -0.018), (0.154, 0.494, 0.065), (0.172, 0.522, 0.120)], [(0.119, 0.438, -0.015), (0.150, 0.452, 0.050), (0.170, 0.456, 0.108)], "argent", 0.004)
        for i in range(3):
            h = 0.425 - 0.022 * i
            p.append(tube("ouie", cote([(0.112, h, -0.01), (0.150, h - 0.010, 0.060 - 0.006 * i)]), 0.007, "noir_brillant", 6, 0.6))
        # Bande rouge qui passe sous la poignée et borde le haut de la vitre fumée
        panneau("bordure", [(0.172, 0.742, 0.40), (0.166, 0.812, 0.52), (0.152, 0.878, 0.63), (0.108, 0.904, 0.735), (0.055, 0.914, 0.785), (0.0, 0.916, 0.800)],
                [(0.174, 0.722, 0.40), (0.168, 0.790, 0.52), (0.154, 0.856, 0.63), (0.112, 0.884, 0.735), (0.056, 0.894, 0.785), (0.0, 0.896, 0.798)], "rouge", 0.003, epais=0.012)
        # Grande lame grise, vitre fumée au-dessus, filet argenté entre les deux
        panneau("lame", [(0.195, 0.374, 0.215), (0.197, 0.480, 0.310), (0.194, 0.575, 0.392), (0.190, 0.652, 0.482), (0.173, 0.702, 0.590), (0.149, 0.755, 0.692)],
                [(0.191, 0.350, 0.196), (0.195, 0.376, 0.270), (0.191, 0.464, 0.395), (0.183, 0.540, 0.498), (0.167, 0.612, 0.590), (0.140, 0.690, 0.690)], "argent", 0.008)
        panneau("fume", [(0.189, 0.664, 0.474), (0.176, 0.752, 0.555), (0.158, 0.832, 0.635), (0.134, 0.874, 0.680)],
                [(0.190, 0.654, 0.484), (0.175, 0.706, 0.585), (0.158, 0.738, 0.650), (0.147, 0.764, 0.692)], "noir_brillant", 0.004)
        p.append(tube("filet_flanc", courbe(cote([(0.196, 0.655, 0.478), (0.180, 0.706, 0.588), (0.152, 0.760, 0.694)]), 5), 0.0045, "metal", 6))
        # Fourchette grise : elle revient vers la bavette, avec son bord clair et son creux noir
        panneau("fourchette", [(0.180, 0.622, 0.530), (0.174, 0.660, 0.600), (0.163, 0.678, 0.640), (0.132, 0.652, 0.690), (0.104, 0.630, 0.712)],
                [(0.180, 0.575, 0.530), (0.174, 0.592, 0.600), (0.163, 0.606, 0.655), (0.132, 0.602, 0.705), (0.104, 0.592, 0.725)], "argent", 0.003)
        panneau("creux", [(0.183, 0.624, 0.560), (0.177, 0.640, 0.610), (0.168, 0.648, 0.645)], [(0.183, 0.606, 0.560), (0.177, 0.618, 0.610), (0.167, 0.642, 0.650)], "noir_brillant", 0.001)
        panneau("bord_clair", [(0.168, 0.692, 0.648), (0.142, 0.667, 0.690), (0.116, 0.642, 0.722)], [(0.150, 0.674, 0.656), (0.124, 0.648, 0.698), (0.098, 0.622, 0.728)], "metal", 0.0)
        # Poignée du passager : large au milieu, elle se resserre jusqu'au feu
        panneau("poignee_arriere", [(0.172, 0.700, 0.345), (0.199, 0.752, 0.395), (0.202, 0.800, 0.455), (0.198, 0.858, 0.555), (0.178, 0.925, 0.680), (0.132, 0.968, 0.785), (0.078, 0.993, 0.838)],
                [(0.172, 0.692, 0.347), (0.199, 0.712, 0.402), (0.202, 0.757, 0.472), (0.198, 0.812, 0.565), (0.180, 0.880, 0.690), (0.136, 0.928, 0.792), (0.082, 0.958, 0.842)], "rouge", 0.006, epais=0.024)
        # Autocollant G6
        d, h = ((0, 0.42, 1), (0, 1, 0)) if s < 0 else ((0, -0.42, -1), (0, 1, 0))
        p.append(texte("g6_ombre", "G6", 0.088, (s * 0.2010, 0.612, 0.262), d, h, "noir_brillant", 0.35, 0.006))
        p.append(texte("g6", "G6", 0.088, (s * 0.2025, 0.612, 0.262), d, h, "casque", 0.35, 0.0015))
    # Dessus rouge entre les poignées : trou derrière la selle, bord creusé en V, feu dans la tranche
    p.append(nappe("plateau", [[(0, 0.936, 0.690), (0.045, 0.938, 0.688), (0.095, 0.938, 0.690), (0.180, 0.916, 0.668)],
                               [(0, 0.950, 0.745), (0.045, 0.956, 0.747), (0.095, 0.958, 0.748), (0.156, 0.946, 0.738)],
                               [(0, 0.968, 0.826), (0.035, 0.978, 0.834), (0.070, 0.990, 0.842), (0.082, 0.990, 0.838)]], "rouge", {0: 0.7}, 0.014))
    p.append(nappe("dessous", [[(0, 0.930, 0.836), (0.032, 0.946, 0.838), (0.066, 0.966, 0.842), (0.082, 0.962, 0.838)],
                               [(0, 0.918, 0.815), (0.040, 0.925, 0.808), (0.080, 0.930, 0.800), (0.125, 0.930, 0.785)],
                               [(0, 0.908, 0.765), (0.045, 0.908, 0.755), (0.095, 0.904, 0.735), (0.145, 0.892, 0.690)]], "rouge_sombre", {0: 0.7}, 0.006))
    p.append(nappe("feu_central", [[(0, 0.968, 0.832), (0.034, 0.978, 0.840), (0.068, 0.989, 0.847)], [(0, 0.949, 0.847), (0.032, 0.962, 0.848), (0.064, 0.977, 0.849)],
                                   [(0, 0.931, 0.843), (0.030, 0.946, 0.844), (0.060, 0.965, 0.845)]], "feu", {0: 1.0}, 0.006, 1))
    for i in range(-4, 5):                                      # petites lampes du feu
        x = 0.0125 * i
        p.append(boule("led", (x, 0.941 + 0.45 * abs(x), 0.8475), (0.0035, 0.0035, 0.002), "rouge_sombre", 8))
    # Grande vitre fumée : penchée, bas en W
    p.append(nappe("vitre", [[(0, 0.897, 0.796), (0.056, 0.895, 0.783), (0.108, 0.884, 0.735), (0.140, 0.866, 0.660)],
                             [(0, 0.846, 0.778), (0.060, 0.844, 0.768), (0.114, 0.834, 0.728), (0.148, 0.822, 0.662)],
                             [(0, 0.790, 0.748), (0.058, 0.786, 0.744), (0.112, 0.786, 0.716), (0.150, 0.776, 0.676)],
                             [(0, 0.742, 0.716), (0.055, 0.722, 0.722), (0.084, 0.776, 0.728), (0.148, 0.762, 0.694)]], "noir_brillant", {0: 0.3, 1: 0.9, 2: 0.9}, 0.006, 1))
    vitre = p[-1]
    def trait(points, rayon=0.0016, mat="gris"):
        p.append(tube("trait_vitre", [poser(vitre, q, 0.0006) for q in courbe(points, 4)], rayon, mat, 5))
    trait([(-0.052, 0.880, 0.79), (-0.030, 0.835, 0.79), (0.030, 0.835, 0.79), (0.052, 0.880, 0.79)])
    trait([(-0.030, 0.835, 0.79), (-0.022, 0.800, 0.77), (0, 0.782, 0.76), (0.022, 0.800, 0.77), (0.030, 0.835, 0.79)])
    for s in (-1, 1):                                           # clignotants derrière la vitre
        trait([(s * 0.066, 0.888, 0.78), (s * 0.072, 0.835, 0.76), (s * 0.070, 0.775, 0.74)])
    # Joues noires sous la vitre, jusqu'au bec
    p.append(nappe("joues", [[(0, 0.744, 0.706), (0.055, 0.724, 0.712), (0.086, 0.776, 0.718), (0.147, 0.760, 0.688)],
                             [(0, 0.690, 0.700), (0.055, 0.690, 0.704), (0.095, 0.710, 0.712), (0.146, 0.700, 0.680)],
                             [(0, 0.640, 0.690), (0.055, 0.640, 0.694), (0.095, 0.640, 0.700), (0.135, 0.640, 0.676)]], "gris", {1: 0.9, 2: 0.9}, 0.006, 1))
    return p


def bavette():
    """Bec noir sous la vitre, puis longue bavette en pointe avec son support de plaque."""
    def z(h):
        return 0.735 + (0.645 - h) * 0.515
    # Bec : large en haut, il finit en bout coupé
    p = [peau("bec", [[(-x0, h0, z0), (-x0 * 0.45, h0 + 0.012, z0), (x0 * 0.45, h0 + 0.012, z0), (x0, h0, z0), (x0 * 0.92, h1, z0 - 0.02), (-x0 * 0.92, h1, z0 - 0.02)]
                      for x0, h0, z0, h1 in ((0.118, 0.714, 0.700, 0.650), (0.096, 0.694, 0.756, 0.622), (0.062, 0.662, 0.806, 0.604), (0.034, 0.636, 0.836, 0.604))],
              "plastique", 0)]
    biseau(p[0], 0.008)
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
    p.append(peau("garde_boue_arriere", arc, "plastique", 1))
    return p


def selle():
    def coupe(z, large, haut, bas):
        return miroir([(0, haut, z), (large * 0.62, haut - 0.002, z), (large * 0.96, haut - 0.026, z), (large, bas, z), (0, bas, z)])
    siege = peau("selle", [coupe(-0.150, 0.060, 0.722, 0.650), coupe(-0.105, 0.098, 0.768, 0.615), coupe(0.05, 0.134, 0.788, 0.610), coupe(0.18, 0.152, 0.793, 0.650),
                           coupe(0.270, 0.156, 0.822, 0.690), coupe(0.330, 0.153, 0.900, 0.722), coupe(0.44, 0.146, 0.946, 0.775), coupe(0.555, 0.128, 0.964, 0.850),
                           coupe(0.625, 0.100, 0.960, 0.902), coupe(0.652, 0.070, 0.944, 0.915)], "selle", vives={3: 0.6, 5: 0.6})
    p = [siege]
    def fil(points, rayon, mat):
        p.append(tube("couture", [poser(siege, q, 0.0012) for q in courbe(points, 10)], rayon, mat, 5))
    # Coutures claires : tour du dossier, puis descente sur le côté
    fil([(-0.166, 0.665, 0.200), (-0.158, 0.78, 0.270), (-0.105, 0.90, 0.325), (0, 0.905, 0.332), (0.105, 0.90, 0.325), (0.158, 0.78, 0.270), (0.166, 0.665, 0.200)], 0.0030, "couture")
    fil([(-0.142, 0.875, 0.325), (-0.140, 0.925, 0.46), (-0.118, 0.945, 0.58), (-0.070, 0.94, 0.645), (0.070, 0.94, 0.645), (0.118, 0.945, 0.58), (0.140, 0.925, 0.46), (0.142, 0.875, 0.325)], 0.0030, "couture")
    for i in range(5):                                          # surpiqûres : droites devant, en pointe derrière
        z = -0.06 + 0.055 * i
        fil([(-0.085, 0.80, z), (0, 0.80, z - 0.012), (0.085, 0.80, z)], 0.0022, "noir_brillant")
    for i in range(4):
        z = 0.375 + 0.055 * i
        fil([(-0.100, 0.98, z + 0.035), (0, 0.98, z), (0.100, 0.98, z + 0.035)], 0.0022, "noir_brillant")
    for s in (-1, 1):
        d = (0, 0.55, 1) if s < 0 else (0, -0.55, -1)
        p.append(texte_sur(siege, "selle_mot", "KYMCO", 0.040, (s * 0.16, 0.795, 0.36), d, (0, 1, 0), "plastique", 0.0015))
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


def tablier():
    """Avant du scooter en panneaux séparés, comme le vrai. Points mesurés en 3D sur les photos."""
    # Grand panneau rouge du milieu : arête centrale, puis pli, puis bord ; en bas, bout coupé
    face = nappe("face", [[(0, 0.850, -0.570), (0.060, 0.846, -0.556), (0.115, 0.840, -0.530), (0.150, 0.838, -0.510), (0.176, 0.832, -0.486)],
                          [(0, 0.795, -0.625), (0.058, 0.788, -0.612), (0.106, 0.780, -0.585), (0.152, 0.778, -0.552), (0.184, 0.774, -0.510)],
                          [(0, 0.720, -0.697), (0.050, 0.712, -0.685), (0.088, 0.706, -0.660), (0.140, 0.714, -0.602), (0.183, 0.732, -0.535)],
                          [(0, 0.638, -0.778), (0.042, 0.628, -0.760), (0.070, 0.622, -0.742), (0.098, 0.634, -0.702), (0.118, 0.652, -0.655)],
                          [(0, 0.558, -0.838), (0.038, 0.550, -0.818), (0.058, 0.545, -0.803), (0.070, 0.548, -0.785), (0.078, 0.556, -0.765)],
                          [(0, 0.468, -0.890), (0.030, 0.460, -0.871), (0.041, 0.456, -0.866), (0.046, 0.453, -0.861), (0.049, 0.450, -0.855)],
                          [(0, 0.390, -0.920), (0.024, 0.401, -0.902), (0.032, 0.405, -0.898), (0.035, 0.406, -0.894), (0.037, 0.408, -0.888)]],
                 "rouge", {0: 1.0, 1: 0.2, 2: 1.0, 3: 0.4}, 0.008, 2)
    p = [face]
    # Intérieur noir : tient les panneaux et ferme l'avant
    def coupe(h, x, milieu, avant, arriere):
        return miroir([(0, h, milieu), (0.092, h, milieu), (x - 0.022, h, avant), (x, h, avant + 0.022), (x, h, arriere), (0, h, arriere)])
    p.append(peau("interieur", [coupe(0.868, 0.140, -0.480, -0.470, -0.430), coupe(0.835, 0.164, -0.520, -0.495, -0.410), coupe(0.740, 0.172, -0.540, -0.530, -0.400),
                                coupe(0.640, 0.166, -0.600, -0.640, -0.395), coupe(0.550, 0.168, -0.640, -0.700, -0.385), coupe(0.500, 0.166, -0.600, -0.700, -0.380), coupe(0.445, 0.172, -0.415, -0.620, -0.370),
                                coupe(0.370, 0.174, -0.385, -0.545, -0.345), coupe(0.290, 0.168, -0.370, -0.455, -0.330), coupe(0.215, 0.140, -0.365, -0.420, -0.330)],
                  "plastique", 1, vives={3: 0.6, 7: 0.6, 2: 0.4, 8: 0.4}))
    # Écusson en carbone avec le logo
    def arete(h):                                               # la surface vue de face, au milieu
        _, q, _, _ = face.ray_cast(b((0.0005, h, -2)), b((0, 0, 1)))
        return (0, h, -q.y - 0.007)
    demi = [(0.848, -0.570, 0.114), (0.812, -0.605, 0.090), (0.768, -0.645, 0.074), (0.690, -0.720, 0.047), (0.634, -0.770, 0.003)]
    p.append(nappe("carbone", [[poser(face, (x * k, h, z), 0.006) if k else arete(h) for k in (0, 0.33, 0.66, 0.9, 1.0)] for h, z, x in [tuple(q) for q in courbe(demi, 4)]],
                   "carbone", {0: 1.0, 4: 0.6}, 0.006, 1))
    p.append(tube("bord_carbone", [poser(face, (s * x, h, z), 0.004) for s, l in ((-1, demi), (1, demi[::-1])) for h, z, x in l], 0.0045, "noir_brillant", 6))
    logo = poser(face, (0, 0.806, -0.62), 0.0075)
    p.append(boule("logo", logo, (0.026, 0.0125, 0.0125), "etrier", 18))
    p.append(texte("logo_k", "K", 0.019, (0, logo[1] + 0.0045, logo[2] - 0.0120), (-1, 0, 0), (0, 1, 0.38), "casque", 0.0, 0.001))
    for s in (-1, 1):
        def cote(points):
            return [(s * x, h, z) for x, h, z in points]
        def panneau(nom, haut, bas, mat, bombe=0.004, **k):
            p.append(bande(nom, cote(haut), cote(bas), mat, bombe, **k))
        # Optique fumée en losange, cadre gris, feu de jour blanc avec ses petites lampes
        panneau("cadre_optique", [(0.187, 0.738, -0.528), (0.140, 0.684, -0.618), (0.090, 0.612, -0.712), (0.060, 0.520, -0.812), (0.047, 0.452, -0.868)],
                [(0.189, 0.700, -0.520), (0.178, 0.618, -0.610), (0.128, 0.530, -0.735), (0.080, 0.468, -0.825), (0.049, 0.440, -0.870)], "gris", 0.002)
        panneau("optique", [(0.189, 0.726, -0.534), (0.143, 0.672, -0.626), (0.096, 0.602, -0.718), (0.066, 0.520, -0.812), (0.052, 0.462, -0.868)],
                [(0.192, 0.700, -0.526), (0.182, 0.620, -0.616), (0.131, 0.534, -0.742), (0.084, 0.474, -0.830), (0.054, 0.450, -0.872)], "noir_brillant", 0.006)
        optique = p[-1]
        panneau("feu_jour", [(0.160, 0.684, -0.604), (0.124, 0.622, -0.698), (0.098, 0.572, -0.760), (0.070, 0.500, -0.836)],
                [(0.167, 0.674, -0.602), (0.133, 0.610, -0.698), (0.106, 0.558, -0.762), (0.074, 0.490, -0.840)], "casque", 0.002, rangs=1)
        for i in range(9):                                      # petites lampes le long du feu de jour
            t = i / 8
            q = Vector((0.170, 0.664, -0.606)).lerp(Vector((0.082, 0.492, -0.836)), t)
            p.append(boule("led_jour", poser(optique, (s * (q.x + 0.004 + 0.012 * math.sin(math.pi * t)), q.y, q.z), 0.0), (0.0042, 0.0042, 0.0042), "gris", 8))
        p.append(tube("fond_optique", cote([(0.183, 0.690, -0.545), (0.176, 0.625, -0.630), (0.130, 0.548, -0.745)]), [0.004, 0.006, 0.003], "carbone", 6))
        # Bande argentée
        panneau("bande_argent", [(0.186, 0.640, -0.565), (0.183, 0.606, -0.620), (0.134, 0.520, -0.752), (0.086, 0.460, -0.838), (0.048, 0.438, -0.880)],
                [(0.188, 0.628, -0.562), (0.186, 0.580, -0.628), (0.137, 0.486, -0.768), (0.084, 0.430, -0.858), (0.037, 0.407, -0.896)], "clair", 0.002)
        # Aile rouge : détachée, pointe en haut vers les jambes, bout coupé près du nez
        panneau("aile_avant", [(0.176, 0.660, -0.492), (0.189, 0.622, -0.565), (0.188, 0.576, -0.632), (0.139, 0.482, -0.772), (0.086, 0.426, -0.860), (0.060, 0.413, -0.890)],
                [(0.180, 0.640, -0.496), (0.194, 0.560, -0.575), (0.193, 0.500, -0.655), (0.150, 0.430, -0.760), (0.094, 0.406, -0.846), (0.060, 0.400, -0.886)], "rouge", 0.007, epais=0.012)
        # Bas du tablier rouge : il passe en arche au-dessus de la roue et rejoint le plancher
        panneau("arche", [(0.190, 0.505, -0.652), (0.189, 0.440, -0.605), (0.187, 0.365, -0.548), (0.184, 0.305, -0.478), (0.181, 0.282, -0.436)],
                [(0.152, 0.428, -0.752), (0.150, 0.404, -0.640), (0.150, 0.345, -0.545), (0.152, 0.255, -0.468), (0.152, 0.198, -0.424)], "rouge", 0.010, epais=0.010)
        # Catadioptre orange, à plat sur le côté noir
        p.append(tube("catadioptre", [(s * 0.172, 0.488, -0.572), (s * 0.184, 0.488, -0.574)], [0.025, 0.022], "orange", 20))
        p.append(tube("catadioptre_bord", [(s * 0.170, 0.488, -0.572), (s * 0.180, 0.488, -0.573)], 0.029, "plastique", 20))
        q = (s * 0.166, 0.785, -0.545)
        if s > 0:                                               # l'emblème n'est qu'à gauche, comme sur le vrai
            continue
        p.append(texte_sur(face, "g6_avant_fond", "G6", 0.062, q, (-0.5, 0.75, 0.7) if s < 0 else (-0.5, -0.75, -0.7), (0, 1, 0.3), "noir_brillant", 0.0035, penche=0.3, gras=0.005))
        p.append(texte_sur(face, "g6_avant", "G6", 0.062, q, (-0.5, 0.75, 0.7) if s < 0 else (-0.5, -0.75, -0.7), (0, 1, 0.3), "metal", 0.005, penche=0.3, gras=0.001))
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
    bloc, admission, transmission, amortisseurs, echappement = [], [], [], [], []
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
        amortisseurs.append(tube("tige", [bas, haut], 0.011, "metal", 10))
        amortisseurs.append(tube("corps", [bas, bas.lerp(haut, 0.35)], 0.019, "metal", 12))
        amortisseurs.append(tube("chemise", [bas.lerp(haut, 0.25), bas.lerp(haut, 0.95)], 0.021, "plastique", 12))
        amortisseurs.append(ressort("ressort", bas.lerp(haut, 0.18), bas.lerp(haut, 0.92), 0.031, 0.0062, 11, "bleu"))
        for k in (0.165, 0.935):                                # coupelles qui tiennent le ressort
            amortisseurs.append(tube("coupelle", [bas.lerp(haut, k - 0.012), bas.lerp(haut, k + 0.012)], 0.036, "plastique", 16))
        amortisseurs.append(tube("oeil", [bas + Vector((-0.018, 0, 0)), bas + Vector((0.018, 0, 0))], 0.019, "metal", 12))
        amortisseurs.append(tube("vis_oeil", [bas + Vector((s * 0.018, 0, 0)), bas + Vector((s * 0.026, 0, 0))], 0.010, "metal", 6))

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
    return bloc, admission, transmission, amortisseurs, echappement


def bequilles():
    """Béquilles repliées, repose-pieds du passager et crochets (manuel, pages 2-1, 2-2, 3-11 et 3-12)."""
    p = [tube("axe_centrale", [(-0.100, 0.135, 0.125), (0.100, 0.135, 0.125)], 0.011, "plastique", 10)]
    for s in (-1, 1):                                           # béquille centrale : deux jambes et leurs patins
        p.append(tube("jambe", courbe([(s * 0.070, 0.135, 0.125), (s * 0.085, 0.120, 0.220), (s * 0.118, 0.112, 0.330)], 5), 0.0115, "plastique", 10))
        p.append(biseau(objet("patin", *pave((s * 0.121, 0.108, 0.345), (0.016, 0.006, 0.020)), "plastique"), 0.003))
    p.append(tube("traverse", [(-0.090, 0.119, 0.235), (0.090, 0.119, 0.235)], 0.009, "plastique", 8))
    p.append(tube("pedale", courbe([(-0.090, 0.119, 0.235), (-0.150, 0.116, 0.270), (-0.185, 0.122, 0.330)], 5), 0.0085, "plastique", 8))
    p.append(ressort("rappel", (-0.055, 0.128, 0.140), (-0.055, 0.124, 0.215), 0.0075, 0.0018, 9, "metal"))
    # Béquille latérale rouge, couchée sous le plancher à gauche
    p.append(biseau(objet("chape", *pave((-0.135, 0.185, -0.020), (0.012, 0.024, 0.022)), "plastique"), 0.004))
    p.append(tube("laterale", courbe([(-0.150, 0.180, -0.020), (-0.158, 0.172, -0.110), (-0.160, 0.178, -0.225)], 5), [0.0105] * 10 + [0.009], "etrier", 10, 0.7))
    p.append(biseau(objet("pied_lateral", *pave((-0.165, 0.176, -0.235), (0.007, 0.018, 0.020)), "etrier"), 0.004))
    p.append(tube("ergot", [(-0.158, 0.172, -0.130), (-0.185, 0.182, -0.150)], 0.006, "etrier", 8))
    for s in (-1, 1):                                           # repose-pieds du passager, repliés
        p.append(biseau(objet("support_pied", *pave((s * 0.190, 0.372, 0.130), (0.010, 0.022, 0.080)), "plastique"), 0.005))
        p.append(biseau(objet("repose_pied", *pave((s * 0.202, 0.383, 0.122), (0.007, 0.016, 0.066)), "argent"), 0.005))
        for i in range(5):
            p.append(objet("strie", *pave((s * 0.2095, 0.383, 0.074 + 0.024 * i), (0.0012, 0.011, 0.005)), "plastique"))
        p.append(tube("axe_pied", [(s * 0.196, 0.360, 0.196), (s * 0.196, 0.398, 0.196)], 0.006, "metal", 8))
    # Crochets à sacs : sous le guidon et devant la selle
    p.append(tube("crochet_avant", courbe([(0, 0.735, -0.312), (0, 0.722, -0.268), (0, 0.690, -0.258), (0, 0.676, -0.232), (0, 0.698, -0.216)], 5), 0.0058, "plastique", 8))
    p.append(tube("crochet_selle", courbe([(0, 0.608, -0.078), (0, 0.602, -0.112), (0, 0.578, -0.118), (0, 0.568, -0.142), (0, 0.584, -0.154)], 5), 0.0055, "plastique", 8))
    return p


# --- Partie qui tourne avec le guidon --------------------------------------------------------------------

def direction():
    p = []
    pente = (HAUT_COLONNE[2] - AVANT[2]) / (HAUT_COLONNE[1] - AVANT[1])
    def z(h, devant=0.0):                                       # la fourche suit l'axe du guidon jusqu'à la roue
        return HAUT_COLONNE[2] - (HAUT_COLONNE[1] - h) * pente - devant
    n = math.hypot(1, pente)
    for s in (-1, 1):
        x = s * 0.086
        p.append(tube("fourche", [(x, 0.195, z(0.195)), (x, 0.42, z(0.42))], 0.0235, "argent", 14))
        p.append(tube("manchon", [(x, 0.265, z(0.265)), (x, 0.385, z(0.385))], 0.026, "carbone", 14))
        for i in range(10):                                     # damier du manchon, face avant
            for k in (0, 1):
                a = math.radians(-14 + 28 * ((i + k) % 2) + 22 * s)
                h = 0.272 + 0.0115 * i + 0.0055 * k
                p.append(objet("damier", *pave((x + 0.0262 * math.sin(a), h, z(h, 0.0285 * math.cos(a))), (0.0050, 0.0040, 0.0010)), "metal"))
        p.append(texte("manchon_mot", "NISK", 0.030, (s * 0.1138, 0.325, z(0.325)), (0, 1 / n, pente / n), (0, -pente / n, 1 / n) if s > 0 else (0, pente / n, -1 / n), "casque", 0.2, 0.0008))
        p.append(tube("tube", [(x, 0.42, z(0.42)), (x, 0.60, z(0.60))], 0.015, "metal", 12))
    p.append(tube("axe", [(-0.100, 0.23, AVANT[2]), (0.100, 0.23, AVANT[2])], 0.011, "metal", 10))
    p.append(tube("te", [(-0.09, 0.59, z(0.59)), (0.09, 0.59, z(0.59))], 0.020, "plastique", 10))
    p.append(tube("colonne", [(0, 0.60, z(0.60)), (0, 0.80, z(0.80)), (0, 0.88, -0.41), (0, 0.96, -0.395)], [0.020, 0.022, 0.050, 0.066], "plastique", 14))
    p.append(biseau(objet("etrier", *pave((0.092, 0.300, z(0.300) + 0.045), (0.020, 0.036, 0.024)), "etrier"), 0.006))
    # Tête de fourche : phare, compteur, commandes. Coupe anguleuse, bouts droits.
    def coupe(z, large, haut, bas):
        return miroir([(0, haut, z), (large * 0.55, haut - 0.010, z), (large, haut - 0.066, z), (large * 0.96, bas + (haut - bas) * 0.18, z), (large * 0.45, bas, z), (0, bas, z)])
    def couleur(ligne, cote):
        return "rouge" if ligne >= 2 and min(cote, 9 - cote) <= 3 else "plastique"
    tete = peau("tete", [coupe(-0.283, 0.100, 1.060, 0.965), coupe(-0.312, 0.158, 1.082, 0.950), coupe(-0.375, 0.210, 1.106, 0.930),
                         coupe(-0.440, 0.214, 1.104, 0.910), coupe(-0.520, 0.168, 1.070, 0.878), coupe(-0.580, 0.128, 1.036, 0.862), coupe(-0.612, 0.085, 1.016, 0.862)],
                couleur, vives={2: 1.0, 8: 1.0, 1: 0.7, 9: 0.7, 3: 0.9, 7: 0.9, 0: 0.5})
    p.append(tete)
    # Phare : un seul grand verre, creusé en V sur le dessus
    phare = [(0, 0.992, -0.62), (0.058, 1.010, -0.60), (0.122, 1.028, -0.56), (0.114, 0.975, -0.58), (0.078, 0.902, -0.60), (0.034, 0.868, -0.61), (0, 0.862, -0.61),
             (-0.034, 0.868, -0.61), (-0.078, 0.902, -0.60), (-0.114, 0.975, -0.58), (-0.122, 1.028, -0.56), (-0.058, 1.010, -0.60)]
    p.append(ecusson("cadre_phare", tete, [(x * 1.07, 0.945 + (h - 0.945) * 1.07, z) for x, h, z in phare], "gris", 0.004, 3))
    p.append(ecusson("phare", tete, phare, "phare", 0.009, 3))
    for x in (-0.092, -0.072, -0.052, -0.034, 0.034, 0.052, 0.072, 0.092):
        haut_f, bas_f = 0.990 + 0.10 * abs(x), 0.878 + 0.75 * max(0, abs(x) - 0.03)
        p.append(tube("facette", [poser(tete, (x * (1 - 0.35 * k / 4), haut_f + (bas_f - haut_f) * k / 4, -0.61), 0.0092) for k in range(5)], 0.0011, "argent", 5))
    p.append(ecusson("reflecteur", tete, [(0.034 * math.cos(a), 0.945 + 0.036 * math.sin(a), -0.62) for a in (2 * math.pi * i / 12 for i in range(12))], "metal", 0.0105, 1))
    p.append(boule("ampoule", poser(tete, (0, 0.945, -0.62), 0.012), (0.015, 0.015, 0.007), "argent", 14))
    # Compteur en forme de bouclier : cadre argenté, écran à chiffres (le jeu y écrit la vitesse), flèches vertes
    def sur_ecran(x, t, dessus=0.0):
        return (x, 1.0800 + 0.0385 * t + dessus * 0.9, -0.3080 - 0.088 * t + dessus * 0.43)
    def forme(points, mat, dessus, epais=0.003):
        return plaque("compteur", [sur_ecran(x, t, dessus) for x, t in points], epais, mat, 0)
    def bouclier(k):
        demi = [(0, 1.08), (0.045, 1.04), (0.088, 0.88), (0.092, 0.76), (0.066, 0.36), (0.036, 0.02), (0, -0.06)]
        return [(x * k, 0.5 + (t - 0.5) * k) for x, t in demi] + [(-x * k, 0.5 + (t - 0.5) * k) for x, t in reversed(demi) if x]
    p.append(forme(bouclier(1.10), "argent", 0.004, 0.012))
    p.append(forme(bouclier(1.0), "noir_brillant", 0.011))
    p.append(forme([(-0.030, 0.72), (0.030, 0.72), (0.040, 0.46), (0.022, 0.20), (-0.022, 0.20), (-0.040, 0.46)], "ecran", 0.0135))
    for x in (-1, 1):
        p.append(forme([(x * 0.078, 0.86), (x * 0.050, 0.90), (x * 0.054, 0.70)], "vert", 0.0135))
        p.append(tube("trait_cadran", [sur_ecran(x * a, t, 0.0135) for a, t in ((0.048, 0.92), (0.044, 0.55), (0.026, 0.14))], 0.0022, "argent", 6))
        for i in range(5):
            a = math.radians(12 + 17 * i) * x
            p.append(tube("graduation", [sur_ecran(rr * math.sin(a), 0.48 + rr * 10.5 * math.cos(a), 0.0135) for rr in (0.034, 0.041)], 0.0009, "metal", 4))
    p.append(texte("compteur_kymco", "KYMCO", 0.0085, sur_ecran(0, 0.075, 0.0135), (1, 0, 0), (0, 0.4, -0.9), "casque", 0.0, 0.0002))
    # Housse noire sous le compteur, avec G6 KYMCO
    p.append(peau("housse", [[(-0.080, 1.070, -0.296), (0.080, 1.070, -0.296), (0.074, 1.062, -0.330), (-0.074, 1.062, -0.330)],
                             [(-0.078, 1.030, -0.274), (0.078, 1.030, -0.274), (0.074, 1.030, -0.320), (-0.074, 1.030, -0.320)],
                             [(-0.040, 0.965, -0.284), (0.040, 0.965, -0.284), (0.040, 0.965, -0.320), (-0.040, 0.965, -0.320)]], "selle", 1))
    p.append(texte("housse_g6", "G6", 0.044, (0, 1.036, -0.2745), (1, 0, 0), (0, 0.9, -0.42), "casque", 0.0, 0.0015))
    p.append(texte("housse_kymco", "KYMCO", 0.018, (0, 1.006, -0.2745), (1, 0, 0), (0, 1, 0.05), "etrier", 0.0, 0.0006))
    for s in (-1, 1):
        p.append(tube("cintre", [(s * 0.12, 1.015, -0.375), (s * 0.24, 1.01, -0.36)], 0.012, "plastique", 10))
        p.append(tube("poignee", [(s * 0.238, 1.01, -0.36), (s * 0.244, 1.01, -0.36), (s * 0.360, 1.01, -0.36), (s * 0.3675, 1.01, -0.36)],
                      [0.020, 0.0165, 0.0165, 0.019], "pneu", 14))
        p.append(biseau(objet("commandes", *pave((s * 0.212, 1.018, -0.362), (0.030, 0.026, 0.030)), "plastique"), 0.008))
        p.append(boule("bouton", (s * 0.205, 1.026, -0.336), (0.008, 0.006, 0.006), "gris", 10))
        p.append(tube("levier", courbe([(s * 0.215, 1.018, -0.385), (s * 0.255, 1.012, -0.418), (s * 0.345, 1.006, -0.425)], 5), 0.0065, "metal", 8))
        p.append(tube("tige_retro", [(s * 0.150, 1.040, -0.380), (s * 0.160, 1.105, -0.387), (s * 0.196, 1.130, -0.392), (s * 0.258, 1.190, -0.400)], [0.012, 0.012, 0.017, 0.014], "plastique", 8, 0.45))
        forme = [(-0.042, -0.040), (-0.052, 0.012), (-0.022, 0.066), (0.030, 0.074), (0.054, 0.020), (0.022, -0.052)]
        def retro(k, z):
            return [(s * (0.278 + x * k * 1.15), 1.222 + y * k * 1.3, -0.405 + z - 0.05 * x) for x, y in forme]
        p.append(peau("retro", [retro(0.55, -0.030), retro(0.95, -0.018), retro(1.0, 0.0), retro(0.97, 0.006)], "plastique", 1, vives={i: 0.7 for i in range(6)}))
        p.append(plaque("glace", retro(0.86, 0.0085), 0.002, "miroir", 0))
        p += main(s)
    return p


def pave(c, d):
    points = [(c[0] + i * d[0], c[1] + j * d[1], c[2] + k * d[2]) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]
    return points, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]


def main(s):
    """Main fermée sur la poignée : paume, quatre doigts, pouce."""
    p = [boule("paume", (s * 0.301, 1.026, -0.334), (0.044, 0.020, 0.032), "peau", 14)]
    for i in range(4):
        x, r = s * (0.268 + 0.0215 * i), 0.0265
        doigt = [(x, 1.01 + r * math.sin(a), -0.36 - r * math.cos(a) * 1.05) for a in (math.radians(d) for d in (125, 90, 50, 10, -30, -65))]
        p.append(tube("doigt", doigt, [0.0100, 0.0108, 0.0105, 0.0100, 0.0092, 0.0070], "peau", 8))
    pouce = [(s * 0.268, 1.022, -0.328), (s * 0.250, 1.006, -0.330), (s * 0.243, 0.990, -0.344), (s * 0.243, 0.984, -0.360)]
    p.append(tube("pouce", pouce, [0.013, 0.012, 0.010, 0.007], "peau", 8))
    return [fondre("main", p, "peau", 0.0045, 0.22)]


# --- Pilote ----------------------------------------------------------------------------------------------

def membre(nom, points, rayons, mat, cotes=16):
    n = 6
    chemin = courbe(points, n)
    r = []
    for i in range(len(points) - 1):
        r += [rayons[i] + (rayons[i + 1] - rayons[i]) * (3 * t * t - 2 * t ** 3) for t in (k / n for k in range(n))]
    return tube(nom, chemin, r + [rayons[-1]], mat, cotes)


def ovale(h, z, large, epais, n=20):
    return [(large * math.copysign(abs(math.cos(a)) ** 0.85, math.cos(a)), h, z + epais * math.copysign(abs(math.sin(a)) ** 0.9, math.sin(a)))
            for a in (2 * math.pi * i / n for i in range(n))]


def jambes():
    p = [peau("bassin", [ovale(0.785, 0.17, 0.150, 0.105), ovale(0.84, 0.19, 0.180, 0.140), ovale(0.91, 0.195, 0.178, 0.132), ovale(0.985, 0.185, 0.158, 0.112)], "jogging", 1)]
    for s in (-1, 1):
        p.append(membre("jambe", [(s * 0.085, 0.865, 0.17), (s * 0.120, 0.860, 0.00), (s * 0.150, 0.825, -0.205), (s * 0.148, 0.700, -0.245), (s * 0.135, 0.560, -0.225), (s * 0.130, 0.455, -0.205)],
                        [0.098, 0.094, 0.078, 0.076, 0.074, 0.070], "jogging"))
    def plis(q):
        genou = math.exp(-((q[1] - 0.80) ** 2 + (q[2] + 0.22) ** 2) / 0.012)
        bas = math.exp(-((q[1] - 0.48) / 0.05) ** 2)
        hanche = math.exp(-((q[2] - 0.08) / 0.07) ** 2)
        vague = math.sin(q[1] * 150 + q[2] * 90 + 3 * bruit(q, 0.06))
        return 0.0045 * bruit(q, 0.05) + 0.0042 * vague * max(genou, bas, 0.7 * hanche)
    p = [fondre("pantalon", p, "jogging", 0.010, 0.22, plis)]
    for s in (-1, 1):
        x = s * 0.130
        dessus = [boule("talon", (x, 0.420, -0.185), (0.040, 0.046, 0.048), "basket", 14), boule("pied", (x + s * 0.004, 0.408, -0.275), (0.044, 0.034, 0.085), "basket", 16),
                  tube("cheville", [(x, 0.42, -0.195), (x, 0.475, -0.200)], 0.040, "basket", 14)]
        p.append(fondre("chaussure", dessus, "basket", 0.007, 0.25))
        semelle = [(x + s * 0.004 + lx, 0.380, -0.245 + lz) for lx, lz in ((-0.036, 0.095), (-0.040, 0.0), (-0.046, -0.075), (-0.022, -0.118), (0.022, -0.118), (0.046, -0.075), (0.040, 0.0), (0.036, 0.095))]
        p.append(plaque("semelle", semelle, 0.022, "casque", 0.006))
        for i in range(3):
            z = -0.255 - 0.022 * i
            p.append(tube("lacet", [(x - 0.020, 0.440 - 0.004 * i, z), (x, 0.445 - 0.004 * i, z), (x + 0.020, 0.440 - 0.004 * i, z)], 0.004, "plastique", 6))
    return p


def corps():
    p = [peau("torse", [ovale(0.945, 0.185, 0.163, 0.120), ovale(1.02, 0.180, 0.155, 0.112), ovale(1.13, 0.160, 0.163, 0.112), ovale(1.23, 0.147, 0.178, 0.108),
                        ovale(1.300, 0.140, 0.172, 0.092), ovale(1.345, 0.132, 0.125, 0.074), ovale(1.378, 0.124, 0.068, 0.058)], "tee_shirt", 1)]
    for s in (-1, 1):
        p.append(membre("manche", [(s * 0.120, 1.288, 0.138), (s * 0.185, 1.255, 0.118), (s * 0.238, 1.170, 0.045)], [0.050, 0.060, 0.058], "tee_shirt"))
    def plis(q):
        taille = math.exp(-((q[1] - 1.00) / 0.055) ** 2)
        aisselle = math.exp(-((abs(q[0]) - 0.16) ** 2 + (q[1] - 1.20) ** 2) / 0.006)
        return 0.004 * bruit(q, 0.06) + 0.0040 * math.sin(q[1] * 130 + 5 * bruit(q, 0.08) + abs(q[0]) * 40) * max(taille, aisselle)
    tee = fondre("tee_shirt", p, "tee_shirt", 0.010, 0.24, plis)
    p = [tee]
    for s in (-1, 1):
        p.append(membre("bras", [(s * 0.205, 1.225, 0.090), (s * 0.248, 1.145, 0.015), (s * COUDE[0], COUDE[1], COUDE[2])], [0.045, 0.043, 0.040], "peau", 14))
        p.append(boule("coude", (s * COUDE[0], COUDE[1], COUDE[2]), (0.0405, 0.0405, 0.0405), "peau", 14))
    p.append(tube("cou", [(0, 1.32, 0.128), (0, 1.45, 0.095)], [0.062, 0.057], "peau", 16))
    return p + casque()


def casque():
    c = Vector((0, 1.527, 0.070))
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


def avant_bras(nom):
    """Couché le long de -z depuis l'origine : le jeu le tend du coude à la main."""
    long = math.dist(COUDE, MAIN)
    pts = [(0, 0, 0), (0, 0.002, -long * 0.30), (0, 0, -long * 0.75), (0, 0, -long)]
    return membre(nom, pts, [0.040, 0.041, 0.028, 0.026], "peau", 14)


# --- Assemblage ------------------------------------------------------------------------------------------

def caler_avant(o):
    """Le nez : 5 mm plus court et 3 cm plus haut, pour la longueur totale et la hauteur données par le manuel."""
    for v in o.data.vertices:
        z, h = -v.co.y, v.co.z
        k = min(max((-0.45 - z) / 0.47, 0.0), 1.0)
        k = k * k * (3 - 2 * k)
        v.co.y -= 0.005 * k
        v.co.z += 0.03 * k * min(max((0.75 - h) / 0.3, 0.0), 1.0)
    return o


def construire():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    matieres()
    # Une pièce = un objet : le futur garage pourra les cacher ou les écarter une par une.
    bloc, admission, transmission, amortisseurs, echappement = moteur()
    objets = [caler_avant(joindre("Carenages", coque_arriere() + bavette() + plancher() + tablier())), joindre("Selle", selle()), joindre("Moteur", bloc), joindre("Admission", admission), joindre("Bequilles", bequilles()),
              joindre("Transmission", transmission), joindre("Amortisseurs", amortisseurs), joindre("Echappement", echappement), joindre("Jambes", jambes()), joindre("Corps", corps()),
              roue("RoueArriere", ARRIERE, True)]
    guidon = origine(joindre("Direction", direction()), HAUT_COLONNE)
    avant = roue("RoueAvant", AVANT, True)
    avant.parent = guidon
    avant.location = avant.location - guidon.location
    objets += [guidon, avant, avant_bras("AvantBrasGauche"), avant_bras("AvantBrasDroit")]
    return objets


def enregistrer(objets):
    for o in objets:
        print(f"  {o.name:16s} {triangles(o):6d} triangles, {len(o.data.materials)} matières")
    print("  TOTAL", sum(triangles(o) for o in objets))
    bpy.ops.export_scene.gltf(filepath=str(SORTIE), export_format="GLB", export_apply=True, export_yup=True, export_animations=False,
                              export_cameras=False, export_lights=False)
    fichier = RACINE / "build/scooter_g6.blend"
    fichier.parent.mkdir(exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(fichier))


def apercu(objets, dossier):
    """Quelques images de contrôle."""
    for o in objets:
        if o.name.startswith("AvantBras"):                      # posés comme dans le jeu
            s = -1 if "Gauche" in o.name else 1
            coude, main_ = b((s * COUDE[0], COUDE[1], COUDE[2])), b((s * MAIN[0], MAIN[1], MAIN[2]))
            o.location = coude
            o.rotation_mode = "QUATERNION"
            o.rotation_quaternion = Vector((0, 1, 0)).rotation_difference(main_ - coude)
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
    vues = {"gauche": ((-3.6, 0.95, 0.0), (0, 0.80, 0), 50), "face": ((0, 1.0, -3.6), (0, 0.80, 0), 50), "cote": ((3.6, 0.95, 0.0), (0, 0.80, 0), 50), "avant": ((1.9, 1.3, -2.7), (0, 0.78, -0.05), 50), "arriere": ((0.35, 1.45, 3.4), (0, 0.80, 0), 50),
            "arriere34": ((-2.0, 1.1, 2.5), (0, 0.78, 0.05), 50), "guidon": ((0, 1.53, 0.07), (0, 1.12, -1.2), 24), "detail": ((0.6, 0.85, 1.9), (0.02, 0.58, 0.6), 60),
            "moteur_g": ((-1.5, 0.62, 0.05), (0, 0.29, 0.25), 60), "moteur_d": ((1.45, 0.60, 0.05), (0, 0.29, 0.28), 60)}
    if "--photo" in sys.argv:                                   # même point de vue qu'une photo : nom F L H puis position et 9 cosinus
        i = sys.argv.index("--photo")
        nom, (f, l, h, *v) = sys.argv[i + 1], [float(x) for x in sys.argv[i + 2].split(",")]
        from mathutils import Matrix
        d, bas, av = b(v[3:6]), b(v[6:9]), b(v[9:12])
        m = Matrix((d, -bas, -av)).transposed().to_4x4()
        m.translation = b(v[:3])
        cam.matrix_world = m
        cam.data.sensor_width, cam.data.sensor_fit = 36, "HORIZONTAL"
        cam.data.lens, cam.data.clip_start = 36 * f / l, 0.02
        sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = int(l), int(h), 50
        for o in objets:
            o.hide_render = o.name in ("Corps", "Jambes") or o.name.startswith("AvantBras")
        sc.render.filepath = f"{dossier}/ph_{nom}.png"
        bpy.ops.render.render(write_still=True)
        return
    if "--nu" in sys.argv:                                      # sans carrosserie ni pilote : pour voir le moteur
        for o in objets:
            o.hide_render = o.name in ("Carenages", "Selle", "Corps", "Jambes") or o.name.startswith("AvantBras")
    choix = [a for a in sys.argv if a in vues]
    for nom, (pos, vise, focale) in vues.items():
        if choix and nom not in choix:
            continue
        cam.location = b(pos)
        cam.rotation_euler = (b(vise) - b(pos)).to_track_quat("-Z", "Y").to_euler()
        cam.data.lens, cam.data.clip_start = focale, 0.02
        for o in objets:
            if o.name == "Corps" and "--nu" not in sys.argv:
                o.hide_render = nom == "guidon"
        sc.render.filepath = f"{dossier}/bl_{nom}.png"
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    objets = construire()
    if "--sans-fichier" not in sys.argv:
        enregistrer(objets)
    if "--apercu" in sys.argv:
        apercu(objets, sys.argv[sys.argv.index("--apercu") + 1])
