"""Construit la grande maison (maison A) côté cour : le mur avec sa porte, le porche, la balustrade, le balcon et l'étage.

    blender --background --factory-startup --python-exit-code 1 --python outils/blender/creer_maison_a.py

Presque tout vient de pieces.py. Places et tailles : jeu/donnees/lieu.json. Détails : vidéo du 29 décembre 2026
(aller 052 à 086, retour 002 à 048). Estimé, car à peine visible : la fenêtre de l'étage, le bord du toit, l'arrière.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import creer_facade as f
from creer_facade import BRUN, CREME, FACE, LIEU, boite
from creer_pignon import parabole
from pieces import (battant, bloc, boule, cadre, carreaux, descente, eclats, elargir, fenetre_a_grille, garde_corps, mur_perce,
                    ouvert, sur_face, vers_local)

BLANC, NOIR_PEINT, CITRON, MENTHE = "dedcd6", "2c2829", "a3cc58", "96cfae"
BOIS_FONCE = {"cadre": "4b3835", "plein": "594340", "dos": "35231f"}
COUR = next(m for m in LIEU["murs"] if m["nom"] == "Maison A, côté cour")
PORCHE = next(m for m in LIEU["murs"] if m["nom"] == "Maison A, sous le porche")
LONG_C, LONG_P = math.dist(COUR["a"], COUR["b"]), math.dist(PORCHE["a"], PORCHE["b"])
HAUT, DALLE = COUR["hauteur"], PORCHE["hauteur"]
LIMITE = COUR["bas"]["hauteur"]


def volumes(nom):
    return [v for v in LIEU["volumes"] if v["nom"].startswith(nom)]


def trous(mur, genre):
    return [(o["debut"], o["debut"] + o["largeur"], o["bas"], o["haut"]) for o in mur["ouvertures"] if o["type"] == genre]


def sur_cour():
    f.repere(COUR["a"], COUR["b"])


def sur_porche():
    f.repere(PORCHE["a"], PORCHE["b"])


def sur_balustrade():
    c = volumes("Balustrade, bas")[0]["contour"]
    f.repere(c[3], c[2])


def sur_balcon():
    c = volumes("Balcon de la maison A")[0]["contour"]
    f.repere(c[0], c[1])


def mur_cour():
    porte = trous(COUR, "porte")
    a, b, c, e = porte[0]
    r = mur_perce("Mur côté cour", porte, 0.0, LONG_C, HAUT, LIMITE, (BRUN, CREME), .55, (True, True))
    for t0, t1, haut in ((a - .60, a - .02, HAUT), (LONG_C - .50, LONG_C + .012, DALLE)):       # bandes blanches, un peu en relief
        r.append(boite("Bande blanche", t0, t1, LIMITE, haut, FACE - .02, FACE + .022, "peinture", BLANC, .008))
        r.append(boite("Bande brune", t0, t1, 0, LIMITE, FACE - .02, FACE + .022, "peinture", BRUN, .008))
    r += cadre(a, b, c, e, "4b3835")
    r += ouvert(b - .02, b - a - .08, c + .02, e - .04, 2.2, panneaux=3, **BOIS_FONCE)            # grand ouverte, presque contre le mur
    for t0, t1, h in ((a - .05, b + .05, .045), (b + .05, LONG_C + .01, .085)):                   # bordure carrelée, comme la maison B
        r.append(boite("Bordure", t0, t1, 0, h - .006, FACE - .02, FACE + .27, "beton", "8b877c", .010))
        r.append(boite("Carrelage", t0 + .006, t1 - .006, h - .012, h, FACE - .02, FACE + .262, "carreaux_clairs", "ffffff", .003))
    for v in volumes("Tuyau de descente")[:2]:
        r += descente([sum(p[i] for p in v["contour"]) / 4 for i in (0, 1)], v["haut"] + .2)
    return r + eclats(28, .2, LONG_C - .6, LIMITE, 21, [(a - .7, LONG_C, 0, 0)])


def mur_porche():
    fenetres, portes, volets = trous(PORCHE, "fenetre"), trous(PORCHE, "porte"), trous(PORCHE, "volet")
    teinte = lambda t, h: BRUN if h < LIMITE else MENTHE if t < .38 else CITRON
    r = mur_perce("Mur du porche", fenetres + portes, 0.0, LONG_P, DALLE, LIMITE, teinte, .55, (True, False), lignes=(.38,))
    for q in fenetres:
        volet = next(((v[0] + .02, v[1]) for v in volets if abs(v[1] - q[0]) < .1), None)
        r += fenetre_a_grille(q, volet, **BOIS_FONCE)
    for a, b, c, e in portes:
        r += cadre(a, b, c, e, "4b3835") + battant(a + .05, b - .05, c + .01, e - .05, FACE - .03, 3, **BOIS_FONCE)
    return r + eclats(24, .3, LONG_P - 2, LIMITE, 22, portes)


def sol_et_piliers():
    r = []
    for nom, dessus in (("Porche, sol", "carreaux_clairs"), ("Bordure du porche", "carreaux_rouges")):
        v = volumes(nom)[0]
        r.append(bloc(nom, v["contour"], 0, v["haut"] - .010, "beton", "6b6560", .010, varie=.25))
        r.append(bloc("Carrelage", elargir(v["contour"], -.006), v["haut"] - .016, v["haut"], dessus, "ffffff", .003))
    for v in volumes("Pilier du porche"):
        r.append(bloc("Pilier", v["contour"], v["bas"], v["haut"] + .01, "peinture", BRUN if v["nom"].endswith("bas") else BLANC, .014, varie=.08))
    v = volumes("Bord blanc")[0]
    r.append(bloc("Dalle de l'étage", v["contour"], v["bas"], v["haut"], "peinture", BLANC, .012, varie=.10))
    for v in volumes("Pilier du porche"):                     # une poutre va de chaque pilier au mur
        if v["haut"] > 2:
            q = [vers_local(p) for p in v["contour"]]
            t, d = sum(x for x, _ in q) / 4, sum(y for _, y in q) / 4
            r.append(boite("Poutre", t - .10, t + .10, v["haut"] - .20, v["haut"] + .01, FACE - .02, d, "peinture", BLANC, .010))
    return r


def balustrade():
    lire = lambda nom: [sorted(vers_local(p)[0] for p in v["contour"]) for v in volumes(nom)]
    poteaux = [(q[0] + q[-1]) / 2 for q in lire("Balustrade, poteau")] + [.06]
    panneaux = [(v["nom"].split()[1], *(q[0], q[-1])) for v, q in zip(volumes("Panneau "), lire("Panneau "))]
    lattes = lire("Portillon")
    g, d = max(t for t in poteaux if t < lattes[0][0]) + .06, min(t for t in poteaux if t > lattes[-1][-1]) - .06
    bas, haut = volumes("Balustrade, bas")[0], volumes("Balustrade, dessus")[0]
    fin = max(poteaux) + .06
    r = garde_corps([(0, g), (d, fin)], (0, bas["haut"], haut["bas"], haut["haut"]), .17, panneaux, poteaux, BLANC)
    for x in lattes:                                          # portillon : lattes pointues et deux traverses
        t, l = (x[0] + x[-1]) / 2, .040
        r.append(boite("Latte", t - l, t + l, .16, .98, -.07, -.05, "bois", "e6e4de", .003, varie=.10))
        r.append(boite("Pointe", t - l * .5, t + l * .5, .975, 1.02, -.069, -.051, "bois", "e6e4de", .003))
    for h in (.32, .78):
        r.append(boite("Traverse", g + .01, d - .01, h, h + .06, -.10, -.07, "bois", "d8d6d0", .003, couche=True))
    for b in [b for b in LIEU["boules"] if b["nom"] in ("Boule du portillon", "Boule de la balustrade")]:
        r += boule(vers_local(b["centre"][:2])[0], haut["haut"], -.085, b["rayon"])
    return r


def balcon():
    v, haut = volumes("Balcon de la maison A")[0], volumes("Main courante du balcon A")[0]
    long = math.dist(*v["contour"][:2])
    hs = (v["bas"], v["haut"] - .03, haut["bas"], haut["haut"])

    def cote(long, genres):
        pas = (long - .12) / len(genres)
        poteaux = [.06 + pas * i for i in range(len(genres) + 1)]
        r = garde_corps([(0, long)], hs, .16, [(g, p + .06, p + pas - .06) for g, p in zip(genres, poteaux)], poteaux)
        return r + [boite("Rebord blanc", -.01, long + .01, hs[1] - .01, hs[1] + .035, -.15, .035, "peinture", BLANC, .008)]
    r = cote(long, ["claustra", "balustres", "balustres", "balustres", "claustra"])
    f.repere(v["contour"][1], volumes("Bord blanc")[0]["contour"][2])      # petit côté, vers le garage
    return r + cote(math.dist(f.A, f.B), ["claustra", "balustres"])


def etage():
    gros, fond = volumes("Étage au-dessus")[0], volumes("Étage en retrait")[0]
    p, q = gros["contour"], fond["contour"]
    creme = lambda t, h: CREME
    simple = lambda nom, a, b, bas, pas=.9: (sur_face(a, b), mur_perce(nom, [], 0.0, math.dist(a, b), HAUT, 0, creme, pas, bas=bas))[1]
    r = simple("Étage, côté cour", (p[3][0] + .05, p[3][1] - .02), p[0], DALLE)
    r += simple("Étage, côté balcon", p[1], p[2], DALLE)
    r += simple("Étage en retrait", q[0], q[1], DALLE)
    r += simple("Arrière", q[1], tuple(next(m for m in LIEU["murs"] if m["nom"] == "Maison A, côté passage")["a"]), 2.4, 3.0)
    sur_face(p[0], p[1])
    vide = (2.05, 2.80, 3.70, 4.85)
    r += mur_perce("Étage, devant", [vide], 0.0, math.dist(p[0], p[1]), HAUT, 0, creme, .55, bas=DALLE)
    r += carreaux(*vide, FACE - .03, 2, 3)
    r += battant(vide[0] - .42, vide[0] - .02, vide[2], vide[3], FACE + .03, 2, **BOIS_FONCE)
    return r + parabole((3.25, 4.15, .62), (-.25, .35, .90), (3.25, 3.70, FACE))


def bord_du_toit():
    p, q = volumes("Étage au-dessus")[0]["contour"], volumes("Étage en retrait")[0]["contour"]
    dehors = next(m for m in LIEU["murs"] if m["nom"] == "Maison A, côté passage")
    contour = [dehors["b"], p[0], p[1], q[0], q[1], dehors["a"]]
    return [bloc("Bord du toit", elargir(contour, .42), HAUT, HAUT + .13, "bois", "41332f", .010, varie=.2),
            bloc("Dessous du toit", elargir(contour, .36), HAUT - .02, HAUT + .02, "peinture", "b9ad97", 0, varie=.1)]


ETAPES = [
    (sur_cour, "Le mur côté cour", "Même méthode que les autres murs, avec la porte ouverte et les bandes blanches.", mur_cour, (LONG_C / 2, 2.0, 0), 9.0),
    (sur_porche, "Le mur du porche", "Vert citron. Les volets et les portes viennent de notre boîte de pièces.", mur_porche, (5.5, 1.4, 0), 9.0),
    (sur_porche, "Le sol et les piliers", "Carreaux cassés, trois piliers, et la dalle de l'étage.", sol_et_piliers, (5.0, 1.4, 1.5), 10.0),
    (sur_balcon, "Le balcon", "Des balustres ronds et des panneaux à jour.", balcon, (3.0, 2.9, 0), 8.0),
    (sur_porche, "L'étage", "Un mur crème, une fenêtre et la parabole déjà faite pour l'autre maison.", etage, (3.0, 3.8, 1.5), 11.0),
    (sur_porche, "Le bord du toit", "Presque invisible dans la vidéo, donc très simple.", bord_du_toit, (4.0, 4.5, 1.5), 13.0),
    (sur_balustrade, "La balustrade", "Les mêmes pièces que le balcon, avec un portillon et des boules.", balustrade, (2.9, .6, 0), 6.0),
]


def etapes():
    def avec(mur, faire):
        def g():
            mur()
            pieces = faire()
            mur()
            return pieces
        return g
    return [(titre, texte, avec(mur, faire), point, distance) for mur, titre, texte, faire, point, distance in ETAPES]


def choisir_mur(i):
    ETAPES[i][0]()


if __name__ == "__main__":
    f.fabriquer("maison_a", etapes())
