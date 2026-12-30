"""Construit la fin de la cour : garage, bac rose et portail (garage.glb), puis murs, muret et niches (murs_cour.glb).

    blender --background --factory-startup --python-exit-code 1 --python outils/blender/creer_garage.py [-- garage|murs]

Les pièces viennent de pieces.py. Places et tailles : jeu/donnees/lieu.json. Détails : vidéo du 29 décembre 2026
(aller 066 à 101, retour 002 à 032). Les objets qu'on peut déplacer (lit blanc, paniers, briques, pierres) ne sont pas faits.
"""
import math
import sys
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
import creer_facade as f
from creer_facade import FACE, LIEU, boite, finir, place, poutre, tuyau
from formes import objet
from pieces import (bloc, boule, descente, eclats, elargir, grille, mur_perce, planches, pointes, tole, vers_local, vers_nous)

ROSE, ROSE_CLAIR, VERT, BEIGE, BLANC = "b04a65", "bd5e78", "96cfae", "d8c59d", "dedcd6"
NOIR_FER, NOIR_CADRE, ORANGE, ROUGE_PILIER = "26272a", "1a1b1d", "b9814f", "7a3431"
murs = {m["nom"]: m for m in LIEU["murs"]}


def volumes(nom):
    return [v for v in LIEU["volumes"] if v["nom"].startswith(nom)]


def sur(nom):
    return lambda: f.repere(murs[nom]["a"], murs[nom]["b"])


def long(nom):
    return math.dist(murs[nom]["a"], murs[nom]["b"])


def sur_bac():
    c = volumes("Bac rose")[0]["contour"]
    f.repere(c[0], c[1])


# --- Le garage -----------------------------------------------------------------------------------------------------
G = murs["Garage"]
TROUS_G = [(o["debut"], o["debut"] + o["largeur"], o["bas"], o["haut"]) for o in G["ouvertures"]]


def mur_garage():
    r = mur_perce("Mur du garage", TROUS_G, 0.0, long("Garage"), G["hauteur"], G["bas"]["hauteur"], (ROSE, VERT), .50, (True, True))
    v = volumes("Dessus du garage")[0]
    r.append(bloc("Dessus du garage", v["contour"], v["bas"] - .01, v["haut"], "peinture", BLANC, .012, varie=.12))
    v = volumes("Garage, côté")[0]
    r.append(bloc("Côté, bas", v["contour"], 0, G["bas"]["hauteur"], "peinture", ROSE, .010))
    r.append(bloc("Côté, haut", v["contour"], G["bas"]["hauteur"], v["haut"], "peinture", VERT, .010))
    return r


def porte_pleine():
    """La porte de gauche : trois grandes tôles noires, une planche de bois au-dessus."""
    a, b, _, e = TROUS_G[0]
    r, x = [], [a + .01, a + (b - a) * .345, a + (b - a) * .69, b - .01]
    for i in range(3):
        r.append(boite("Tole noire", x[i] + .004, x[i + 1] - .004, .02, e - .05, -.02, .02 + .006 * (i % 2), "metal", NOIR_FER, .004, varie=.25))
    r.append(boite("Planche du haut", a, b, e - .045, e - .005, -.02, .05, "bois", ORANGE, .004, varie=.3, couche=True))
    for t in x[1:3]:
        for h in (.95, 1.55):
            r.append(boite("Charniere", t - .035, t + .035, h, h + .13, .024, .036, "metal", "3a3b3e", .003))
    return r + [boite("Rayure", t, t + .008, h, h + .06, .028, .030, "uni", "a9a9a5", 0) for t, h in ((a + .9, .62), (a + 1.32, .45), (a + 1.9, .97))]


def porte_grille():
    """La porte de droite : deux battants, tôles en bas, grille à étoiles sur un cadre orange en haut."""
    a, b, _, e = TROUS_G[1]
    m, h = (a + b) / 2, e - .56
    r = []
    for g, d in ((a + .01, m - .006), (m + .006, b - .01)):
        r.append(boite("Tole noire", g, d, .03, h, -.015, .010, "metal", NOIR_FER, 0, varie=.35))
        for t in (g, (g + d) / 2 - .02, d - .04):
            r.append(boite("Cadre en fer", t, t + .04, .03, e - .02 if t != (g + d) / 2 - .02 else h, .008, .032, "metal", NOIR_CADRE, .003))
        for y in (.03, .93, h - .04, e - .06):
            r.append(boite("Cadre en fer", g, d, y, y + .04, .006, .030, "metal", NOIR_CADRE, .003))
        r.append(boite("Tole claire", g + .03, d - .03, h, e - .04, -.05, -.04, "tole_unie", "9aa0a2", 0))
        for q in ((g + .04, d - .04, h, h + .07), (g + .04, d - .04, e - .11, e - .05), (g + .04, g + .11, h, e - .05), (d - .11, d - .04, h, e - .05),
                  ((g + d) / 2 - .035, (g + d) / 2 + .035, h, e - .05)):
            r.append(boite("Cadre orange", *q, -.038, -.012, "bois", ORANGE, .003, varie=.3, couche=q[1] - q[0] > .2))
        r += grille(g + .04, d - .04, h, e - .05, .012, .20, NOIR_CADRE, .014)
        for i in range(4):                                    # étoiles soudées sur la grille
            c, y = g + .04 + (d - g - .08) * (i + .5) / 4, (h + e) / 2 - .02 + .07 * (-1) ** i
            for k in range(3):
                w = Vector((math.cos(k * 1.047 + .3), math.sin(k * 1.047 + .3), 0)) * .055
                r.append(poutre("Etoile", Vector((c, y, .024)) - w, Vector((c, y, .024)) + w, .012, .008, "metal", NOIR_CADRE, 0, (0, 0, 1)))
    r.append(boite("Verrou", m - .07, m + .07, .96, 1.02, .030, .045, "metal", "5a3a30", .003))
    return r


def bac():
    """Le bac rose en escalier, ses tuyaux verts et leur petit mur."""
    v = volumes("Bac rose")[0]
    l, h = math.dist(*v["contour"][:2]), v["haut"]
    r = [bloc("Fond du bac", v["contour"], 0, .90, "peinture", ROSE, 0)]
    for t0, t1, d0, d1, haut, c in ((.50, l - .50, -.22, .010, .98, ROSE), (.50, l - .50, -.52, -.20, 1.14, ROSE_CLAIR), (.02, l - .02, -.95, -.50, h, ROSE_CLAIR),
                                    (0, .56, -.62, .035, h - .02, ROSE), (l - .52, l, -.62, .030, 1.16, ROSE)):
        r.append(boite("Bac", t0, t1, 0, haut, d0, d1, "peinture", c, .016, varie=.12))
    r.append(tuyau("Tuyau rose", [(.52, 1.07, -.10), (l - .50, 1.05, -.10)], .022, "peinture", ROSE_CLAIR, 8))
    for i, x in enumerate((.10, .27, .42)):                   # trois tuyaux : trou, coude, descente un peu penchée
        r.append(boite("Trou", x - .035, x + .035, 1.02, 1.13, .030, .037, "uni", "15110f", 0))
        r.append(tuyau("Tuyau vert", [(x, 1.06, .02), (x - .03, 1.06, .10), (x - .035, 1.02, .115), (x - .04, .80, .12)], .016, "metal", "8fb79a", 8))
        r.append(tuyau("Tuyau vert", [(x - .04, .82, .12), (x - .06 + .02 * i, 0, .16)], .020, "metal", "3f8f7c", 8))
    for h0, h1, t0, t1 in ((.66, .58, .00, .56), (.36, .33, .02, .32)):
        r.append(tuyau("Tuyau de travers", [(t0, h0, .150), (t1, h1, .150)], .013, "metal", "8fb79a", 8))
    return r


# --- Le portail ----------------------------------------------------------------------------------------------------
def piliers():
    r = []
    for v in volumes("Pilier gauche du portail") + volumes("Pilier droit du portail"):
        noir, rose = v["haut"] - v["bas"] < .06, v["bas"] == 0
        contour = elargir(v["contour"], .012 if noir else .035 if rose else 0)
        couleur = NOIR_FER if noir else ROSE if rose else ROUGE_PILIER if v["couleur"] == "#7a3431" else BLANC
        r.append(bloc("Pilier du portail", contour, v["bas"], v["haut"], "peinture", couleur, .003 if noir else .014, varie=.12))
    for b in LIEU["boules"]:
        if b["nom"] == "Boule du portail":
            t, d = vers_local(b["centre"][:2])
            r += boule(t, b["centre"][2] - b["rayon"], d, b["rayon"])
    v = volumes("Marches de la petite porte")[0]
    r.append(bloc("Marche", v["contour"], 0, v["haut"] - .008, "peinture", ROSE, .012))
    r.append(bloc("Dessus de la marche", elargir(v["contour"], -.01), v["haut"] - .015, v["haut"], "carreaux_blancs", "e6e0dc", .003))
    return r


def vantail(g, d, h):
    r = [boite("Tole noire", g, d, .04, h, -.010, .010, "metal", NOIR_FER, 0, varie=.25)]
    for t in (g, d - .045):
        r.append(boite("Cadre en fer", t, t + .045, .04, h, -.022, .024, "metal", NOIR_CADRE, .004))
    if d - g > 1.2:
        r.append(boite("Raidisseur", (g + d) / 2 - .015, (g + d) / 2 + .015, .04, h, .008, .020, "metal", NOIR_CADRE, .003))
    for y in (.04, h * .56, h - .045):
        r.append(boite("Cadre en fer", g, d, y, y + .045, -.020, .022, "metal", NOIR_CADRE, .004))
    return r


def portail():
    l, h = long("Portail"), murs["Portail"]["hauteur"]
    r = vantail(.02, l / 2 - .006, h) + vantail(l / 2 + .006, l - .02, h)
    r.append(boite("Couvre-joint", l / 2 - .03, l / 2 + .03, .04, h, -.034, -.012, "metal", NOIR_CADRE, .003))
    r += pointes(.05, l - .05, h, h + .20, 21, .13)
    arc = [(.05 + (l - .10) * k / 10, h + .13 + .13 * math.sin(math.pi * k / 10), 0) for k in range(11)]
    r.append(tuyau("Barre en arc", arc, .010, "metal", NOIR_CADRE, 5))
    r.append(boite("Cadenas", l / 2 - .03, l / 2 + .03, h * .60, h * .60 + .06, .024, .044, "metal", "9a9a94", .005))
    sur("Petite porte du portail")()
    l, h = long("Petite porte du portail"), murs["Petite porte du portail"]["hauteur"]
    r.append(boite("Montant", -.10, .12, .02, h, -.05, -.012, "metal", NOIR_CADRE, .003))      # ferme les vides de chaque côté
    r.append(boite("Montant", l - .14, l + .16, .02, h, -.05, -.012, "metal", NOIR_CADRE, .003))
    return r + vantail(.02, l - .02, h) + pointes(.04, l - .04, h, h + .16, 7)


# --- Les murs, le muret et les niches ------------------------------------------------------------------------------
def mur_beige():
    m = murs["Mur beige"]
    l, h, bas = long("Mur beige"), m["hauteur"], m["bas"]["hauteur"]
    r = mur_perce("Mur beige", [], 0.0, l, h, bas, (ROSE, BEIGE), .60, (True, True))
    r.append(boite("Pilier du coin", -.02, .34, bas, 2.72, FACE - .02, FACE + .13, "peinture", "decda6", .012))
    r.append(boite("Bas du pilier", -.02, .34, 0, bas, FACE - .02, FACE + .13, "peinture", ROSE, .012))
    v = volumes("Pilier du mur beige")[0]
    r.append(bloc("Pilier", v["contour"], v["bas"], v["haut"] + .04, "peinture", "decda6", .012))
    r.append(boite("Rebord rose", .34, l, 0, bas - .10, FACE - .02, FACE + .17, "peinture", ROSE_CLAIR, .014, varie=.12))
    r.append(boite("Retour du mur", -.02, .24, 0, h, -1.5, FACE - .03, "peinture", BEIGE, .012, varie=.12))      # estimé : épaisseur de la maison
    # bord du toit : tôle grise, bouts de bois et gouttière
    r.append(tole("Tole du bord", (-.12, h + .55, -1.6), (l + .05, h + .55, -1.6), (l + .05, h + .04, .42), (-.12, h + .04, .42), "8d9294", .25))
    for i in range(7):
        t = .15 + (l - .3) * i / 6
        r.append(poutre("Chevron", (t, h + .10, -.2), (t, h - .005, .38), .07, .05, "bois", "6b5b4e", .004, varie=.3))
    r.append(tuyau("Gouttiere", [(-.12, h - .02, .47), (l + .05, h - .05, .47)], .05, "metal", "8b9296", 10, demi=True))
    q = f.A + f.U * .48 + f.N * (FACE + .24)
    return r + descente((q.x, q.y), h - .04)


def muret():
    """Le muret rose arrondi : le coin tourne en douceur vers la petite porte."""
    c = [Vector(p) for p in volumes("Muret rose arrondi")[0]["contour"]]
    h = volumes("Muret rose arrondi")[0]["haut"]
    coin = c[1] + Vector((.16, -.06))
    arc = [c[0].lerp(coin, k).lerp(coin.lerp(c[2], k), k) for k in [i / 9 for i in range(10)]]
    contour = [tuple(p) for p in arc] + [tuple(c[3]), tuple(c[4]), (c[0].x + .05, c[0].y + .8)]
    return [bloc("Muret arrondi", contour, 0, h, "peinture", ROSE, .018, varie=.12)]


def mur_vert():
    m = murs["Mur d'enclos"]
    l, h, bas = long("Mur d'enclos"), m["hauteur"], m["bas"]["hauteur"]
    r = mur_perce("Mur d'enclos", [], 0.0, l, h, bas, (ROSE, VERT), .60, (True, True))
    v = volumes("Dessus du mur")[0]
    r.append(bloc("Dessus du mur", v["contour"], v["bas"] - .01, v["haut"], "peinture", "cfcfca", .012, varie=.2))
    for t0, t1, haut in ((.30, 3.75, .72), (3.70, 4.75, .46), (4.70, l, .40)):       # rebords roses en escalier
        r.append(boite("Rebord rose", t0, t1, 0, haut, FACE - .02, FACE + .13, "peinture", ROSE_CLAIR if haut > .7 else ROSE, .020, varie=.15))
    for t in (1.45, 4.62):
        r.append(boite("Pilier vert", t, t + .28, bas, h - .02, FACE - .02, FACE + .030, "peinture", VERT, .008))
        r.append(boite("Pilier rose", t, t + .28, 0, bas, FACE - .02, FACE + .030, "peinture", ROSE, .008))
    return r + eclats(12, .5, l - 1, bas * .6, 31)


def niches():
    gris = ("574b43", "4b413b", "63564b", "51463f")
    r = []
    for v, fin, rouge in zip(volumes("Niche à chien"), (1.04, 1.21), (("a34a5c", "92404f", "ab5566"), ("7e4540", "6d3b38", "8a4e48"))):
        so, se, ne, no = v["contour"]
        h = v["haut"]
        for a, b in ((se, ne), (ne, no), (no, so)):
            r += planches(a, b, .07, h, 4, gris)
        f.repere(so, se)                                      # le devant regarde au sud : pignon, porte blanche et deux trous
        l = math.dist(so, se)
        o = objet("Pignon", [place(p) for p in ((0, .05, 0), (l, .05, 0), (l, h, 0), (l / 2, fin, 0), (0, h, 0))], [(0, 1, 2, 3, 4)], "bois")
        vers_nous(o)
        r.append(finir(o, "3d332e", .3))
        for i in range(4):
            t, p = l / 2 - .22 + .11 * i, .11
            haut = h + (.10 if i in (1, 2) else -.02)
            r.append(boite("Planche blanche", t + .003, t + p - .003, .10, haut, 0, .016, "bois", ("d8d5cd", "cbc8bf")[i % 2], .004, varie=.2))
        for t in (l / 2 - .09, l / 2 + .09):
            q = objet("Trou", [place(p) for p in ((t - .035, h - .12, .018), (t, h - .16, .018), (t + .035, h - .12, .018), (t, h - .05, .018))], [(0, 1, 2, 3)], "uni")
            vers_nous(q)
            r.append(finir(q, "14100e"))
        prof = math.dist(se, ne)
        for s in (-1, 1):                                     # toit : cinq planches qui se recouvrent
            for i in range(5):
                k0, k1 = i / 5 * 1.12, (i + 1.25) / 5 * 1.12
                p0, p1 = [Vector((l / 2 + s * l / 2 * k, fin + .03 + (h - fin) * k + .012 * j, 0)) for j, k in ((0, k0), (1, k1))]
                m, axe = (p0 + p1) / 2, p1 - p0
                r.append(poutre("Planche du toit", m + Vector((0, 0, .08)), m + Vector((0, 0, -prof - .06)), axe.length, .018, "bois", rouge[i % 3], .003, axe, varie=.3))
    c = volumes("Enclos des niches")[0]
    so, se, ne, no = c["contour"]
    r += planches(se, ne, .06, c["haut"], 5, gris[::-1])
    for t in (.02, math.dist(se, ne) - .08):
        r.append(boite("Poteau", t, t + .06, 0, c["haut"] + .03, -.01, .03, "bois", "5d5047", .004, varie=.3))
    r.append(bloc("Dessus de l'enclos", c["contour"], c["haut"] - .03, c["haut"], "bois", "4f453e", .004, varie=.3))
    return r


ETAPES_GARAGE = [
    (sur("Garage"), "Le mur du garage", "Rose en bas, vert en haut, avec deux vrais trous pour les portes.", mur_garage, (3.1, 1.5, 0), 7.5),
    (sur("Garage"), "La porte de gauche", "Trois grandes tôles noires.", porte_pleine, (1.6, 1.2, 0), 4.5),
    (sur("Garage"), "La porte de droite", "Des tôles en bas, une grille à étoiles et du bois orange en haut.", porte_grille, (4.5, 1.3, 0), 4.5),
    (sur_bac, "Le bac rose", "Il monte en escalier. Les tuyaux verts sont au bout.", bac, (2.0, .8, 0), 6.0),
    (sur("Portail"), "Les piliers", "Rose, blanc, noir et rouge, avec une boule dessus.", piliers, (1.9, 1.5, 0), 7.0),
    (sur("Portail"), "Le portail", "Deux battants noirs et des pointes en fer de lance.", portail, (2.2, 1.2, 0), 6.5),
]
ETAPES_MURS = [
    (sur("Mur beige"), "Le mur beige", "Avec ses piliers, sa gouttière et le bord du toit.", mur_beige, (2.9, 1.9, 0), 8.5),
    (sur("Mur beige"), "Le muret arrondi", "Le coin tourne en douceur.", muret, (1.2, .6, .4), 5.0),
    (sur("Mur d'enclos"), "Le mur du fond", "Vert et rose, avec un rebord en escalier.", mur_vert, (3.4, 1.3, 0), 8.0),
    (sur("Mur beige"), "Les niches", "Des planches grises, une porte blanche et un toit rouge.", niches, (3.6, .5, .9), 5.0),
]


def _etapes(liste):
    global _liste
    _liste = liste

    def avec(mur, faire):
        def g():
            mur()
            pieces = faire()
            mur()
            return pieces
        return g
    return [(titre, texte, avec(mur, faire), point, distance) for mur, titre, texte, faire, point, distance in liste]


def etapes_garage():
    return _etapes(ETAPES_GARAGE)


def etapes_murs():
    return _etapes(ETAPES_MURS)


def choisir_mur(i):
    _liste[i][0]()


if __name__ == "__main__":
    if "murs" not in sys.argv:
        f.fabriquer("garage", etapes_garage())
    if "garage" not in sys.argv:
        f.fabriquer("murs_cour", etapes_murs())
