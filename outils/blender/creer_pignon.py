"""Construit le pignon vert de la maison B (balcon, volets, toit) et le côté de l'escalier.

    blender --background --factory-startup --python-exit-code 1 --python outils/blender/creer_pignon.py

Même méthode que creer_facade.py : un point s'écrit (t, h, d) le long du mur choisi. Sur le pignon, t part du mur d'enclos
et finit au coin de la façade. Tailles mesurées sur les images de la vidéo du 29 décembre 2026.
"""
import math
import sys
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
import creer_facade as f
import formes
from creer_facade import (BRUN, BRUN_ROUGE, CREME, FACE, HAUT_BANDE, HAUT_VERT, LIEU, LIMITE, NOIR, ROUGE_TOIT, boite, finir, place,
                          poutre, tuyau)
from formes import lisser, modifier, objet

PIGNON = next(m for m in LIEU["murs"] if m["nom"] == "Maison B, pignon")
LONG = math.dist(PIGNON["a"], PIGNON["b"])
BAS_TOIT, FAITE, T_FAITE = 3.62, 4.74, LONG / 2      # dessous du toit
VOLETS = [(o["debut"], o["debut"] + o["largeur"], o["bas"], o["haut"]) for o in PIGNON["ouvertures"]]
PORTE_HAUT = (1.13, 1.81, 2.40, 4.22)
FENETRE_HAUT = (2.69, 3.02, 3.22, 4.05)
BRUN_BOIS, BRUN_BOIS_CLAIR = "4a3230", "5d3d39"
BAL0, BAL1, BAL_D = 0.26, 2.74, 0.80                 # balcon : bouts et avancée
BAL_BAS, BAL_HAUT = 2.18, 3.24
CIMENT, CIMENT_SALE = "a3a19a", "7d7a74"


def sur_pignon():
    f.repere(PIGNON["a"], PIGNON["b"])


def sur_facade():
    f.repere(f.MUR["a"], f.MUR["b"])


COIN = LONG + .06                                    # passe un peu sous le coin de la façade, pour ne pas voir de fente


def dessous(t):
    """Hauteur du dessous du toit au-dessus du mur."""
    return FAITE - (FAITE - BAS_TOIT) * abs(t - T_FAITE) / T_FAITE


# --- Le mur --------------------------------------------------------------------------------------------------
def crepi():
    vides = VOLETS + [PORTE_HAUT, FENETRE_HAUT]
    bords = {v for q in vides for v in q}
    ts = f.decoupe([T_FAITE] + [v for q in vides for v in q[:2]], 0.0, LONG, 0.18) + [COIN]
    hs = f.decoupe([LIMITE, HAUT_VERT, HAUT_BANDE] + [v for q in vides for v in q[2:]], 0.0, FAITE, 0.18)
    n = len(hs)

    def point(t, h):
        d, libre = FACE - (.004 if t == COIN else 0), 0 < t < LONG and t not in bords and h not in bords
        if h in (LIMITE, HAUT_VERT, HAUT_BANDE) and libre:
            h += 0.006 * formes.bruit((t, h, 0), 0.12)
        if libre:
            d += 0.004 * formes.bruit((t, h, 7), 0.5)
        return place((t, min(h, dessous(t)), d))
    faces = []
    for i in range(len(ts) - 1):
        for j in range(n - 1):
            tm, hm = (ts[i] + ts[i + 1]) / 2, (hs[j] + hs[j + 1]) / 2
            if any(a < tm < b and c < hm < e for a, b, c, e in vides) or hs[j] >= max(dessous(ts[i]), dessous(ts[i + 1])):
                continue
            faces.append((i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1))
    o = objet("Mur du pignon", [point(t, h) for t in ts for h in hs], faces, "peinture", 60)
    vers_nous(o)
    r = [finir(o, lambda c, p: f.couleur_pignon(c[1]), 0.07)]
    for a, b, c, e in vides:
        for (t0, h0), (t1, h1) in (((a, c), (a, e)), ((b, e), (b, c)), ((a, e), (b, e)), ((b, c), (a, c))):
            q = objet("Creux", [place(p) for p in ((t0, h0, FACE), (t1, h1, FACE), (t1, h1, 0), (t0, h0, 0))], [(0, 1, 2, 3)], "peinture")
            r.append(finir(q, f.couleur_pignon((h0 + h1) / 2)))
        r.append(boite("Fond sombre", a - .02, b + .02, c - .02, e + .02, -.05, -.02, "uni", NOIR, 0))
    return r


def vers_nous(o):
    if sum((q.normal * q.area for q in o.data.polygons), Vector()).dot(Vector((f.N.x, f.N.y, 0))) < 0:
        o.data.flip_normals()


# --- Les volets et la petite fenêtre ---------------------------------------------------------------------------
def battant(t0, t1, h0, h1, d, panneaux, mat="bois", cadre=BRUN_BOIS, plein=BRUN_BOIS_CLAIR, dos="35231f"):
    """Volet en bois : un cadre et des panneaux en relief."""
    c = min(.055, (t1 - t0) * .22)
    r = [boite("Fond de volet", t0, t1, h0, h1, d - .03, d - .012, mat, dos, 0)]
    for a, b in ((t0, t0 + c), (t1 - c, t1)):
        r.append(boite("Montant de volet", a, b, h0, h1, d - .012, d + .010, mat, cadre, .003, varie=.15))
    pas = (h1 - h0 - c) / panneaux
    for i in range(panneaux + 1):
        r.append(boite("Traverse de volet", t0 + c, t1 - c, h0 + pas * i, h0 + pas * i + c, d - .012, d + .009, mat, cadre, .003, varie=.15, couche=True))
    for i in range(panneaux):
        r.append(f.panneau(t0 + c, t1 - c, h0 + pas * i + c, h0 + pas * (i + 1), d - .010, .018, mat, plein))
    return r


def volets():
    r = []
    for a, b, c, e in VOLETS:
        if b - a > .5:
            m = (a + b) / 2
            r += battant(a + .02, m - .004, c + .02, e - .02, FACE - .01, 2) + battant(m + .004, b - .02, c + .02, e - .02, FACE - .01, 2)
        else:
            r += battant(a + .02, b - .02, c + .02, e - .02, FACE - .01, 2)
        for q in ((a, a + .025, c, e), (b - .025, b, c, e), (a, b, e - .025, e), (a, b, c, c + .025)):
            r.append(boite("Cadre de volet", *q, FACE - .05, FACE + .008, "bois", BRUN_BOIS, .003))
    for a, b in ((.02, .75), (2.54, 3.36)):
        r += f.linteau(a, b, 2.09)
    return r


def carreaux(t0, t1, h0, h1, d, colonnes, rangs):
    """Fenêtre à petits carreaux : cadre, croisillons et vitre."""
    c = .035
    r = [boite("Vitre", t0 + c, t1 - c, h0 + c, h1 - c, d - .008, d - .002, "verre", "3d4a4a", 0)]
    for q in ((t0, t0 + c, h0, h1), (t1 - c, t1, h0, h1), (t0 + c, t1 - c, h0, h0 + c), (t0 + c, t1 - c, h1 - c, h1)):
        r.append(boite("Cadre", *q, d - .022, d + .022, "bois", BRUN_BOIS, .004, varie=.15))
    for i in range(1, colonnes):
        x = t0 + c + (t1 - t0 - 2 * c) * i / colonnes
        r.append(boite("Croisillon", x - .011, x + .011, h0 + c, h1 - c, d - .014, d + .014, "bois", BRUN_BOIS, .003))
    for i in range(1, rangs):
        y = h0 + c + (h1 - h0 - 2 * c) * i / rangs
        r.append(boite("Croisillon", t0 + c, t1 - c, y - .011, y + .011, d - .013, d + .013, "bois", BRUN_BOIS, .003))
    return r


def etage():
    """La petite fenêtre, et la porte-fenêtre du balcon avec ses deux battants ouverts."""
    a, b, c, e = FENETRE_HAUT
    r = carreaux(a, b, c, e, FACE, 2, 3)
    a, b, c, e = PORTE_HAUT
    for q in ((a, a + .04, c, e), (b - .04, b, c, e), (a + .04, b - .04, e - .04, e)):
        r.append(boite("Cadre de porte", *q, 0, FACE + .02, "bois", BRUN_BOIS, .005, varie=.15))
    base = f.A.copy(), f.B.copy()
    for t, sens in ((b, 1), (a, -1)):                         # un battant se construit à plat sur un mur imaginaire, à angle droit
        pied = f.A + f.U * t + f.N * (FACE + .02)
        ouvert = (f.N + f.U * .12 * sens).normalized()
        f.repere(pied, pied + ouvert)
        r += carreaux(0, .36, c + .62, e - .03, 0, 2, 4)
        r += [boite("Bas du battant", 0, .36, c + .02, c + .62, -.022, .022, "bois", BRUN_BOIS, .004, varie=.15)]
        f.repere(*base)
    return r


# --- Le balcon -------------------------------------------------------------------------------------------------
def coque(nom, retrait, h0, h1, epais, couleur, ouvert=False):
    """Bandeau qui fait le tour du balcon, aux coins coupés. `ouvert` : sans le devant."""
    x = retrait
    contour = [(BAL0 + x, FACE - .01), (BAL0 + x, .50), (BAL0 + .13 + x * .6, BAL_D - x), (BAL1 - .13 - x * .6, BAL_D - x), (BAL1 - x, .50), (BAL1 - x, FACE - .01)]
    r = []
    for i, (p, q) in enumerate(zip(contour, contour[1:])):
        if ouvert and i == 2:
            continue
        axe = Vector((q[0] - p[0], q[1] - p[1])).normalized()
        dedans = Vector((axe.y, -axe.x)) * epais              # vers l'intérieur du balcon
        pts = [(p[0], h0, p[1]), (q[0], h0, q[1]), (q[0] + dedans.x, h0, q[1] + dedans.y), (p[0] + dedans.x, h0, p[1] + dedans.y)]
        pts += [(a, h1, c) for a, _, c in pts]
        o = objet(nom, [place(v) for v in pts], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], "peinture")
        r.append(finir(formes.biseau(o, .006), couleur))
    return r


def balcon():
    r = coque("Bas du balcon", 0, BAL_BAS, 2.58, .10, BRUN_ROUGE)
    r += coque("Côté du balcon", 0, 2.58, 3.15, .10, BRUN, ouvert=True)
    r += coque("Main courante", -.012, 3.14, BAL_HAUT, .125, BRUN)
    r.append(boite("Dalle du balcon", BAL0 + .16, BAL1 - .16, 2.24, 2.36, FACE - .02, BAL_D - .11, "peinture", "d9d0b4", .006))
    g, d = BAL0 + .13, BAL1 - .13                             # devant : panneau blanc, balustres, panneau blanc
    r.append(boite("Montant du balcon", g - .02, g + .05, 2.57, 3.15, BAL_D - .10, BAL_D - .002, "peinture", BRUN, .005))
    r.append(boite("Montant du balcon", d - .05, d + .02, 2.57, 3.15, BAL_D - .10, BAL_D - .002, "peinture", BRUN, .005))
    p0, p1 = g + .56, d - .56
    for a, b in ((g + .05, p0), (p1, d - .05)):
        r.append(boite("Panneau blanc", a, b, 2.575, 3.145, BAL_D - .075, BAL_D - .018, "peinture", "eceae6", .006))
    nb = 6
    for i in range(nb):
        r.append(balustre(p0 + (p1 - p0) * (i + .5) / nb, BAL_D - .05))
    for t in (g + .02, d - .02):
        r.append(boite("Socle de boule", t - .07, t + .07, BAL_HAUT - .01, BAL_HAUT + .05, BAL_D - .13, BAL_D + .01, "peinture", "eceae6", .01))
        boule = formes.boule("Boule", place((t, BAL_HAUT + .155, BAL_D - .06)), (.118, .118, .118), "peinture", 20)
        r.append(finir(boule, "f0eeea", .03))
    for t in (BAL0 + .24, BAL1 - .24):
        r.append(console(t))
    return r


def balustre(t, d):
    profil = [(2.58, .032), (2.62, .032), (2.63, .020), (2.66, .030), (2.74, .037), (2.82, .028), (2.93, .017), (3.01, .017), (3.04, .026),
              (3.06, .018), (3.09, .030), (3.145, .030)]
    return finir(formes.tube("Balustre", [place((t, h, d)) for h, _ in profil], [x for _, x in profil], "peinture", 8), "eceae6", .03)


def console(t):
    """Support arrondi sous le balcon."""
    arc = [(FACE - .02, 2.23), (.64, 2.23), (.62, 2.17)] + [(FACE + .50 * (1 - math.sin(a)), 2.17 - .20 * math.sin(a)) for a in (.25, .6, 1.0, 1.35, math.pi / 2)] + [(FACE - .02, 1.97)]
    n = len(arc)
    pts = [place((x, h, d)) for x in (t - .10, t + .10) for d, h in arc]
    o = objet("Console", pts, [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], "peinture", 30)
    return finir(o, "d9d0b4")


# --- Le toit ---------------------------------------------------------------------------------------------------
def toit():
    """Pan arrière, tôle de rive rouge, et plafond clair en pente avec une partie plate au milieu."""
    r = []
    pans = [t["points"] for t in LIEU["toits"] if t["nom"] == "Toit de la maison B"]

    def loc(p):
        q = Vector(p[:2]) - f.A
        return Vector((q.dot(f.U), p[2], q.dot(f.N)))
    h0, h1, b1, b0 = [loc(p) for p in pans[1]]                # faîte (pignon, escalier), bas (escalier, pignon)
    n = round((h1 - h0).length / .076) * 4
    pts = []
    for i in range(n + 1):
        v = Vector((0, .010 * math.cos(math.pi / 2 * i), 0))
        pts += [place(b0.lerp(b1, i / n) + v), place(h0.lerp(h1, i / n) + v)]
    o = objet("Tole du pan arriere", pts, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n)], "tole_unie", 60)
    if sum((q.normal * q.area for q in o.data.polygons), Vector()).z < 0:
        o.data.flip_normals()
    r.append(finir(o, ROUGE_TOIT, .18))
    r.append(tuyau("Faitage", [h0 + Vector((0, .01, .02)), h1 + Vector((0, .01, 0))], .045, "tole_unie", "84534e", 10))
    avant = loc(pans[0][0])
    for bas in (avant, b0):                                   # rive : une tôle pliée, un peu cabossée
        k = 26
        pts = []
        for i in range(k + 1):
            p = bas.lerp(h0, i / k)
            for dh, dd in ((.035, .012), (-.12, .020 + .010 * math.cos(i * 1.7)), (-.27, .012 + .016 * math.cos(i * 1.7 + 1))):
                pts.append(place(p + Vector((0, dh + (.010 * math.cos(i * 2.3) if dh < -.2 else 0), dd))))
        o = objet("Tole de rive", pts, [(i * 3 + j, i * 3 + j + 1, i * 3 + j + 4, i * 3 + j + 3) for i in range(k) for j in range(2)], "tole_unie", 40)
        vers_nous(o)
        modifier(o, "SOLIDIFY", thickness=.005, offset=0)
        lisser(o, 40)
        r.append(finir(o, "8c5550", .20))
    # plafond : suit la pente, sauf au milieu où il est plat
    plat = 4.42

    def bord(t):                                              # avancée du toit à cet endroit
        bas = avant if t > h0.x else b0
        k = (t - bas.x) / (h0.x - bas.x)
        return bas.z + (h0.z - bas.z) * k, bas.y + (h0.y - bas.y) * k
    ts = [b0.x + .02] + [h0.x + (i / 12) * 1.9 for i in range(-12, 13)] + [avant.x - .02]
    ts = sorted(t for t in ts if b0.x < t < avant.x)
    pts = []
    for t in ts:
        d, h = bord(t)
        y = min(h - .13, plat)
        pts += [place((t, y, FACE - .02)), place((t, y, d - .01)), place((t, h - .02, d - .01))]
    m = len(ts)
    o = objet("Plafond du toit", pts, [(3 * i, 3 * i + 1, 3 * i + 4, 3 * i + 3) for i in range(m - 1)], "peinture", 40)
    if sum((q.normal * q.area for q in o.data.polygons), Vector()).z > 0:
        o.data.flip_normals()
    r.append(finir(o, "cfc6ae", .12))
    pris = [i for i in range(m - 1) if abs((ts[i] + ts[i + 1]) / 2 - h0.x) < 1.0]
    o = objet("Bord noirci", [place((ts[i], y, d + .045)) for i in range(m) for d, h in (bord(ts[i]),) for y in (min(h - .13, plat) - .05, h - .02)],
              [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in pris], "peinture", 40)
    vers_nous(o)
    r.append(finir(o, "45443b", .35))
    for s in (-1, 1):                                         # bouts de poutre sous la pente
        t = T_FAITE + s * 1.12
        r.append(boite("Bout de poutre", t - .05, t + .05, dessous(t) - .16, dessous(t) - .04, FACE - .02, FACE + .34, "bois", BRUN_BOIS_CLAIR, .005))
    return r


def parabole():
    """L'antenne parabolique posée au bout du balcon."""
    c = Vector((BAL0 + .30, 3.62, .62))
    axe = Vector((-.45, .30, .84)).normalized()
    u = axe.cross(Vector((0, 1, 0))).normalized()
    v = u.cross(axe)
    pts, k = [c - axe * .07], 20
    for x, z in ((.16, -.045), (.32, .02)):
        pts += [c + (u * math.cos(a) + v * math.sin(a)) * x + axe * z for a in (2 * math.pi * i / k for i in range(k))]
    faces = [(0, 1 + i, 1 + (i + 1) % k) for i in range(k)] + [(1 + i, 1 + k + i, 1 + k + (i + 1) % k, 1 + (i + 1) % k) for i in range(k)]
    o = objet("Parabole", [place(p) for p in pts], faces, "metal", 60)
    modifier(o, "SOLIDIFY", thickness=.006, offset=0)
    tete = c + axe * .42 - v * .10
    return [finir(o, "8f9395"), tuyau("Bras", [c - v * .30, tete], .010, "metal", "6f7274", 6), tuyau("Tete", [tete - axe * .05, tete + axe * .05], .028, "metal", "3a3c3e", 8),
            tuyau("Pied", [c - axe * .06, c - axe * .10 - Vector((0, .16, 0)), Vector((c.x, 3.22, .72))], .017, "metal", "6f7274", 8)]


# --- Le côté de l'escalier ---------------------------------------------------------------------------------------
def le_long(p):
    q = Vector(p) - f.A
    return q.dot(f.U), q.dot(f.N)


def marches():
    r = []
    toutes = [v for v in LIEU["volumes"] if v["nom"] == "Escalier, marche"]
    fin = le_long(toutes[0]["contour"][1])[1]
    for i, v in enumerate(toutes):
        t0, d1 = le_long(v["contour"][0])
        t1 = le_long(v["contour"][3])[0]
        h1, h0 = v["haut"], toutes[i - 1]["haut"] if i else 0.0
        d0 = le_long(toutes[i + 1]["contour"][0])[1] if i + 1 < len(toutes) else fin
        clair = i < 3
        bord = .035 if i < 2 else 0.0                         # les deux premières marches dépassent un peu
        r.append(boite("Marche", t0 - bord, t1 + bord * .5, h0 - .01, h1 - .008, d0 - .02, d1, "beton", CIMENT_SALE if clair else "4a312d", .012, varie=.25))
        if clair:
            r.append(boite("Dessus carrelé", t0 - bord + .006, t1 + bord * .5 - .006, h1 - .015, h1, d0 - .02, d1 - .006, "carreaux_blancs", "f2ead9", .003))
        else:
            r.append(boite("Nez de marche usé", t0 + .02, t1 - .02, h1 - .014, h1 - .003, d1 - .035, d1 + .003, "beton", "a8988b", .004, varie=.4))
    return r


def murs_escalier():
    """Le mur gris de la maison à gauche des marches, et le mur bas avec son poteau à droite."""
    r = []
    bas = next(v for v in LIEU["volumes"] if v["nom"] == "Escalier, marche")["contour"]
    t0, fond = le_long(bas[0])[0], -LONG + .15
    a, b = f.LONG + .021, t0
    haut = lambda d: min(3.60 + (FACE - d) * .55, 4.74 - max(0, -d - T_FAITE) * .55)
    ds = [FACE - .012] + [FACE - i * (FACE - fond) / 16 for i in range(1, 17)]
    pts = [place((b, h, d)) for d in ds for h in (0, .9, 1.8, 2.7, haut(d))]
    o = objet("Mur gris", pts, [(5 * i + j, 5 * i + j + 1, 5 * i + j + 6, 5 * i + j + 5) for i in range(16) for j in range(4)], "beton", 40)
    if sum((q.normal * q.area for q in o.data.polygons), Vector()).dot(Vector((f.U.x, f.U.y, 0))) < 0:
        o.data.flip_normals()
    r.append(finir(o, CIMENT, .25))
    r.append(boite("Tranche du mur gris", a - .02, b, 0, 3.60, FACE - .06, FACE - .010, "beton", CIMENT, .010, varie=.25))
    m = next(v for v in LIEU["volumes"] if v["nom"] == "Mur de l'escalier")
    (g, d1), (d, _) = le_long(m["contour"][0]), le_long(m["contour"][1])
    d0 = le_long(m["contour"][3])[1]
    r.append(boite("Mur de l'escalier", g + .004, d, 0, m["haut"], d0, d1 - .10, "beton", CIMENT, .012, varie=.25))
    r.append(boite("Pilier brun", g, d + .01, 0, 1.50, d1 - .12, d1, "peinture", BRUN, .010))
    r.append(poutre("Poteau en bois", ((g + d) / 2, 1.50, d1 - .06), ((g + d) / 2 + .02, m["haut"] + .10, d1 - .06), .15, .10, "bois", "a98a80", .008, (1, 0, 0), varie=.25))
    return r


def porte_planches():
    """La vieille porte en planches ouverte à droite de l'escalier."""
    c = next(v for v in LIEU["volumes"] if v["nom"] == "Porte en planches")
    (t0, d0), (t1, _) = le_long(c["contour"][0]), le_long(c["contour"][1])
    d = d0 + .02
    h1, nb, r = c["haut"], 5, []
    pas = (t1 - t0) / nb
    for i in range(nb):
        r.append(boite("Planche", t0 + pas * i + .002, t0 + pas * (i + 1) - .002, .10, h1 - .05 * i, d - .012, d + .012, "bois", ("5a4338", "4d3a31", "634a3c")[i % 3], .004, varie=.3))
    r.append(boite("Fond de la porte", t0 + .004, t1 - .004, .11, h1 - .05 * nb, d - .010, d + .004, "uni", "1d1714", 0))
    for h in (.18, .92, 1.50):
        r.append(boite("Barre de porte", t0 + .01, t1 - .01, h, h + .075, d + .012, d + .034, "bois", "5f483b", .004, varie=.3, couche=True))
    r.append(poutre("Barre en biais", (t0 + .06, h1 - .04, d + .040), (t1 - .04, 1.40, d + .040), .10, .022, "bois", "4f3c33", .004, (0, 1, 0), varie=.3, couche=True))
    r.append(boite("Verrou", t1 - .10, t1 + .02, 1.53, 1.56, d + .034, d + .046, "metal", "8d8d88", .002))
    return r


def etapes():
    P, E = (LONG / 2, 1.9, 0), (10.0, 1.2, 0)
    liste = [
        (sur_pignon, "Le mur vert", "Quatre couleurs : brun rouge, vert, une bande blanche, puis crème jusqu'au toit.", crepi, P, 8.0),
        (sur_pignon, "Les volets", "Des panneaux en bois, et une petite dalle au-dessus des fenêtres étroites.", volets, (2.0, 1.6, 0), 4.0),
        (sur_pignon, "L'étage", "La petite fenêtre à carreaux et la porte du balcon, ouverte comme dans ta vidéo.", etage, (1.9, 3.4, .2), 4.0),
        (sur_pignon, "Le balcon", "Deux panneaux blancs, des balustres, et deux boules blanches.", balcon, (1.5, 2.8, .4), 4.5),
        (sur_pignon, "Le toit", "La tôle rouge du bord et le plafond clair dessous.", toit, (2.0, 4.0, .3), 5.5),
        (sur_pignon, "La parabole", "Elle est posée au bout du balcon.", parabole, (.8, 3.4, .4), 3.5),
        (sur_facade, "Les marches", "Les trois premières sont carrelées, les autres sont brunes et usées.", marches, E, 5.0),
        (sur_facade, "Les murs de l'escalier", "Un mur gris à gauche. À droite, un pilier brun et un poteau en bois.", murs_escalier, E, 6.0),
        (sur_facade, "La porte en planches", "Des vieilles planches, trois barres et une barre en biais.", porte_planches, (10.5, 1.1, 0), 4.0),
    ]
    global _murs
    _murs = [q[0] for q in liste]

    def avec(mur, faire):
        def g():
            mur()
            return faire()
        return g
    return [(titre, texte, avec(mur, faire), point, distance) for mur, titre, texte, faire, point, distance in liste]


def choisir_mur(i):
    _murs[i]()


if __name__ == "__main__":
    f.fabriquer("maison_b_pignon", etapes())
