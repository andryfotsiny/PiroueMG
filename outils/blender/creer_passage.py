"""Construit le passage : le mur de la maison A avec ses portes et ses bancs, puis le muret, l'abri, la table et le mur du fond.

    blender --background --factory-startup --python-exit-code 1 --python outils/blender/creer_passage.py [-- portes|passage]

Places et tailles : jeu/donnees/lieu.json. Détails : vidéo du 29 décembre 2026 (aller 001 à 036, retour 060 à 094).
Un point s'écrit (t, h, d) le long du mur choisi, comme dans creer_facade.py.
"""
import math
import random
import sys
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
import creer_facade as f
import formes
from creer_facade import BRUN, FACE, LIEU, NOIR, boite, finir, place, poutre, tuyau
from creer_pignon import battant, vers_nous
from formes import biseau, bruit, lisser, modifier, objet

VIOLET, VIOLET_CLAIR = "5b4245", "684c50"
MUR_ROUGE, MUR_ROUGE_VIF, BLANC_SALE = "683631", "7d4239", "d3d1cb"
CIMENT, CIMENT_SOMBRE, CREPI_A = "aba79c", "837d74", "d2ccbd"
MUR_A = next(m for m in LIEU["murs"] if m["nom"] == "Maison A, côté passage")
FOND = next(m for m in LIEU["murs"] if m["nom"] == "Mur du fond du passage")
MURETS = [m for m in LIEU["murs"] if m["nom"].startswith("Muret rouge")]
LONG_A = math.dist(MUR_A["a"], MUR_A["b"])
BAS_A = MUR_A["bas"]["hauteur"]


def volumes(nom):
    return [v for v in LIEU["volumes"] if v["nom"].startswith(nom)]


def sur_a():
    f.repere(MUR_A["a"], MUR_A["b"])


def en_face():
    """Même ligne que le mur A, mais retournée : on regarde vers le muret (t compté depuis l'autre bout, d négatif)."""
    f.repere(MUR_A["b"], MUR_A["a"])


def sur_fond():
    f.repere(FOND["a"], FOND["b"])


def sur_abri():
    """Le long de l'abri, d vers le passage (les poteaux sont de l'autre côté : d négatif)."""
    a, b = volumes("Abri, planche")[0]["contour"][:2]
    f.repere(b, a)


def local2(p):
    q = Vector(p) - f.A
    return q.dot(f.U), q.dot(f.N)


# --- Formes communes -------------------------------------------------------------------------------------------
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


def mur_perce(nom, vides, t0, t1, haut, limite, couleurs, pas=.30, coins=(False, False)):
    """Mur en crépi avec de vrais trous. `couleurs` : (bas, haut). `coins` : revient de 11 cm sur le côté, au début et à la fin."""
    bords = {v for q in vides for v in q}
    ts = [(t, FACE) for t in f.decoupe([v for q in vides for v in q[:2]], t0, t1, pas)]
    ts = ([(t0, 0.0)] if coins[0] else []) + ts + ([(t1, 0.0)] if coins[1] else [])
    hs = f.decoupe([limite, min(2.4, haut)] + [v for q in vides for v in q[2:]], 0.0, haut, pas)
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
    r = [finir(o, lambda c, p: couleurs[0] if c[1] < limite else couleurs[1], .08)]
    for a, b, c, e in vides:
        for (u, h), (v, g) in (((a, c), (a, e)), ((b, e), (b, c)), ((a, e), (b, e)), ((b, c), (a, c))):
            if h == g == 0:
                continue
            q = objet("Creux", [place(p) for p in ((u, h, FACE), (v, g, FACE), (v, g, -.06), (u, h, -.06))], [(0, 1, 2, 3)], "peinture")
            r.append(finir(q, couleurs[0] if (h + g) / 2 < limite else couleurs[1]))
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


# --- Le mur de la maison A : portes, volets, bancs ---------------------------------------------------------------
OUV = [(o["debut"], o["debut"] + o["largeur"], o["bas"], o["haut"], o["type"]) for o in MUR_A["ouvertures"]]
VOLETS_A = [q[:4] for q in OUV if q[4] == "volet"]
NICHE = next(q[:4] for q in OUV if q[4] == "fenetre")
PORTES_A = [q[:4] for q in OUV if q[4] == "porte"]


def mur_a():
    vides = VOLETS_A + [NICHE] + PORTES_A
    r = mur_perce("Mur de la maison A", vides, 0.0, LONG_A, MUR_A["hauteur"], BAS_A, (BRUN, CREPI_A), .34, (True, True))
    a, b, c, e = NICHE                                        # la petite niche n'est pas un trou noir : son fond est clair
    r.append(boite("Fond de la niche", a - .01, b + .01, c - .01, e + .01, -.055, -.03, "peinture", "b3a68c", 0))
    return r + eclats(46, .2, LONG_A - .1, BAS_A, 11, PORTES_A)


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
    return [boite("Cadre", *x, 0, FACE + .012, "bois", couleur, .004, varie=.2) for x in q]


def volets_a():
    a, b, c, e = VOLETS_A[0]                                  # le premier est ouvert, comme dans la vidéo
    m = (b - a) / 2 - .03
    r = cadre(a, b, c, e) + ouvert(a + .02, m, c + .01, e - .02, -.10, panneaux=2, cadre=VIOLET, plein=VIOLET_CLAIR, dos=VIOLET)
    r += ouvert(b - .02, m, c + .01, e - .02, .45, panneaux=2, cadre=VIOLET, plein=VIOLET_CLAIR, dos=VIOLET)
    r += f.linteau(a - .12, b + .12, e + .10)
    a, b, c, e = VOLETS_A[1]                                  # le second est fermé
    m = (a + b) / 2
    r += cadre(a, b, c, e, "5d3a3b")
    for x, y in ((a + .045, m - .004), (m + .004, b - .045)):
        q = (y - x - .02) / 2
        for u in (x, x + q + .02):
            r += battant(u, u + q, c + .02, e - .05, FACE - .005, 2, cadre="5d3a3b", plein="6c4545")
    return r


def portes_a():
    r = []
    for i, (a, b, c, e) in enumerate(PORTES_A):
        mat, fin = ("porte_ecaillee", "ffffff") if i else ("bois", VIOLET)
        r += cadre(a, b, c, e, VIOLET)
        r += ouvert(b - .03, (b - a) * .40, c + .02, e - .05, .06, panneaux=2, mat=mat, cadre=fin, plein="f4f0f0" if i else VIOLET_CLAIR, dos=fin)
        pied = b - .03                                        # serrure au bout du battant
        r.append(boite("Serrure", pied - .034, pied - .012, 1.12, 1.24, FACE + .29, FACE + .38, "metal", "77746e", .003))
        if i:                                                 # barre de fer et planche en biais clouée en bas
            r.append(boite("Barre de fer", pied - .045, pied - .030, 1.30, 1.34, FACE + .05, FACE + .39, "metal", "4c4744", .002))
            r.append(poutre("Planche en biais", (pied - .040, .30, FACE + .08), (pied - .040, .58, FACE + .37), .06, .016, "bois", "6b5a52", .003, varie=.3))
    return r


def dalle():
    """La dalle du balcon au-dessus des portes, avec ses supports."""
    v = volumes("Dalle au-dessus")[0]
    ds = sorted(local2(p) for p in v["contour"])
    t0, t1, d1 = ds[0][0], ds[-1][0], max(d for _, d in ds)
    r = [boite("Dalle", t0, t1, v["bas"], v["haut"], FACE - .02, d1, "peinture", "b9b3a4", .012, varie=.2),
         boite("Nez de la dalle", t0 - .02, t1 + .02, v["haut"] - .05, v["haut"] + .03, d1 - .10, d1 + .02, "peinture", "8f8a80", .010, varie=.3)]
    for t in (t0 + .12, (t0 + t1) / 2, t1 - .12):
        prof = [(FACE - .01, v["bas"] + .01), (d1 - .10, v["bas"] + .01), (d1 - .14, v["bas"] - .05), (FACE + .05, v["bas"] - .20), (FACE - .01, v["bas"] - .20)]
        n = len(prof)
        o = objet("Support", [place((x, h, d)) for x in (t - .07, t + .07) for d, h in prof],
                  [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], "peinture", 30)
        r.append(finir(o, "c4bca8"))
    return r


def bancs():
    r = []
    for v in volumes("Banquette"):
        c, h = v["contour"], v["haut"]
        r.append(bloc("Banc", c, 0, h - .012, "beton", CIMENT_SOMBRE if "passage" not in v["nom"] else "8a7168", .012, varie=.35))
        r.append(bloc("Dessus du banc", retrecir(c, .006), h - .02, h, "carreaux_bleus", "ffffff", .004))
    v = volumes("Marche des portes")[0]
    r.append(bloc("Marche", v["contour"], 0, v["haut"] - .012, "beton", "6d6a66", .010, varie=.3))
    r.append(bloc("Dessus de la marche", retrecir(v["contour"], .006), v["haut"] - .02, v["haut"], "carreaux_blancs", "3a4046", .004))
    bout = volumes("Banquette du passage")[0]["contour"]      # carreaux blancs au bout du banc, près des portes
    (t0, d0), (t1, d1) = local2(bout[3]), local2(bout[0])
    t = max(t0, t1) + .004
    for i in range(3):
        g, k = d0 + .02 + (d1 - d0 - .04) * i / 3, (d1 - d0 - .04) / 3
        r.append(boite("Carreau blanc", t - .012, t + .012, .21, .385, g + .004, g + k - .004, "uni", "c9d2d6", .003))
    return r


def tuyaux():
    x, y = [sum(p[i] for p in volumes("Tuyau de descente")[2]["contour"]) / 4 for i in (0, 1)]
    t = local2((x, y))[0]
    d = FACE + .065
    r = [tuyau("Descente", [(t, 5.6, d), (t, 1.36, d)], .055, "metal", "8d949b", 12), tuyau("Manchon", [(t, 1.46, d), (t, 1.30, d)], .064, "metal", "7f868d", 12),
         tuyau("Bas de la descente", [(t, 1.36, d), (t + .03, 1.18, d + .01), (t + .42, .41, d + .08)], .056, "uni", "2f2928", 12)]
    for k, (e, haut) in enumerate(((-.26, 5.6), (-.33, 2.5), (-.40, 1.5))):
        r.append(tuyau("Tuyau fin", [(t + e, haut, FACE + .035), (t + e, .39, FACE + .035)], .034 if k == 0 else .016, "uni", "3c3534" if k else "4a4747", 8))
    r.append(tuyau("Coude", [(t + .55, 1.40, FACE + .02), (t + .55, 1.22, FACE + .02), (t + .20, 1.22, FACE + .02)], .014, "metal", "8c7f73", 6))
    return r


def etapes_portes():
    return _liste([
        (sur_a, "Le mur de la grande maison", "Une grille avec de vrais trous pour les portes et les volets.", mur_a, (LONG_A / 2, 1.8, 0), 9.0),
        (sur_a, "Les volets", "Le premier est ouvert, l'autre est fermé, comme dans ta vidéo.", volets_a, (3.1, 1.6, .2), 4.0),
        (sur_a, "Les portes", "Elles sont ouvertes. La peinture blanche s'écaille sur la deuxième.", portes_a, (8.8, 1.3, .3), 5.0),
        (sur_a, "La dalle", "Le dessous du balcon, avec ses supports.", dalle, (8.0, 2.4, .4), 5.5),
        (sur_a, "Les bancs carrelés", "Des morceaux de carreaux bleus, et une marche sombre devant les portes.", bancs, (6.0, .4, .4), 7.0),
        (sur_a, "Les tuyaux", "La descente du toit, qui part en biais vers le banc.", tuyaux, (4.6, 1.3, .2), 3.5),
    ])


# --- Le muret, l'abri, la table, le linge ------------------------------------------------------------------------
def murets():
    r = []
    for m in MURETS:
        a, b = Vector(m["b"]), Vector(m["a"])                 # retourné : on le regarde depuis le passage
        f.repere(a, b)
        long, h = (b - a).length, m["hauteur"]
        o = mur_perce("Muret", [], 0.0, long, h, .16, ("5a3a33", MUR_ROUGE), .32, (True, True))
        r += o
        dos = objet("Dos du muret", [place(p) for p in ((0, 0, -FACE), (long, 0, -FACE), (long, h, -FACE), (0, h, -FACE))], [(0, 1, 2, 3)], "peinture")
        r.append(finir(dos, "6b2f29"))
        r += eclats(int(long * 3), .1, long - .1, h, int(long * 10), couleurs=("b7a99c", "a58c80", "4d2a26"))
    for v in volumes("Pilastre du muret"):
        r.append(bloc("Pilastre", v["contour"], 0, v["haut"], "peinture", MUR_ROUGE_VIF, .010, varie=.15))
    for v in volumes("Dessus du muret"):
        c = [Vector(p) for p in v["contour"]]
        r.append(chaperon("Dessus du muret", (c[0] + c[3]) / 2, (c[1] + c[2]) / 2, v["bas"], v["haut"], (c[0] - c[3]).length))
    return r


def abri():
    r = []
    for v in volumes("Abri, pilier"):
        haut = "haut" in v["nom"]
        r.append(bloc("Pilier", v["contour"], v["bas"], v["haut"] + (.12 if haut else 0), "peinture", BLANC_SALE if haut else MUR_ROUGE_VIF, .012, varie=.10))
    for v in volumes("Abri, muret"):
        r.append(bloc("Muret du fond", v["contour"], 0, v["haut"], "peinture", MUR_ROUGE, .010, varie=.15))
    v = volumes("Abri, dessus")[0]
    c = [Vector(p) for p in v["contour"]]
    r.append(chaperon("Dessus clair", (c[0] + c[3]) / 2, (c[1] + c[2]) / 2, v["bas"], v["haut"], (c[0] - c[3]).length))
    v = volumes("Abri, banc")[0]
    r.append(bloc("Dessus du banc", v["contour"], v["bas"], v["haut"], "beton", "4c4540", .012, varie=.3))
    (t0, d0), (t1, _) = local2(v["contour"][1]), local2(v["contour"][0])
    r.append(boite("Bord rouge du banc", t0, t1, v["bas"] - .02, v["haut"] - .004, d0 - .01, d0 + .022, "peinture", "8a5449", .006, varie=.15))
    for v in volumes("Abri, pied"):
        r.append(bloc("Pied du banc", v["contour"], 0, v["haut"], "peinture", "8a5449", .010, varie=.15))
    return r


def charpente():
    """Le toit de l'abri : tôle ondulée, planches rouges autour, poutres dessous."""
    p = next(t["points"] for t in LIEU["toits"] if t["nom"] == "Toit de l'abri")
    a, b, c, d = [Vector((*local2(q[:2]), q[2])) for q in p]                    # (t, d, h) : devant a-b, derrière c-d
    a, b, c, d = [Vector((q.x, q.z, q.y)) for q in (a, b, c, d)]                # (t, h, d)
    n = round((b - a).length / .076) * 4
    pts = []
    for i in range(n + 1):
        v = Vector((0, .010 * math.cos(math.pi / 2 * i), 0))
        pts += [place(a.lerp(b, i / n) + v), place(d.lerp(c, i / n) + v)]
    r = []
    for dessus in (True, False):                              # rouge dessus, gris dessous
        o = objet("Tole", pts if dessus else [(x, h - .004, z) for x, h, z in pts], [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n)], "tole_unie", 60)
        if (sum((q.normal * q.area for q in o.data.polygons), Vector()).z > 0) != dessus:
            o.data.flip_normals()
        r.append(finir(o, "8f5650" if dessus else "a9aaa6", .22))
    bas = Vector((0, -.085, 0))
    for q0, q1, dd in ((a, b, .015), (d, c, -.015)):
        r.append(poutre("Planche rouge", q0 + bas + Vector((0, 0, dd)), q1 + bas + Vector((0, 0, dd)), .17, .026, "bois", "6d3936", .004, varie=.15, couche=True))
    for q0, q1, s in ((a, d, 1), (b, c, -1)):
        r.append(poutre("Planche de côté", q0 + bas + Vector((.013 * s, 0, 0)), q1 + bas + Vector((.013 * s, 0, 0)), .17, .026, "bois", "6d3936", .004, varie=.15, couche=True))
    for k in (.12, .38, .62, .88):                            # chevrons, puis pannes
        r.append(poutre("Chevron", a.lerp(b, k) + Vector((0, -.055, -.03)), d.lerp(c, k) + Vector((0, -.055, .03)), .07, .05, "bois", "5b4a40", .004, varie=.3, couche=True))
    for k in (.25, .78):
        r.append(poutre("Panne", a.lerp(d, k) + Vector((-.05, -.125, 0)), b.lerp(c, k) + Vector((.05, -.125, 0)), .07, .06, "bois", "4f4038", .004, varie=.3, couche=True))
    fond = volumes("Abri, muret")[0]["contour"]
    for x, y in (fond[0], fond[1]):                           # poteaux en bois derrière, avec leur jambe en biais
        t, e = local2((x, y))
        s = 1 if t < (a.x + b.x) / 2 else -1
        t += .10 * s
        r.append(poutre("Poteau en bois", (t, .95, e - .07), (t, 1.76, e - .07), .08, .08, "bois", "57473e", .005, (1, 0, 0), varie=.3))
        r.append(poutre("Jambe de force", (t, 1.12, e - .07), (t + .50 * s, 1.72, e - .07), .06, .05, "bois", "4f4038", .004, (0, 0, 1), varie=.3))
    return r


def table():
    v = volumes("Table, plateau")[0]
    c = [Vector(p) for p in v["contour"]]
    r = [bloc("Plateau", v["contour"], v["bas"], v["haut"], "beton", "b9b5a8", .014, varie=.4)]
    for i, v in enumerate(volumes("Table, pied")):
        r.append(bloc("Pied de table", v["contour"], 0, v["haut"], "beton" if i else "peinture", CIMENT if i else "7d3b32", .010, varie=.3))
    m = (c[0] + c[1] + c[2] + c[3]) / 4
    fond = [c[3].lerp(m, .12), c[2].lerp(m, .12), c[2].lerp(m, .30), c[3].lerp(m, .30)]
    r.append(bloc("Fond de la table", fond, 0, v["bas"] - .01 if v["bas"] else .62, "beton", "5d544c", .006, varie=.4))
    return r


def linge():
    r = []
    for v in volumes("Poteau à linge"):
        r.append(bloc("Poteau à linge", v["contour"], 0, v["haut"], "beton", "b3b0a8", .012, varie=.5))
    for v in volumes("Barre à linge"):
        r.append(bloc("Barre", v["contour"], v["bas"], v["haut"], "metal", "33302f", .004))
    bouts = [[Vector(p) for p in v["contour"]] for v in volumes("Barre à linge")]
    (a0, a1), (b0, b1) = [((c[0] + c[3]) / 2, (c[1] + c[2]) / 2) for c in bouts]
    for i in range(7):
        k = .10 + .80 * i / 6
        p, q = a0.lerp(a1, k), b0.lerp(b1, k)
        pts = [(p.lerp(q, u).x, 1.79 - .05 * 4 * u * (1 - u), -p.lerp(q, u).y) for u in (0, .17, .33, .5, .67, .83, 1)]
        r.append(finir(formes.tube("Fil à linge", pts, .0035, "uni", 5), "b9bd86" if i % 2 else "c8c8c0"))
    return r


# --- Le mur du fond ------------------------------------------------------------------------------------------------
def fond():
    long, h = math.dist(FOND["a"], FOND["b"]), FOND["hauteur"]
    o = FOND["ouvertures"][0]
    a, b, e = o["debut"], o["debut"] + o["largeur"], o["haut"]
    r = mur_perce("Mur du fond", [(a, b, 0.0, e)], 0.0, long, h, .10, ("8f8b84", "d6d4ce"), .26, (True, True))
    dessus = [Vector(FOND["a"]), Vector(FOND["b"])]
    r.append(chaperon("Haut du mur", *dessus, h - .02, h + .05, .26))
    rouge = volumes("Bas rouge")[0]
    ts = sorted(local2(p)[0] for p in rouge["contour"])
    r.append(boite("Bas rouge", ts[0], ts[-1], 0, rouge["haut"], FACE - .01, FACE + .012, "peinture", MUR_ROUGE_VIF, .006, varie=.12))
    for x0, x1, y1 in ((a - .13, a, e * .62), (a - .05, a, e + .03), (b, b + .05, e + .03)):         # ciment frais autour de la porte
        r.append(boite("Ciment", x0, x1, 0, y1, FACE - .01, FACE + .010, "beton", "c9c7c1", .008, varie=.25))
    nb = 5
    for i in range(nb):                                       # porte en planches presque noires
        p = (b - a - .06) / nb
        r.append(boite("Planche", a + .03 + p * i + .002, a + .03 + p * (i + 1) - .002, .05, e - .03, .02, .05, "bois", ("37302f", "302a2a", "3d3533")[i % 3], .004, varie=.3))
    r.append(boite("Fond de la porte", a + .02, b - .02, .04, e - .02, .0, .022, "uni", "15110f", 0))
    for y in (.35, 1.05, 1.55):
        r.append(boite("Gond", b - .06, b + .01, y, y + .05, .05, .064, "metal", "6d4a3a", .002))
    r.append(boite("Seuil", a - .25, b + .30, 0, .045, FACE - .02, FACE + .28, "beton", CIMENT, .010, varie=.3))
    return r


def auvent_fond():
    p = next(t["points"] for t in LIEU["toits"] if t["nom"] == "Auvent du fond")
    q = [Vector((local2(x[:2])[0], x[2], local2(x[:2])[1])) for x in p]
    haut0, haut1, bas1, bas0 = q
    n, pts = round((haut1 - haut0).length / .076) * 4, []
    for i in range(n + 1):
        v = Vector((0, .010 * math.cos(math.pi / 2 * i), 0))
        pts += [place(haut0.lerp(haut1, i / n) + v), place(bas0.lerp(bas1, i / n) + v)]
    o = objet("Tole", pts, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n)], "tole_unie", 60)
    if sum((x.normal * x.area for x in o.data.polygons), Vector()).z < 0:
        o.data.flip_normals()
    modifier(o, "SOLIDIFY", thickness=.004, offset=0)
    r = [finir(o, "c9c2bf", .25)]
    bas = Vector((0, -.05, -.02))
    r.append(poutre("Planche", bas0 + bas, bas1 + bas, .09, .024, "bois", "5f2e2d", .004, varie=.2, couche=True))
    for x, y in ((haut0, bas0), (haut1, bas1)):
        r.append(poutre("Côté", x + Vector((0, -.05, 0)), y + Vector((0, -.05, -.02)), .09, .024, "bois", "5f2e2d", .004, varie=.2, couche=True))
    return r


def petite_porte():
    """Le petit pilier et la porte basse, entre le mur du fond et la maison."""
    v = volumes("Pilier gris")[0]
    r = [bloc("Pilier du fond", v["contour"], 0, v["haut"], "peinture", "c5c3bc", .012, varie=.25),
         bloc("Chapeau du pilier", retrecir(v["contour"], -.03), v["haut"], v["haut"] + .05, "beton", "d4d2cc", .015, varie=.2)]
    m = next(m for m in LIEU["murs"] if m["nom"] == "Deuxième porte du fond")
    f.repere(m["a"], m["b"])
    long, h, nb = math.dist(m["a"], m["b"]), m["hauteur"], 9
    for s in (-1, 1):
        for i in range(nb):
            p = long / nb
            r.append(boite("Planche", p * i + .002, p * (i + 1) - .002, .04, h, .012 * s - .010, .012 * s + .010, "bois", ("4a3a34", "42332e", "53423b")[i % 3], .003, varie=.3))
        for y in (.20, .95):
            r.append(boite("Barre", .02, long - .02, y, y + .08, .034 * s - .012, .034 * s + .012, "bois", "4d3d36", .004, varie=.3, couche=True))
    return r


def etapes_passage():
    return _liste([
        (en_face, "Le muret rouge", "Le mur rouge, ses pilastres, et le dessus en béton abîmé.", murets, (LONG_A - 5.0, .8, -2.2), 9.0),
        (sur_abri, "L'abri", "Deux piliers blancs et rouges, un banc et un petit mur derrière.", abri, (1.5, 1.0, -.6), 5.5),
        (sur_abri, "Le toit de l'abri", "La tôle, les planches rouges, et les poutres en bois dessous.", charpente, (1.5, 1.7, -.6), 5.0),
        (en_face, "La table", "Un gros plateau en béton sur deux pieds.", table, (LONG_A - 11.8, .5, -2.6), 4.0),
        (en_face, "Les poteaux à linge", "Quatre poteaux en béton, deux barres et sept fils.", linge, (LONG_A - 15.0, 1.2, -2.0), 8.0),
        (sur_fond, "Le mur du fond", "Un mur blanc usé et une porte en planches presque noires.", fond, (1.1, 1.3, 0), 5.0),
        (sur_fond, "Le petit toit du fond", "Une petite tôle claire au-dessus de la porte.", auvent_fond, (.9, 1.8, .2), 3.5),
        (sur_fond, "La porte basse", "Elle ferme l'espace entre le mur et la maison.", petite_porte, (1.6, .8, .5), 4.0),
    ])


_murs = []


def _liste(liste):
    global _murs
    _murs = [q[0] for q in liste]

    def avec(mur, faire):
        def g():
            mur()
            pieces = faire()
            mur()                                             # certaines pièces changent de mur : on revient, pour la vue
            return pieces
        return g
    return [(titre, texte, avec(mur, faire), point, distance) for mur, titre, texte, faire, point, distance in liste]


def choisir_mur(i):
    _murs[i]()


if __name__ == "__main__":
    if "passage" not in sys.argv:
        f.fabriquer("maison_a_passage", etapes_portes())
    if "portes" not in sys.argv:
        f.fabriquer("passage", etapes_passage())
