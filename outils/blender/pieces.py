"""Les pièces communes du décor : murs, portes, volets, fenêtres, toits, balustres... À réutiliser partout, aussi pour la route.

Avant de fabriquer une nouvelle pièce, regarder si elle existe ici. Règles et erreurs déjà faites : docs/GUIDE_DECOR.md.
Un point s'écrit (t, h, d) le long du mur choisi avec f.repere(a, b), comme dans creer_facade.py.
"""
import math
import random
import sys
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
import creer_facade as f
import formes
from creer_facade import FACE, NOIR, boite, finir, place, poutre, tuyau
from formes import biseau, bruit, lisser, modifier, objet

BRUN_BOIS, BRUN_BOIS_CLAIR = "4a3230", "5d3d39"
VIOLET, VIOLET_CLAIR = "5b4245", "684c50"


def vers_nous(o):
    if sum((q.normal * q.area for q in o.data.polygons), Vector()).dot(Vector((f.N.x, f.N.y, 0))) < 0:
        o.data.flip_normals()


def bloc(nom, contour, h0, h1, mat, couleur, bord=.008, **k):
    """Contour vu de dessus (points du plan), monté de h0 à h1."""
    n = len(contour)
    pts = [(x, h, -y) for h in (h0, h1) for x, y in contour]
    o = objet(nom, pts, [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], mat)
    if bord:
        biseau(o, bord, 1)
    return finir(o, couleur, **k)


def retrecir(contour, m):
    c = sum((Vector(p) for p in contour), Vector((0, 0))) / len(contour)
    return [tuple(Vector(p) + (c - Vector(p)).normalized() * m) for p in contour]


def mur_perce(nom, vides, t0, t1, haut, limite, couleurs, pas=.30, coins=(False, False), bas=0.0, lignes=()):
    """Mur en crépi avec de vrais trous. `couleurs` : (bas, haut), ou une fonction (t, h).
    `bas` : pied du mur. `lignes` : endroits où la couleur change. `coins` : revient de 11 cm sur le côté, au début et à la fin."""
    bords = {v for q in vides for v in q}
    ts = [(t, FACE) for t in f.decoupe([v for q in vides for v in q[:2]] + list(lignes), t0, t1, pas)]
    teinte = couleurs if callable(couleurs) else lambda t, h: couleurs[0] if h < limite else couleurs[1]
    ts = ([(t0, 0.0)] if coins[0] else []) + ts + ([(t1, 0.0)] if coins[1] else [])
    hs = f.decoupe([limite, min(2.4, haut)] + [v for q in vides for v in q[2:]], bas, haut, pas)
    n = len(hs)

    def point(t, d, h):
        if t0 < t < t1 and t not in bords and h not in bords:
            if h == limite:
                h += .008 * bruit((t, 3, 0), .14)
            d += .005 * bruit((t, h, 0), .5)
        return place((t, h, d))
    faces = []
    for i in range(len(ts) - 1):
        for j in range(n - 1):
            tm, hm = (ts[i][0] + ts[i + 1][0]) / 2, (hs[j] + hs[j + 1]) / 2
            if not any(a < tm < b and c < hm < e for a, b, c, e in vides):
                faces.append((i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1))
    o = objet(nom, [point(t, d, h) for t, d in ts for h in hs], faces, "peinture", 60)
    vers_nous(o)
    r = [finir(o, lambda c, p: teinte(c[0], c[1]), .08)]
    for a, b, c, e in vides:
        for (u, h), (v, g) in (((a, c), (a, e)), ((b, e), (b, c)), ((a, e), (b, e)), ((b, c), (a, c))):
            if h == g == 0:
                continue
            q = objet("Creux", [place(p) for p in ((u, h, FACE), (v, g, FACE), (v, g, -.06), (u, h, -.06))], [(0, 1, 2, 3)], "peinture")
            r.append(finir(q, teinte((u + v) / 2, (h + g) / 2)))
        r.append(boite("Fond sombre", a - .02, b + .02, c - .02, e + .02, -.09, -.055, "uni", NOIR, 0))
    return r


def eclats(nombre, t0, t1, h1, graine, evite=(), couleurs=("cdbfa6", "b9a88f")):
    r, sortie = random.Random(graine), []
    while len(sortie) < nombre:
        t, h = r.uniform(t0, t1), h1 * r.random() ** 1.4
        if any(a - .1 < t < b + .1 for a, b, *_ in evite):
            continue
        taille = r.uniform(.006, .014) if r.random() < .7 else r.uniform(.02, .045)
        pts = [place((t + taille * r.uniform(.4, 1.1) * math.cos(i * .8976), h + taille * r.uniform(.5, 1.4) * math.sin(i * .8976), FACE + .0085)) for i in range(7)]
        o = objet("Eclat", pts, [tuple(range(7))], "uni")
        vers_nous(o)
        sortie.append(finir(o, r.choice(couleurs)))
    return sortie


def chaperon(nom, a, b, h0, h1, large, dehors=0.0):
    """Dessus de muret en béton : gros grain, bords mangés. a, b : points du plan. `dehors` : décalage vers la droite de a→b."""
    a, b = Vector(a), Vector(b)
    u = (b - a).normalized()
    cote = Vector((u.y, -u.x))
    n = max(2, round((b - a).length / .16))
    anneaux = []
    for i in range(n + 1):
        c = a.lerp(b, i / n) + cote * dehors
        ligne = []
        for s, h in ((-.5, h0), (-.5, h1 - .015), (-.44, h1), (0, h1 + .004), (.44, h1), (.5, h1 - .015), (.5, h0)):
            q = c + cote * (s * large + .012 * bruit((c.x, c.y, s * 9 + h * 7), .13))
            ligne.append((q.x, h + .010 * bruit((c.x, c.y, s * 5 + 3), .17), -q.y))
        anneaux.append(ligne)
    o = formes.peau(nom, anneaux, "beton", 0)
    lisser(o, 50)
    return finir(o, lambda c, p: "aaa69b" if p[1] > h1 - .008 else "8d8a82", .60)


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


def ouvert(t, large, h0, h1, sens, **k):
    """Un battant ouvert à angle droit du mur, gonds en t. `sens` : l'écarte un peu de l'angle droit."""
    base = f.A.copy(), f.B.copy()
    pied = f.A + f.U * t + f.N * (FACE + .015)
    f.repere(pied, pied + (f.N + f.U * sens).normalized())
    r = battant(0, large, h0, h1, 0, **k)
    f.repere(*base)
    return r


def cadre(a, b, c, e, couleur=VIOLET):
    q = [(a, a + .045, c, e), (b - .045, b, c, e), (a + .045, b - .045, e - .045, e)]
    return [boite("Cadre", *x, -.055, FACE + .012, "bois", couleur, .004, varie=.2) for x in q]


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


def tole(nom, haut0, haut1, bas1, bas0, couleur, varie=.2, epais=.004):
    """Tôle ondulée entre quatre points (t, h, d) : les vagues descendent du haut vers le bas."""
    haut0, haut1, bas1, bas0 = [Vector(p) for p in (haut0, haut1, bas1, bas0)]
    n, pts = round((haut1 - haut0).length / .076) * 4, []
    for i in range(n + 1):
        v = Vector((0, .010 * math.cos(math.pi / 2 * i), 0))
        pts += [place(haut0.lerp(haut1, i / n) + v), place(bas0.lerp(bas1, i / n) + v)]
    o = objet(nom, pts, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n)], "tole_unie", 60)
    if sum((q.normal * q.area for q in o.data.polygons), Vector()).z < 0:
        o.data.flip_normals()
    if epais:
        modifier(o, "SOLIDIFY", thickness=epais, offset=0)
    return finir(o, couleur, varie)


def elargir(contour, m):
    """Contour vu de dessus, agrandi de m mètres de chaque côté (bord de toit)."""
    pts = [Vector(p) for p in contour]
    n = len(pts)
    sens = 1 if sum(pts[i].x * pts[(i + 1) % n].y - pts[(i + 1) % n].x * pts[i].y for i in range(n)) > 0 else -1
    r = []
    for i in range(n):
        u, v = (pts[i] - pts[i - 1]).normalized(), (pts[(i + 1) % n] - pts[i]).normalized()
        a, b = Vector((u.y, -u.x)) * sens, Vector((v.y, -v.x)) * sens
        r.append(tuple(pts[i] + (a + b) * (m / (1 + a.dot(b)))))
    return r


def balustres(t0, t1, h0, h1, d, nombre):
    """Rangée de balustres ronds, légers (72 triangles chacun)."""
    profil = [(0, .044), (.10, .030), (.22, .052), (.42, .060), (.72, .026), (.88, .036), (1, .046)]
    r = []
    for i in range(nombre):
        t = t0 + (t1 - t0) * (i + .5) / nombre
        o = formes.tube("Balustre", [place((t, h0 + (h1 - h0) * k, d)) for k, _ in profil], [x for _, x in profil], "peinture", 6, bouts=False)
        r.append(finir(o, "d9d6cd", .10))
    return r


def boule(t, h, d, rayon):
    """Boule blanche sur son petit socle. h : dessous du socle."""
    return [boite("Socle", t - .07, t + .07, h, h + .03, d - .07, d + .07, "peinture", "e2dfd8", .008),
            finir(formes.boule("Boule", place((t, h + .02 + rayon, d)), (rayon,) * 3, "peinture", 14), "e9e6df", .05)]


def grille(t0, t1, h0, h1, d, pas=.13, couleur="c9c6bb", fil=.008):
    """Grille de fenêtre en losanges, en fil de fer plat."""
    r, large, haut = [], t1 - t0, h1 - h0
    for sens in (1, -1):
        x = -haut + pas / 2
        while x < large:
            a, b = max(0, -x), min(haut, large - x)
            if b - a > .02:
                p, q = [(t0 + x + v if sens > 0 else t1 - x - v, h0 + v) for v in (a, b)]
                r.append(poutre("Fil de grille", (*p, d), (*q, d), fil, fil / 2, "uni", couleur, 0))
            x += pas
    return r


def sur_face(a, b):
    """Choisit un mur dont la face visible passe par a et b (sinon c'est son milieu)."""
    f.repere(a, b)
    f.repere(f.A - f.N * FACE, f.B - f.N * FACE)


def vers_local(p):
    """Point du plan (x, y) -> (t, d) sur le mur choisi."""
    q = Vector(p) - f.A
    return q.dot(f.U), q.dot(f.N)


def descente(p, haut, couleur="8d949b"):
    """Tuyau de descente du toit, avec ses manchons. p : point du plan."""
    t, d = vers_local(p)
    return [tuyau("Descente", [(t, haut, d), (t, .02, d)], .050, "metal", couleur, 10)] + \
           [tuyau("Manchon", [(t, h + .05, d), (t, h - .05, d)], .058, "metal", "7f868d", 10) for h in (.35, haut * .5)]


def garde_corps(troncons, hauteurs, epais, panneaux, poteaux, dessus=None, noir="2c2829"):
    """Balustrade ou balcon : bas plein, panneaux à jour, poteaux et dessus. Le devant est à d = 0.
    `hauteurs` : (pied, haut du bas, bas du dessus, dessus). `panneaux` : (genre, t0, t1), genre « claustra » ou « balustres »."""
    h0, h1, h2, h3 = hauteurs
    r = []
    for a, b in troncons:
        r.append(boite("Bas", a, b, h0, h1, -epais, 0, "peinture", noir, .008))
        r.append(boite("Dessus", a, b, h2, h3, -epais - .01, .012, "peinture", noir, .008))
        if dessus:
            r.append(boite("Dessus clair", a + .01, b - .01, h3 - .004, h3 + .012, -epais, .004, "peinture", dessus, .004))
    for t in poteaux:
        r.append(boite("Poteau", t - .06, t + .06, h1 - .005, h2 + .005, -epais + .01, -.006, "peinture", noir, .006))
    for genre, a, b in panneaux:
        if genre == "claustra":
            r.append(boite("Claustra", a, b, h1 - .005, h2 + .005, -epais / 2 - .03, -.03, "claustra", "dcdad4", 0))
        else:
            r += balustres(a, b, h1, h2, -epais / 2, max(2, round((b - a) / .155)))
    return r


def fenetre_a_grille(vide, volet=None, **k):
    """Fenêtre fermée par une grille, avec un volet ouvert à plat sur le mur. `volet` : (début, fin)."""
    a, b, c, e = vide
    r = cadre(a, b, c, e, BRUN_BOIS) + grille(a + .045, b - .045, c, e - .045, FACE - .02)
    return r + (battant(*volet, c, e, FACE + .035, 2, **k) if volet else [])


def planches(a, b, h0, h1, nombre, couleurs, epais=.022, t0=0.0, t1=None):
    """Planches couchées entre deux points du plan, avec un fond sombre derrière. Le dehors est à droite de a vers b."""
    f.repere(a, b)
    t1 = (f.B - f.A).length if t1 is None else t1
    pas, r = (h1 - h0) / nombre, [boite("Fond", t0 + .01, t1 - .01, h0 + .01, h1 - .01, -epais - .01, -epais, "uni", "17120f", 0)]
    for i in range(nombre):
        c = couleurs[i % len(couleurs)]
        r.append(boite("Planche", t0 + .004 * (i % 2), t1 - .005 * (i % 3), h0 + pas * i + .003, h0 + pas * (i + 1) - .004, -epais, .003 * (i % 2), "bois", c, .003,
                       varie=.35, couche=True))
    return r


def pointes(t0, t1, h0, haut, nombre, arc=0.0, noir="1e1f21"):
    """Pointes de portail en fer de lance, posées sur le bord h0. `arc` : le milieu monte un peu plus que les bouts."""
    r = []
    for i in range(nombre):
        t = t0 + (t1 - t0) * (i + .5) / nombre
        h = haut + arc * math.sin(math.pi * (i + .5) / nombre)
        r.append(boite("Tige", t - .007, t + .007, h0 - .01, h, -.007, .007, "metal", noir, 0))
        s = .020
        pts = [(t, h - .01, 0), (t - s, h + .03, 0), (t, h + .03, s * .5), (t + s, h + .03, 0), (t, h + .03, -s * .5), (t, h + .11, 0)]
        o = objet("Fer de lance", [place(p) for p in pts], [(0, 2, 1), (0, 3, 2), (0, 4, 3), (0, 1, 4), (5, 1, 2), (5, 2, 3), (5, 3, 4), (5, 4, 1)], "metal")
        r.append(finir(o, noir))
    return r
