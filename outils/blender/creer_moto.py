"""Construit le scooter Kymco G6 et son pilote, puis les enregistre pour Godot.

    blender --background --python outils/blender/creer_moto.py -- [--apercu dossier [vue...]]

Tailles : site officiel (longueur 1,85 m, largeur 0,735 m, empattement 1,26 m, selle 0,785 m), pilote de 1,68 m.
Couleurs et arrière : photos de Michel. Avant et côtés : estimés, à corriger avec ses prochaines photos.
Les objets gardent les noms lus par jeu/moto/visuel/moto_visuel.gd.
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from formes import (arrondir, b, biseau, boule, bruit, courbe, ecusson, fondre, joindre, matiere, miroir, objet, origine,
                    peau, plaque, poser, ressort, tourne, triangles, tube)

RACINE = Path(__file__).resolve().parents[2]
SORTIE = RACINE / "jeu/moto/visuel/scooter_g6.glb"
AVANT, ARRIERE = (0, 0.23, -0.63), (0, 0.23, 0.63)
HAUT_COLONNE = (0, 1.01, -0.36)          # mêmes valeurs que dans moto_visuel.gd
COUDE, MAIN = (0.27, 1.08, -0.06), (0.30, 1.02, -0.35)


def matieres():
    matiere("rouge", "8a1019", 0.35, 0.28)
    matiere("noir_brillant", "121214", 0.1, 0.22)
    matiere("plastique", "26272a", 0.0, 0.62)
    matiere("gris", "4a4a4c", 0.25, 0.45)
    matiere("pneu", "161617", 0.0, 0.9)
    matiere("jante", "2b2c30", 0.7, 0.4)
    matiere("metal", "a3a5a8", 0.9, 0.35)
    matiere("bleu", "1238b4", 0.3, 0.35)
    matiere("etrier", "c3201b", 0.2, 0.4)
    matiere("feu", "ff1a12", 0.0, 0.25, 0.7)
    matiere("orange", "f07a10", 0.0, 0.25, 0.3)
    matiere("phare", "e8eef2", 0.1, 0.08, 0.25)
    matiere("miroir", "b9c6d2", 1.0, 0.06)
    matiere("selle", "1a1a1c", 0.0, 0.55)
    matiere("couture", "c08a5a", 0.0, 0.7)
    matiere("tee_shirt", "17171a", 0.0, 0.92)
    matiere("jogging", "9aa0ba", 0.0, 0.95)
    matiere("peau", "6b4531", 0.0, 0.6)
    matiere("basket", "e4e2dd", 0.0, 0.7)
    matiere("casque", "e9e9e9", 0.0, 0.18)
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
        x = -0.062
        p.append(tourne("disque", [(x - 0.002, 0.062), (x - 0.002, 0.100), (x + 0.002, 0.100), (x + 0.002, 0.062)], c, "metal", 40))
        for i in range(5):
            a = 2 * math.pi * i / 5 + 0.3
            p.append(tube("patte", [(x, c[1] + r * math.cos(a), c[2] + r * math.sin(a)) for r in (0.03, 0.066)], 0.006, "metal", 6))
    return origine(joindre(nom, p), c)


# --- Partie fixe du scooter ------------------------------------------------------------------------------

def profil(z, large, haut, bas, epaule=0.05):
    """Demi-coupe en travers : dessus plat, flanc bombé, dessous."""
    return miroir([(0, haut, z), (large * 0.78, haut, z), (large, haut - epaule, z),
                   (large * 0.95, (haut + bas) / 2 - 0.01, z), (large * 0.72, bas, z), (0, bas, z)])


def coque_arriere():
    flancs = peau("flancs", [profil(-0.07, 0.100, 0.715, 0.56), profil(0.10, 0.150, 0.735, 0.56), profil(0.35, 0.183, 0.765, 0.60),
                             profil(0.60, 0.178, 0.815, 0.66), profil(0.78, 0.160, 0.845, 0.735),
                             profil(0.875, 0.135, 0.855, 0.785, 0.03)], "rouge", vives={2: 0.6, 8: 0.6, 4: 0.5, 6: 0.5})
    bas = peau("bas_flancs", [profil(-0.08, 0.110, 0.60, 0.36), profil(0.08, 0.150, 0.61, 0.38), profil(0.30, 0.172, 0.64, 0.46),
                                 profil(0.55, 0.165, 0.71, 0.56), profil(0.78, 0.140, 0.77, 0.66),
                                 profil(0.84, 0.110, 0.77, 0.69, 0.02)], "plastique", vives={2: 0.5, 8: 0.5, 4: 0.5, 6: 0.5})
    p = [flancs, bas]
    # Lame grise sur chaque flanc, comme sur les photos de dos
    for s in (-1, 1):
        p.append(ecusson("lame", bas, [(s * 0.18, 0.625, 0.26), (s * 0.18, 0.690, 0.56), (s * 0.16, 0.755, 0.79), (s * 0.15, 0.690, 0.80),
                                       (s * 0.17, 0.600, 0.58), (s * 0.18, 0.555, 0.34)], "gris", 0.012))
        p.append(ecusson("trait", flancs, [(s * 0.17, 0.700, 0.02), (s * 0.19, 0.722, 0.35), (s * 0.18, 0.775, 0.66), (s * 0.19, 0.712, 0.35)], "noir_brillant", 0.003))
    # Barre rouge au-dessus du feu, relevée aux bouts
    barre = courbe([(-0.150, 0.800, 0.52), (-0.166, 0.838, 0.68), (-0.165, 0.862, 0.81), (-0.115, 0.866, 0.888), (0, 0.852, 0.912), (0.115, 0.866, 0.888),
                    (0.165, 0.862, 0.81), (0.166, 0.838, 0.68), (0.150, 0.800, 0.52)], 5)
    p.append(tube("barre", barre, [0.010] + [0.016 + 0.010 * min(1, k / 8, (40 - k) / 8) for k in range(1, 40)] + [0.010], "rouge", 12, 0.62))
    p.append(plaque("feu_central", [(-0.082, 0.846, 0.918), (0, 0.826, 0.932), (0.082, 0.846, 0.918), (0.070, 0.822, 0.916),
                                    (0, 0.778, 0.926), (-0.070, 0.822, 0.916)], 0.022, "feu", 0.004))
    p.append(peau("fond_feu", [profil(0.80, 0.135, 0.835, 0.66, 0.02), profil(0.87, 0.125, 0.835, 0.70, 0.02),
                               profil(0.905, 0.09, 0.825, 0.75, 0.02)], "noir_brillant", 1))
    for s in (-1, 1):                                           # clignotants arrière
        p.append(plaque("clignotant", [(s * 0.090, 0.812, 0.905), (s * 0.140, 0.828, 0.882), (s * 0.136, 0.808, 0.882),
                                       (s * 0.095, 0.794, 0.902)], 0.012, "orange", 0.003))
    return p


def bavette():
    """Longue pièce noire en pointe sous le feu, avec ses deux filets argentés."""
    def z(h):
        return 0.80 + (0.70 - h) * 0.30
    demi = [(0.118, 0.665), (0.112, 0.60), (0.082, 0.55), (0.086, 0.45), (0.072, 0.36), (0.045, 0.27), (0, 0.205)]
    haut = [(0.05, 0.690)]
    contour = [(x, h, z(h)) for x, h in haut + demi] + [(-x, h, z(h)) for x, h in reversed(haut + demi) if x > 0]
    p = [plaque("bavette", contour, 0.016, "plastique", 0.005)]
    relief = [(0.055, 0.665), (0.040, 0.56), (0.018, 0.50), (0, 0.485)]
    p.append(plaque("relief", [(x, h, z(h) + 0.014) for x, h in relief] + [(-x, h, z(h) + 0.014) for x, h in reversed(relief) if x > 0],
                    0.018, "plastique", 0.006))
    p.append(plaque("support", [(s * 0.036, h, z(h) + 0.014) for s, h in ((-1, 0.345), (1, 0.345), (1, 0.31), (-1, 0.31))], 0.016, "noir_brillant", 0.003))
    for s in (-1, 1):
        p.append(tube("filet", [(s * x, h, z(h) + 0.013) for x, h in ((0.106, 0.655), (0.096, 0.61), (0.076, 0.56), (0.072, 0.535))], 0.0055, "metal", 8))
    return p


def selle():
    def coupe(z, large, haut, bas):
        return miroir([(0, haut, z), (large * 0.62, haut - 0.002, z), (large * 0.96, haut - 0.026, z), (large, bas, z), (0, bas, z)])
    siege = peau("selle", [coupe(-0.10, 0.055, 0.742, 0.715), coupe(-0.06, 0.090, 0.768, 0.710), coupe(0.08, 0.135, 0.783, 0.720),
                        coupe(0.26, 0.158, 0.787, 0.735), coupe(0.37, 0.155, 0.805, 0.750), coupe(0.44, 0.148, 0.846, 0.765),
                        coupe(0.60, 0.140, 0.862, 0.800), coupe(0.76, 0.115, 0.862, 0.825), coupe(0.82, 0.075, 0.852, 0.830)], "selle", vives={3: 0.6, 5: 0.6})
    couture = courbe([(-0.112, 0.852, 0.46), (-0.108, 0.862, 0.62), (-0.075, 0.862, 0.765), (0, 0.862, 0.80), (0.075, 0.862, 0.765),
                      (0.108, 0.862, 0.62), (0.112, 0.852, 0.46)], 6)
    p = [siege, tube("couture", [poser(siege, q, 0.001) for q in couture], 0.0032, "couture", 6)]
    return p


def plancher():
    def coupe(z, large, haut, bas):
        return miroir([(0, haut, z), (large * 0.85, haut, z), (large, haut - 0.012, z), (large * 0.95, bas + 0.02, z), (large * 0.7, bas, z), (0, bas, z)])
    fond = peau("plancher", [coupe(-0.43, 0.150, 0.375, 0.27), coupe(-0.36, 0.178, 0.368, 0.24), coupe(-0.12, 0.186, 0.368, 0.225),
                           coupe(0.06, 0.165, 0.40, 0.24), coupe(0.16, 0.130, 0.43, 0.27)], "plastique", vives={1: 0.5, 9: 0.5})
    p = [fond]
    for s in (-1, 1):
        p.append(ecusson("bas_rouge", fond, [(s * 0.19, 0.345, -0.40), (s * 0.20, 0.345, -0.12), (s * 0.19, 0.385, 0.08), (s * 0.18, 0.325, 0.10),
                                             (s * 0.20, 0.262, -0.10), (s * 0.18, 0.268, -0.38)], "rouge", 0.008))
        for i in range(4):                                      # rainures du plancher
            x = s * (0.045 + 0.030 * i)
            p.append(tube("rainure", [(x, 0.369, -0.33), (x, 0.369, -0.10)], 0.004, "noir_brillant", 6))
    return p


def tablier():
    """Avant du scooter : de haut en bas, chaque ligne donne la pointe, l'arête, le flanc et le bord arrière."""
    lignes = [(0.965, -0.475, 0.060, -0.470, 0.105, -0.430, 0.095, -0.385), (0.88, -0.545, 0.085, -0.525, 0.175, -0.455, 0.165, -0.395),
              (0.76, -0.640, 0.075, -0.600, 0.212, -0.485, 0.205, -0.400), (0.655, -0.735, 0.062, -0.675, 0.215, -0.500, 0.208, -0.395),
              (0.585, -0.745, 0.055, -0.680, 0.205, -0.495, 0.200, -0.385), (0.505, -0.560, 0.090, -0.545, 0.190, -0.455, 0.186, -0.370),
              (0.40, -0.415, 0.090, -0.415, 0.170, -0.400, 0.170, -0.340), (0.29, -0.390, 0.080, -0.390, 0.145, -0.380, 0.145, -0.330)]
    anneaux = []
    for h, z0, x1, z1, x2, z2, x3, z3 in lignes:
        xm, zm = (x1 + x2) / 2 + 0.012, (z1 + z2) / 2 - 0.012
        anneaux.append(miroir([(0, h, z0), (x1, h, z1), (xm, h, zm), (x2, h, z2), (x3, h, z3), (0, h, z3 + 0.01)]))

    def couleur(ligne, cote):
        cote = min(cote, 9 - cote)                              # même couleur à gauche et à droite
        if cote == 4:
            return "plastique"                                  # côté jambes
        if cote in (1, 2) and 1 <= ligne <= 4:
            return "noir_brillant"                              # grands panneaux noirs entourés de rouge
        return "rouge"
    coque = peau("tablier", anneaux, couleur, vives={0: 0.85, 1: 0.35, 9: 0.35, 3: 0.55, 7: 0.55, 4: 0.6, 6: 0.6})
    p = [coque]
    for s in (-1, 1):
        p.append(boule("clignotant_avant", poser(coque, (s * 0.176, 0.735, -0.548), 0.002), (0.014, 0.028, 0.020), "orange", 14))
        p.append(ecusson("filet_avant", coque, [(s * 0.080, 0.905, -0.535), (s * 0.110, 0.80, -0.60), (s * 0.090, 0.66, -0.70), (s * 0.075, 0.605, -0.72),
                                                (s * 0.075, 0.67, -0.71), (s * 0.090, 0.80, -0.61)], "gris", 0.004))
    p.append(peau("vide_poche", [miroir([(0, h, -0.385), (0.085, h, -0.385), (0.10, h, -0.355), (0, h, -0.335)]) for h in (0.52, 0.56, 0.78, 0.84)],
                  "plastique"))
    return p


def moteur():
    """Rend quatre listes : moteur, transmission, amortisseurs, échappement."""
    p, transmission, amortisseurs, echappement = [], [], [], []
    # Côté gauche : grand carter noir et partie en métal
    def carter(x, k):
        return [(x, 0.325 + 0.085 * k * math.sin(a) - 0.03 * math.cos(a), 0.44 + 0.235 * k * math.cos(a)) for a in (2 * math.pi * i / 16 for i in range(16))]
    transmission.append(peau("carter", [carter(-0.085, 1.0), carter(-0.135, 1.0), carter(-0.158, 0.90), carter(-0.164, 0.70)], "plastique", 1))
    transmission.append(tube("carter_metal", [(-0.07, 0.235, 0.60), (-0.150, 0.235, 0.60)], [0.062, 0.056], "metal", 20))
    p.append(tube("bloc", [(-0.09, 0.30, 0.24), (0.11, 0.30, 0.24)], 0.095, "gris", 18))
    p.append(tube("cylindre", [(0.0, 0.33, 0.20), (0.0, 0.37, 0.05)], [0.075, 0.062], "gris", 16))
    p.append(tube("kick", [(-0.165, 0.27, 0.36), (-0.180, 0.25, 0.42), (-0.185, 0.20, 0.52), (-0.205, 0.195, 0.525)], 0.009, "metal", 8))
    # Amortisseurs : ressorts bleus
    for s in (-1, 1):
        bas, haut = Vector((s * 0.122, 0.30, 0.665)), Vector((s * 0.122, 0.615, 0.575))
        amortisseurs.append(tube("tige", [bas, haut], 0.011, "metal", 10))
        amortisseurs.append(tube("corps", [bas, bas.lerp(haut, 0.35)], 0.018, "metal", 12))
        amortisseurs.append(ressort("ressort", bas.lerp(haut, 0.18), bas.lerp(haut, 0.92), 0.027, 0.0062, 9, "bleu"))
        amortisseurs.append(tube("oeil", [bas + Vector((-0.018, 0, 0)), bas + Vector((0.018, 0, 0))], 0.019, "metal", 12))
    # Échappement : gros pot noir à huit faces, à droite
    a0, a1 = Vector((0.205, 0.315, 0.36)), Vector((0.222, 0.395, 0.885))
    def coupe(t, r, dz=0.0):
        c = a0.lerp(a1, t)
        return [(c.x + r * 0.82 * math.cos(a), c.y + r * 1.08 * math.sin(a), c.z + dz * math.sin(a)) for a in (math.pi / 8 + math.pi * i / 4 for i in range(8))]
    pot = peau("pot", [coupe(0, 0.040), coupe(0.10, 0.066), coupe(0.55, 0.078), coupe(0.86, 0.082, -0.02), coupe(1.0, 0.062, -0.03)], "plastique", 0)
    echappement.append(biseau(pot, 0.006))
    echappement.append(peau("sortie", [coupe(0.99, 0.045, -0.03), coupe(1.012, 0.040, -0.03)], "noir_brillant", 0))
    echappement.append(tube("protection", [(0.278, 0.375, 0.48), (0.283, 0.395, 0.70)], [0.018, 0.024], "gris", 8, 2.0))
    echappement.append(tube("coude_pot", courbe([(0.02, 0.27, 0.05), (0.09, 0.19, 0.12), (0.165, 0.21, 0.25), (0.205, 0.315, 0.37)], 6), 0.017, "metal", 10))
    echappement.append(tube("patte_pot", [(0.10, 0.30, 0.66), (0.20, 0.335, 0.66)], 0.012, "metal", 8))
    # Béquille centrale repliée
    for s in (-1, 1):
        p.append(tube("bequille", [(s * 0.075, 0.24, 0.20), (s * 0.105, 0.175, 0.40)], 0.010, "plastique", 8))
    return p, transmission, amortisseurs, echappement


# --- Partie qui tourne avec le guidon --------------------------------------------------------------------

def direction():
    p = []
    for s in (-1, 1):
        p.append(tube("fourche", [(s * 0.078, 0.23, -0.63), (s * 0.078, 0.42, -0.585)], 0.021, "gris", 12))
        p.append(tube("tube", [(s * 0.078, 0.42, -0.585), (s * 0.078, 0.62, -0.515)], 0.015, "metal", 12))
    p.append(tube("axe", [(-0.095, 0.23, -0.63), (0.095, 0.23, -0.63)], 0.011, "metal", 10))
    p.append(tube("te", [(-0.09, 0.60, -0.52), (0.09, 0.60, -0.52)], 0.020, "plastique", 10))
    p.append(tube("colonne", [(0, 0.60, -0.52), (0, 0.99, -0.37)], 0.020, "plastique", 10))
    p.append(biseau(objet("etrier", *pave((-0.085, 0.29, -0.565), (0.020, 0.036, 0.024)), "etrier"), 0.006))
    # Garde-boue avant : arc au-dessus du pneu
    anneaux = []
    for i in range(9):
        a = math.radians(-58 + 140 * i / 8)                     # 0 = en haut, vers l'avant en négatif
        large = 0.066 - 0.022 * (i / 8 - 0.45) ** 2 * 4
        def pt(x, r):
            return (x, 0.23 + r * math.cos(a), -0.63 + r * math.sin(a))
        anneaux.append([pt(-large, 0.222), pt(-large * 0.95, 0.247), pt(-large * 0.5, 0.262), pt(large * 0.5, 0.262), pt(large * 0.95, 0.247),
                        pt(large, 0.222), pt(large * 0.88, 0.224), pt(large * 0.45, 0.250), pt(-large * 0.45, 0.250), pt(-large * 0.88, 0.224)])
    p.append(peau("garde_boue", anneaux, "plastique", 1))
    # Tête de fourche : phare, compteur, commandes
    def coupe(z, large, haut, bas):
        return miroir([(0, haut, z), (large * 0.6, haut - 0.004, z), (large, (haut * 2 + bas) / 3, z), (large * 0.86, (haut + bas * 3) / 4, z), (large * 0.4, bas, z), (0, bas, z)])
    def couleur(ligne, cote):
        return "rouge" if ligne >= 3 and min(cote, 9 - cote) <= 1 else "plastique"
    tete = peau("tete", [coupe(-0.285, 0.075, 1.035, 0.985), coupe(-0.31, 0.120, 1.062, 0.965), coupe(-0.37, 0.158, 1.092, 0.945),
                           coupe(-0.45, 0.158, 1.085, 0.925), coupe(-0.515, 0.125, 1.050, 0.915), coupe(-0.55, 0.075, 1.015, 0.925)], couleur)
    p.append(tete)
    for s in (-1, 1):
        p.append(ecusson("phare", tete, [(s * 0.010, 1.000, -0.56), (s * 0.070, 1.028, -0.54), (s * 0.145, 1.050, -0.47), (s * 0.130, 1.005, -0.49),
                                         (s * 0.070, 0.957, -0.53), (s * 0.010, 0.945, -0.56)], "phare", 0.006))
    # Compteur : écran incliné vers le pilote. Le vrai dessin viendra avec une photo.
    p.append(plaque("cadre_compteur", [(-0.082, 1.070, -0.315), (0.082, 1.070, -0.315), (0.100, 1.107, -0.385), (0.060, 1.116, -0.410), (-0.060, 1.116, -0.410), (-0.100, 1.107, -0.385)],
                    0.014, "noir_brillant", 0.005))
    def sur_ecran(x, t):
        return (x, 1.0835 + 0.0385 * t, -0.3165 - 0.080 * t)
    cercle = [sur_ecran(0.036 * math.cos(a), 0.52 + 0.42 * math.sin(a)) for a in (math.radians(-35 + 250 * i / 24) for i in range(25))]
    p.append(tube("cadran", cercle, 0.0018, "metal", 6, bouts=True))
    p.append(tube("aiguille", [sur_ecran(0.004, 0.50), sur_ecran(-0.024, 0.32)], [0.0025, 0.0012], "feu", 6))
    for s in (-1, 1):
        p.append(tube("cintre", [(s * 0.12, 1.015, -0.375), (s * 0.24, 1.01, -0.36)], 0.012, "plastique", 10))
        p.append(tube("poignee", [(s * 0.238, 1.01, -0.36), (s * 0.244, 1.01, -0.36), (s * 0.360, 1.01, -0.36), (s * 0.3675, 1.01, -0.36)],
                      [0.020, 0.0165, 0.0165, 0.019], "pneu", 14))
        p.append(biseau(objet("commandes", *pave((s * 0.212, 1.018, -0.362), (0.026, 0.020, 0.024)), "plastique"), 0.007))
        p.append(boule("bouton", (s * 0.205, 1.026, -0.336), (0.008, 0.006, 0.006), "etrier" if s > 0 else "orange", 10))
        p.append(tube("levier", courbe([(s * 0.215, 1.018, -0.385), (s * 0.255, 1.012, -0.418), (s * 0.345, 1.006, -0.425)], 5), 0.0065, "metal", 8))
        p.append(tube("tige_retro", courbe([(s * 0.185, 1.03, -0.385), (s * 0.215, 1.10, -0.405), (s * 0.272, 1.165, -0.405)], 5), 0.0062, "plastique", 8))
        forme = [(-0.052, -0.020), (-0.040, 0.034), (0.030, 0.044), (0.062, 0.018), (0.050, -0.030), (0.0, -0.040)]
        def retro(k, z):
            return [(s * (0.300 + x * k), 1.195 + y * k, -0.405 + z - 0.05 * x) for x, y in forme]
        p.append(peau("retro", [retro(0.55, -0.030), retro(0.95, -0.018), retro(1.0, 0.0), retro(0.97, 0.006)], "plastique", 1, vives={i: 0.7 for i in range(6)}))
        p.append(plaque("glace", retro(0.78, 0.0085), 0.002, "miroir", 0))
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

def construire():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    matieres()
    # Une pièce = un objet : le futur garage pourra les cacher ou les écarter une par une.
    bloc, transmission, amortisseurs, echappement = moteur()
    objets = [joindre("Carenages", coque_arriere() + bavette() + plancher() + tablier()), joindre("Selle", selle()), joindre("Moteur", bloc),
              joindre("Transmission", transmission), joindre("Amortisseurs", amortisseurs), joindre("Echappement", echappement), joindre("Jambes", jambes()), joindre("Corps", corps()),
              roue("RoueArriere", ARRIERE, False)]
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
    vues = {"cote": ((3.6, 0.95, 0.0), (0, 0.80, 0), 50), "avant": ((1.9, 1.3, -2.7), (0, 0.78, -0.05), 50), "arriere": ((0.35, 1.45, 3.4), (0, 0.80, 0), 50),
            "arriere34": ((-2.0, 1.1, 2.5), (0, 0.78, 0.05), 50), "guidon": ((0, 1.53, 0.07), (0, 1.12, -1.2), 24), "detail": ((0.6, 0.85, 1.9), (0.02, 0.58, 0.6), 60)}
    choix = [a for a in sys.argv if a in vues]
    for nom, (pos, vise, focale) in vues.items():
        if choix and nom not in choix:
            continue
        cam.location = b(pos)
        cam.rotation_euler = (b(vise) - b(pos)).to_track_quat("-Z", "Y").to_euler()
        cam.data.lens, cam.data.clip_start = focale, 0.02
        for o in objets:
            if o.name == "Corps":
                o.hide_render = nom == "guidon"
        sc.render.filepath = f"{dossier}/bl_{nom}.png"
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    objets = construire()
    enregistrer(objets)
    if "--apercu" in sys.argv:
        apercu(objets, sys.argv[sys.argv.index("--apercu") + 1])
