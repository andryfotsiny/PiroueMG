"""Le casque de Michel (GIKE noir, bleu, rouge et blanc), relevé sur ses 6 photos du 30 décembre 2026.

La coque suit la silhouette vue de côté. Le décor est peint dans une image calculée ici : chaque point de
l'image connaît sa place sur la coque, donc les dessins se donnent en pixels de la photo de côté.
Repère du casque : f = vers l'avant, h = vers le haut, x = à droite, en mètres depuis le milieu.
"""
import math

import bpy
import numpy as np

from formes import MATIERES, boule, ecusson, lisser, matiere, modifier, objet, tube

LARGE, COTE = 0.123, 0.40
PX, PY, ECHELLE = 800, 600, 3500              # photo de côté : milieu du casque et pixels par mètre
SILHOUETTE = [(1170, 995), (1250, 935), (1292, 860), (1312, 760), (1290, 660), (1245, 500), (1180, 385), (1110, 285), (1040, 220), (950, 175), (850, 152),
              (740, 153), (620, 185), (490, 250), (350, 352), (322, 480), (302, 640), (335, 750), (400, 870), (480, 975), (560, 1030), (700, 1055), (850, 1060), (1050, 1035)]
# Bords de la visière : angle autour du casque (0 = devant, 90 = dessus) selon la place de gauche à droite
VISIERE_PHI = [0, 30, 48, 58, 66]
VISIERE_HAUT, VISIERE_BAS = [38, 38, 40, 42, 45], [-21, -19, -14, -8, -2]
NOIR, NOIR_MAT, BLANC, ROUGE, BLEU, GRIS = (12, 12, 14), (30, 30, 32), (226, 226, 214), (226, 44, 28), (32, 30, 196), (150, 150, 146)


def m(points):
    """Pixels de la photo de côté -> (f, h) en mètres."""
    return np.array([((x - PX) / ECHELLE, (PY - y) / ECHELLE) for x, y in points])


def gauche(points):
    """Pixels de la photo du côté gauche -> (f, h)."""
    return m([(1320 - (x - 160) * 1.12, 150 + (y - 385) * 1.09) for x, y in points])


def rayon(theta):
    """Distance du milieu à la silhouette, dans la direction theta (radians)."""
    p = m(SILHOUETTE)
    q = np.roll(p, -1, axis=0)
    theta = np.asarray(theta, dtype=float)
    r = np.zeros_like(theta)
    for a, c in zip(p, q):
        e = c - a
        d = np.stack([np.cos(theta), np.sin(theta)])
        det = d[0] * e[1] - d[1] * e[0]
        det = np.where(np.abs(det) < 1e-9, 1e-9, det)
        t = (a[0] * e[1] - a[1] * e[0]) / det
        u = (a[0] * d[1] - a[1] * d[0]) / det
        r = np.where((t > 0) & (u >= -1e-6) & (u <= 1 + 1e-6), np.maximum(r, t), r)
    return r


_T = np.radians(np.arange(0, 360, 1.0))
_R = rayon(_T)
_R = sum(np.roll(_R, k) * w for k, w in zip(range(-4, 5), (1, 2, 3, 4, 5, 4, 3, 2, 1))) / 25     # arêtes un peu adoucies


def surface(theta, phi, dehors=0.0):
    """Degrés -> (x, h, f). phi va de -90 (oreille gauche) à 90 (oreille droite)."""
    t, o = np.radians(theta), np.radians(phi)
    r = np.interp(np.degrees(t) % 360, np.arange(361), np.append(_R, _R[0]))
    bas = np.clip((np.cos(t + math.pi / 2) - 0.45) / 0.45, 0, 1)       # 1 en dessous : les côtés y descendent tout droit
    k = np.cos(o).clip(0) ** (2 * COTE + (0.28 - 2 * COTE) * bas * bas * (3 - 2 * bas))
    f, h = (r * k + dehors * np.cos(o)) * np.cos(t), (r * k + dehors * np.cos(o)) * np.sin(t)
    x = (LARGE + dehors) * np.sin(o)
    x = x * (1 - 0.16 * np.clip(-h / 0.13, 0, 1)) * (1 - 0.28 * np.clip((f - 0.05) / 0.09, 0, 1) * np.clip(-h / 0.09, 0, 1))
    return x, h, f


def dedans(poly, a, c):
    """Points (a, c) à l'intérieur d'un polygone."""
    poly = np.asarray(poly)
    zone = (a >= poly[:, 0].min()) & (a <= poly[:, 0].max()) & (c >= poly[:, 1].min()) & (c <= poly[:, 1].max())
    i = np.nonzero(zone)
    u, v = a[i], c[i]
    bon = np.zeros(len(u), bool)
    for (x0, y0), (x1, y1) in zip(poly, np.roll(poly, -1, axis=0)):
        if y0 != y1:
            bon ^= ((y0 > v) != (y1 > v)) & (u < (x1 - x0) * (v - y0) / (y1 - y0) + x0)
    zone[i] = bon
    return zone


def trait(ligne, epais, a, c):
    """Points à moins de epais/2 d'une ligne."""
    bon = np.zeros(a.shape, bool)
    for p, q in zip(ligne[:-1], ligne[1:]):
        e = q - p
        zone = (a > min(p[0], q[0]) - epais) & (a < max(p[0], q[0]) + epais) & (c > min(p[1], q[1]) - epais) & (c < max(p[1], q[1]) + epais)
        i = np.nonzero(zone)
        t = np.clip(((a[i] - p[0]) * e[0] + (c[i] - p[1]) * e[1]) / (e @ e), 0, 1)
        bon[i] |= np.hypot(a[i] - p[0] - t * e[0], c[i] - p[1] - t * e[1]) < epais / 2
    return bon


LETTRES = {"G": [[(1, .8), (1, 1), (0, 1), (0, 0), (1, 0), (1, .56), (.45, .56), (.45, .38), (.78, .38), (.78, .2), (.22, .2), (.22, .8)]], "I": [[(.35, 0), (.65, 0), (.65, 1), (.35, 1)]],
           "K": [[(0, 0), (.22, 0), (.22, .4), (.72, 0), (1, 0), (.42, .5), (1, 1), (.72, 1), (.22, .6), (.22, 1), (0, 1)]], "E": [[(0, 0), (1, 0), (1, .2), (.24, .2), (.24, .4), (1, .4), (1, .6), (.24, .6), (.24, .8), (1, .8), (1, 1), (0, 1)]],
           "D": [[(0, 0), (.8, 0), (1, .2), (1, .8), (.8, 1), (0, 1)], [(.24, .2), (.76, .2), (.76, .8), (.24, .8)]], "O": [[(0, 0), (1, 0), (1, 1), (0, 1)], [(.24, .2), (.76, .2), (.76, .8), (.24, .8)]], "T": [[(.38, 0), (.62, 0), (.62, .8), (1, .8), (1, 1), (0, 1), (0, .8), (.38, .8)]]}


def mot(texte, a0, a1, c0, c1, a, c):
    """Mot écrit entre a0 et a1 (a1 < a0 pour lire dans l'autre sens)."""
    n = len(texte)
    pas = (a1 - a0) / n
    bon = np.zeros(a.shape, bool)
    for i, l in enumerate(texte):
        for forme in LETTRES[l]:
            bon ^= dedans([(a0 + pas * (i + 0.86 * x), c0 + (c1 - c0) * y) for x, y in forme], a, c)
    return bon


def peindre(large=1024, haut=2048):
    """L'image du casque : phi de gauche à droite, theta de bas en haut."""
    L, H = large * 2, haut * 2
    phi, theta = np.meshgrid((np.arange(L) + 0.5) / L * 180 - 90, (np.arange(H) + 0.5) / H * 360 - 120)
    x, h, f = surface(theta, phi)
    image = np.zeros((H, L, 3), np.float32)
    image[:] = NOIR
    def met(zone, couleur):
        image[zone] = couleur
    droite, ax = x > 0, np.abs(x)
    # Côtés : flèche rouge et bleu, pareils à gauche et à droite
    demi = np.interp(theta, [36, 60, 90, 112, 138], [0.028, 0.045, 0.066, 0.062, 0.033])
    ligne = np.interp(theta, [38, 60, 90, 112], [0.070, 0.078, 0.084, 0.091])       # la ligne rouge vue de dessus
    entre = (theta > 30) & (theta < 112)
    dessus = (h > -0.03) & (~entre | (ax > ligne + 0.014))
    met(dessus & dedans(m([(1165, 335), (1060, 240), (960, 203), (880, 203), (780, 232), (640, 298), (497, 342), (425, 460), (462, 452), (738, 545), (752, 520), (472, 428), (530, 370),
                           (645, 315), (790, 252), (885, 224), (960, 222), (1050, 256), (1140, 345)]), f, h), ROUGE)
    met(dessus & dedans(m([(545, 412), (790, 268), (940, 237), (1005, 238), (1075, 275), (1150, 360), (1090, 420), (960, 450), (870, 440), (785, 490)]), f, h), BLEU)
    met(dessus & trait(m([(600, 405), (797, 303), (1040, 425)]), 0.0042, f, h), NOIR)
    met(dessus & trait(m([(880, 443), (715, 362), (797, 322), (1000, 425)]), 0.0042, f, h), NOIR)
    met(entre & (np.abs(ax - ligne) < 0.0042), ROUGE)
    met(entre & (ax > ligne + 0.010) & (ax < ligne + 0.020) & (theta > 42) & (theta < 100), BLEU)
    # Bas : traits blancs
    met(dedans(m([(355, 745), (430, 780), (440, 880), (500, 930), (640, 980), (645, 1000), (560, 985), (470, 920), (395, 850)]), f, h), BLANC)
    cote_d, cote_g = droite & (ax > 0.03), ~droite & (ax > 0.03)
    met(cote_d & trait(m([(525, 890), (750, 950), (965, 974)]), 0.0062, f, h), BLANC)
    met(cote_d & dedans(m([(775, 893), (810, 900), (800, 960), (783, 1037), (740, 1037), (752, 965), (735, 948), (768, 950)]), f, h), BLANC)
    met(cote_d & dedans(m([(1065, 922), (1092, 925), (1062, 1008), (1036, 1006)]), f, h), BLANC)
    met(cote_d & dedans(m([(1035, 808), (1245, 772), (1270, 802), (1150, 850), (1136, 898), (1040, 815)]), f, h), BLANC)
    met(cote_d & trait(m([(1152, 912), (1245, 882)]), 0.0050, f, h), BLANC)
    met(cote_d & trait(m([(1284, 845), (1282, 880), (1238, 950), (1186, 976), (1178, 935)]), 0.0060, f, h), BLANC)
    met(cote_g & dedans(gauche([(235, 1140), (310, 1050), (565, 1047), (395, 1212), (290, 1190)]), f, h), BLANC)
    met(cote_g & dedans(gauche([(295, 1078), (460, 1083), (446, 1124), (330, 1120), (330, 1136), (400, 1142), (400, 1158), (300, 1150)]), f, h), NOIR)
    met(cote_g & dedans(gauche([(295, 1158), (400, 1172), (390, 1202), (300, 1184)]), f, h), NOIR)
    met(cote_g & trait(gauche([(500, 1146), (645, 1114)]), 0.0048, f, h), BLANC)
    met(cote_g & dedans(gauche([(530, 1172), (700, 1150), (735, 1080), (758, 1078), (745, 1128), (960, 1040), (962, 1056), (745, 1150), (715, 1188), (530, 1203)]), f, h), BLANC)
    b = gauche([(555, 1194), (690, 1160)])
    met(cote_g & mot("EED", b[0][0], b[1][0], b[0][1], b[1][1], f, h), NOIR)
    # Dessus : bande blanche qui s'élargit au milieu, avec deux filets noirs de chaque côté
    met((theta > 30) & (theta < 138) & (ax < demi), BLANC)
    for e in (0.0055, 0.0105):
        met((theta > 30) & (theta < 118) & (np.abs(ax - demi + e) < 0.0009), NOIR)
    arc = np.radians(theta - 53) * 0.150
    met(mot("GIKE", 0.024, -0.024, -0.007, 0.007, x, arc) & (theta > 30) & (theta < 80), (178, 178, 170))
    # Dos : nom, triangle rouge, DOT
    dos = f < -0.03
    met(dos & mot("GIKE", -0.037, 0.041, -0.025, 0.002, x, h), BLANC)
    met(dos & dedans([(-0.056, -0.066), (0, -0.060), (0.056, -0.066), (0.020, -0.122), (-0.020, -0.122)], x, h), ROUGE)
    for s in (-1, 1):
        for cx, ch in ((0.034, -0.074), (0.021, -0.088)):
            fleche = np.array([(s * (cx + dx), ch + dh) for dx, dh in ((0.008, 0.002), (-0.007, 0.005), (-0.004, -0.007), (-0.002, -0.001), (0.008, 0.002))])
            met(dos & trait(fleche, 0.0010, x, h), NOIR)
    met(dos & mot("DOT", -0.015, 0.016, -0.117, -0.108, x, h), (232, 214, 206))
    # Menton : deux prises d'air et l'arête grise
    devant = (f > 0.05) & (theta < 0) & (h < -0.045)
    for s in (-1, 1):
        met(devant & dedans([(s * 0.060, -0.066), (s * 0.040, -0.062), (s * 0.013, -0.106), (s * 0.026, -0.106)], x, h), NOIR_MAT)
    met(devant & (ax < 0.005) & (h < -0.062), (96, 96, 98))
    # Vis des côtés, joints du menton relevable, bord en caoutchouc
    for vis in ((905, 832), (1108, 970)):
        c = m([vis])[0]
        d = np.hypot(f - c[0], h - c[1])
        met((ax > 0.03) & (d < 0.0072), NOIR_MAT)
        met((ax > 0.03) & (d < 0.0055), (190, 186, 176))
    met((ax > 0.05) & trait(m([(940, 780), (1115, 890), (1050, 1030)]), 0.0014, f, h), (4, 4, 4))
    met(trait(m([(300, 655), (420, 760), (700, 830), (930, 865)]), 0.0010, f, h) & (ax > 0.05), (4, 4, 4))
    met(((theta < -58) | (theta > 238)) & (np.abs(phi) < 52), NOIR_MAT)
    # Visière : transparente et un peu fumée. Au-dessus de l'ouverture, on devine le décor.
    p = np.abs(phi)
    v0, v1 = np.interp(p, VISIERE_PHI, VISIERE_BAS), np.interp(p, VISIERE_PHI, VISIERE_HAUT)
    vis = (p < 67) & (theta > v0) & (theta < v1)
    haut_v = vis & (theta > v1 - 10)
    image[haut_v] = image[haut_v] * 0.55 + np.array((150, 150, 142)) * 0.30
    fond = vis & ~haut_v
    image[fond] = (np.array((62, 62, 58)) - np.clip((theta - v0) / 50, 0, 1)[..., None] * 26)[fond]
    met((p < 67) & (np.abs(theta - v1 + 10) < 0.7), (20, 20, 20))
    image = image.reshape(haut, 2, large, 2, 3).mean(axis=(1, 3)) / 255
    img = bpy.data.images.new("casque_decor", large, haut, alpha=False)
    img.pixels.foreach_set(np.dstack([image, np.ones((haut, large), np.float32)]).astype(np.float32).ravel())
    img.pack()
    return img


def decorer(o, uvs):
    couche = o.data.uv_layers.new(name="UVMap")
    for boucle in o.data.loops:
        couche.data[boucle.index].uv = uvs[boucle.vertex_index]


def nappe(nom, thetas, phis, dehors, c):
    """Grille posée sur la coque. thetas : une ligne d'angles par phi."""
    points, uvs = [], []
    for ligne in thetas:
        for t, p in zip(ligne, phis):
            x, h, f = surface(t, p, dehors)
            points.append((c.x + float(x), c.y + float(h), c.z - float(f)))
            uvs.append(((p + 90) / 180, (t + 120) / 360))
    n = len(phis)
    o = objet(nom, points, [(i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j) for i in range(len(thetas) - 1) for j in range(n - 1)], "casque_decor", 60)
    decorer(o, uvs)
    return o


def tourner_dehors(o, c):
    from formes import b
    if sum((f.center - b(c)).dot(f.normal) * f.area for f in o.data.polygons) < 0:
        o.data.flip_normals()


def casque(c):
    """Toutes les pièces du casque. c : milieu de la tête (repère du jeu)."""
    mat = matiere("casque_decor", "ffffff", 0.0, 0.14)
    noeuds = mat.node_tree
    img = noeuds.nodes.new("ShaderNodeTexImage")
    img.image = peindre()
    noeuds.links.new(img.outputs["Color"], noeuds.nodes["Principled BSDF"].inputs["Base Color"])
    MATIERES["casque_decor"] = mat
    matiere("casque_noir", "0c0c0e", 0.0, 0.14)
    def lieu(px, py, x):
        (f, h), = m([(px, py)])
        return (c.x + x, c.y + h, c.z - f)
    phis = [-89.9, -87, -82, -76, -66, -56, -46, -36, -26, -17, -8, 0, 8, 17, 26, 36, 46, 56, 66, 76, 82, 87, 89.9]
    coque = nappe("coque", [[t] * len(phis) for t in np.linspace(-120, 240, 61)], phis, 0.0, c)
    tourner_dehors(coque, c)
    pv = list(np.linspace(-66, 66, 23))
    v0, v1 = np.interp(np.abs(pv), VISIERE_PHI, VISIERE_BAS), np.interp(np.abs(pv), VISIERE_PHI, VISIERE_HAUT)
    visiere = nappe("visiere", [v0 + (v1 - v0) * k / 10 for k in range(11)], pv, 0.0055, c)
    tourner_dehors(visiere, c)
    modifier(visiere, "SOLIDIFY", thickness=0.0035, offset=-1)
    lisser(visiere, 50)
    p = [coque, visiere]
    for s in (-1, 1):
        p.append(tube("pivot", [lieu(905, 610, s * u) for u in (0.100, 0.1195, 0.1235)], [0.048, 0.048, 0.044], "casque_noir", 32))
        base = [lieu(855, 520, s * 0.1230), lieu(822, 640, s * 0.1230), lieu(1080, 722, s * 0.1200)]
        p.append(objet("cale", base + [lieu(872, 612, s * 0.1350)], [(0, 1, 2), (0, 1, 3), (1, 2, 3), (2, 0, 3)], "plastique", 10))
    def pose(liste):
        return [(c.x + x, c.y + h, c.z - f) for x, h, f in liste]
    p.append(ecusson("aeration", coque, pose([(0, 0.2, -0.051), (0.047, 0.2, 0.010), (0, 0.2, 0.043), (-0.047, 0.2, 0.010)]), "plastique", 0.008, 5))
    for s in (-1, 1):
        p.append(ecusson("sortie_air", coque, pose([(s * 0.086, 0.076, -0.125), (s * 0.060, 0.038, -0.145), (s * 0.052, -0.042, -0.145), (s * 0.076, 0.020, -0.135)]), "plastique", 0.004, 4))
    return p
