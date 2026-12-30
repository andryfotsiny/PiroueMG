"""Construit le long mur de la maison B (deux portes, deux fenêtres, petits toits), puis l'enregistre pour Godot.

    blender --background --factory-startup --python-exit-code 1 --python outils/blender/creer_facade.py
    Pour regarder la construction pièce par pièce : outils/blender/regarder.py

Place et longueur du mur : jeu/donnees/lieu.json. Détails : photos de Michel du 30 décembre 2026 et vidéo du 29 décembre.
Tailles de la porte 2 et de la fenêtre 2 : calculées sur une image de la vidéo prise presque de face.

Dans ce fichier, un point s'écrit (t, h, d) : distance le long du mur, hauteur, distance devant le milieu du mur.
"""
import json
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
import formes
from formes import biseau, bruit, joindre, lisser, matiere, modifier, objet, triangles

RACINE = Path(__file__).resolve().parents[2]
DOSSIER = RACINE / "jeu/monde/decor/lieu"
LIEU = json.loads((RACINE / "jeu/donnees/lieu.json").read_text(encoding="utf-8"))
MUR = next(m for m in LIEU["murs"] if m["nom"] == "Maison B, long mur")
A, B = Vector(MUR["a"]), Vector(MUR["b"])
U = (B - A).normalized()
N = Vector((U.y, -U.x))                  # vers la cour
LONG, HAUT = (B - A).length, MUR["hauteur"]
FACE = MUR["epaisseur"] / 2              # devant du mur
LIMITE = MUR["bas"]["hauteur"]           # changement de couleur

CREME, BRUN, VERT = "ecdcb2", "41322f", "96cfae"
BORDEAUX, BORDEAUX_FONCE, BOIS_GRIS = "7d4a4b", "56302f", "82705c"
BRUN_ROUGE, BANDE, HAUT_VERT, HAUT_BANDE = "4a322f", "e6e4de", 2.57, 2.69   # couleurs du pignon, de bas en haut
ROUGE_TOIT, NOIR, GRIS_BLANC = "965f59", "0e0c0b", "c6cacb"
PORTES = [(o["debut"], o["largeur"], o["haut"]) for o in MUR["ouvertures"] if o["type"] == "porte"]
FENETRES = [(o["debut"], o["largeur"], o["bas"], o["haut"]) for o in MUR["ouvertures"] if o["type"] == "fenetre"]
CADRE = 0.095                            # largeur du cadre brun des fenêtres


def repere(a, b):
    """Change de mur : les points (t, h, d) se comptent maintenant le long de ce mur."""
    global A, B, U, N
    A, B = Vector(a), Vector(b)
    U = (B - A).normalized()
    N = Vector((U.y, -U.x))


def couleur_pignon(h):
    return BRUN_ROUGE if h < LIMITE else VERT if h < HAUT_VERT else BANDE if h < HAUT_BANDE else CREME


def place(p):
    """(t, h, d) -> point de Godot."""
    t, h, d = p
    q = A + U * t + N * d
    return (q.x, h, -q.y)


def rgb(couleur):
    return [(c / 255) / 12.92 if c / 255 <= 0.04045 else ((c / 255 + 0.055) / 1.055) ** 2.4 for c in bytes.fromhex(couleur)]


def local(co):
    """Point de Blender -> (t, h, d)."""
    q = Vector((co.x, co.y)) - A
    return q.dot(U), co.z, q.dot(N)


def finir(o, couleur, varie=0.05, couche=False):
    """Couleur de chaque coin, et position dans la texture en mètres. `couleur` : un nom, ou une fonction (t, h, d) -> nom.
    `couche` : fibres du bois à l'horizontale."""
    mesh = o.data
    peinture = mesh.color_attributes.new("couleur", "FLOAT_COLOR", "CORNER")
    uv = mesh.uv_layers.new(name="metres")
    for f in mesh.polygons:
        n = f.normal
        nl = (abs(n.x * U.x + n.y * U.y), abs(n.z), abs(n.x * N.x + n.y * N.y))
        centre = local(f.center)
        for i in f.loop_indices:
            t, h, d = local(mesh.vertices[mesh.loops[i].vertex_index].co)
            c = rgb(couleur(centre, (t, h, d)) if callable(couleur) else couleur)
            k = 1 + varie * bruit((t, h, d), 0.35) + varie * 0.6 * bruit((t + 9, h, d), 0.08)
            peinture.data[i].color = (*(min(1, max(0, v * k)) for v in c), 1)
            p = (t, d) if nl[1] > 0.75 else (d, h) if nl[0] > nl[2] else (t, h)
            uv.data[i].uv = (p[1], p[0]) if couche else p
    mesh.color_attributes.active_color = peinture
    return o


def poutre(nom, p0, p1, large, epais, mat, couleur, bord=0.003, sens=None, **k):
    """Planche droite de p0 à p1. `sens` : direction de la largeur (t, h, d). L'épaisseur est perpendiculaire."""
    p0, p1 = Vector(p0), Vector(p1)
    axe = (p1 - p0).normalized()
    s = Vector(sens or (0, 1, 0))
    s = (s - axe * s.dot(axe)).normalized() * large / 2
    e = axe.cross(s).normalized() * epais / 2
    pts = [q + a * s + c * e for q in (p0, p1) for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    o = objet(nom, [place(q) for q in pts], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], mat)
    if bord:
        biseau(o, bord, 2)
    return finir(o, couleur, **k)


def boite(nom, t0, t1, h0, h1, d0, d1, mat, couleur, bord=0.004, **k):
    m = (d0 + d1) / 2
    return poutre(nom, ((t0 + t1) / 2, h0, m), ((t0 + t1) / 2, h1, m), t1 - t0, d1 - d0, mat, couleur, bord, (1, 0, 0), **k)


def tuyau(nom, chemin, rayon, mat, couleur, cotes=8, demi=False):
    """Tuyau ou fil. `demi` : gouttière ouverte vers le haut."""
    o = formes.tube(nom, [place(p) for p in chemin], rayon, mat, cotes)
    if demi:
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(o.data)
        milieu = sum(p[1] for p in chemin) / len(chemin)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().z > milieu + rayon * 0.2], context="FACES")
        bm.to_mesh(o.data)
        bm.free()
        modifier(o, "SOLIDIFY", thickness=0.004, offset=0)
        lisser(o, 50)
    return finir(o, couleur)


# --- Le mur ------------------------------------------------------------------------------------------------
def trous():
    r = [(t, t + l, 0.0, h) for t, l, h in PORTES]
    return r + [(t + CADRE, t + l - CADRE, b + CADRE, h - CADRE) for t, l, b, h in FENETRES]


def decoupe(bornes, debut, fin, pas):
    """Lignes de la grille : les bords des trous, et entre eux un pas régulier."""
    fixes = sorted({debut, fin, *(v for v in bornes if debut < v < fin)})
    lignes = []
    for a, b in zip(fixes, fixes[1:]):
        n = max(1, round((b - a) / pas))
        lignes += [a + (b - a) * i / n for i in range(n)]
    return lignes + [fin]


def crepi():
    """Le mur en crépi : un peu bosselé, coin arrondi, avec un vrai creux à chaque porte et fenêtre."""
    vides = trous()
    rayon = 0.03
    coin = [(-FACE, 0.0), (-FACE, FACE - rayon)] + [(-FACE + rayon - rayon * math.cos(a), FACE - rayon + rayon * math.sin(a))
                                                    for a in (math.pi / 6, math.pi / 3, math.pi / 2)]
    ts = [(t, FACE) for t in decoupe([v for q in vides for v in q[:2]], coin[-1][0], LONG + 0.02, 0.16)]
    colonnes = coin[:-1] + ts + [(LONG + 0.02, 0.0)]
    hs = decoupe([LIMITE, HAUT_VERT, HAUT_BANDE] + [v for q in vides for v in q[2:]], 0.0, HAUT, 0.16)
    n = len(hs)
    bords = {v for q in vides for v in q}

    def point(t, d, h):
        libre = 0 < t < LONG and t not in bords and h not in bords and 0 < h < HAUT
        if h == LIMITE and libre:
            h += 0.006 * bruit((t, 5, 0), 0.12)              # trait de peinture fait à la main
        if d == FACE and libre:
            d += 0.004 * bruit((t, h, 0), 0.5) + 0.0015 * bruit((t, h, 3), 0.15)
        return place((t, h, d))
    points = [point(t, d, h) for t, d in colonnes for h in hs]
    faces = []
    for i in range(len(colonnes) - 1):
        for j in range(n - 1):
            tm, hm = (colonnes[i][0] + colonnes[i + 1][0]) / 2, (hs[j] + hs[j + 1]) / 2
            if any(a < tm < b and c < hm < e for a, b, c, e in vides):
                continue
            faces.append((i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1))
    o = objet("Mur", points, faces, "peinture", 60)
    # la grille est ouverte : on la tourne vers la cour
    if sum((f.normal * f.area for f in o.data.polygons), Vector()).dot(Vector((N.x, N.y, 0))) < 0:
        o.data.flip_normals()

    def couleur(centre, p):
        if centre[0] < -FACE + 0.004:
            return couleur_pignon(centre[1])
        return BRUN if centre[1] < LIMITE else CREME
    finir(o, couleur, 0.07)
    creux = []
    for a, b, c, e in vides:                                  # tableaux : les côtés du trou
        for nom, q in (("g", [(a, c), (a, e)]), ("d", [(b, e), (b, c)]), ("h", [(a, e), (b, e)]), ("b", [(b, c), (a, c)])):
            if nom == "b" and c == 0:
                continue
            (t0, h0), (t1, h1) = q
            creux.append(finir(objet("Creux", [place(p) for p in ((t0, h0, FACE), (t1, h1, FACE), (t1, h1, -0.02), (t0, h0, -0.02))],
                                     [(0, 1, 2, 3)], "peinture"), CREME if h0 > LIMITE and h1 > LIMITE else BRUN))
        creux.append(boite("Fond sombre", a - 0.02, b + 0.02, c, e + 0.02, -0.05, -0.02, "uni", NOIR, 0))
    return [o] + creux


def fissures():
    """Fines fissures du crépi et petits éclats clairs dans le bas brun."""
    r = random.Random(7)
    objets = []
    for t, h, fin, derive in ((6.62, 3.60, 2.80, 0.05), (7.62, 2.35, 1.72, 0.04), (7.94, 2.20, 1.62, -0.05), (6.30, 2.30, 1.95, 0.02),
                              (3.60, 3.5, 2.9, 0.06), (1.62, 2.3, 1.9, -0.03)):
        ligne, x = [], t
        k = max(4, round((h - fin) / 0.05))
        for i in range(k + 1):
            x += r.uniform(-0.014, 0.014) + derive / k
            ligne.append((x, h + (fin - h) * i / k, 0.0009 * (1 - abs(2 * i / k - 1)) + 0.0004))
        pts = [place((x - e, y, FACE + 0.0075)) for x, y, e in ligne] + [place((x + e, y, FACE + 0.0075)) for x, y, e in ligne]
        n = len(ligne)
        objets.append(finir(objet("Fissure", pts, [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)], "uni"), "a08d69"))
    for _ in range(70):
        t, h = r.uniform(0.1, LONG - 0.1), LIMITE * r.random() ** 1.3
        if any(a - 0.12 < t < b + 0.12 for a, b, *_ in trous()[:2]):
            continue
        taille = r.uniform(0.004, 0.012) if r.random() < 0.8 else r.uniform(0.018, 0.034)
        k = 7
        pts = [place((t + taille * r.uniform(0.5, 1.2) * math.cos(i * 6.283 / k), h + taille * r.uniform(0.4, 1.0) * math.sin(i * 6.283 / k), FACE + 0.0075))
               for i in range(k)]
        objets.append(finir(objet("Eclat", pts, [tuple(range(k))], "uni"), r.choice(("cdbfa6", "b9a88f", "9d8878"))))
    return objets


# --- Les portes --------------------------------------------------------------------------------------------
def panneau(t0, t1, h0, h1, d, relief, mat, couleur):
    """Panneau de porte : plat au milieu, en pente sur les bords."""
    b1, b2 = 0.010, 0.026
    anneaux = [(b1, d), (b1 + 0.005, d + relief * 0.60), (b2, d + relief), ]
    pts, faces = [], []
    for bord, p in anneaux:
        pts += [place(q) for q in ((t0 + bord, h0 + bord, p), (t1 - bord, h0 + bord, p), (t1 - bord, h1 - bord, p), (t0 + bord, h1 - bord, p))]
    for i in range(2):
        faces += [(i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j) for j in range(4)]
    faces.append((8, 9, 10, 11))
    o = objet("Panneau", pts, faces, mat, 20)
    if o.data.polygons[-1].normal.dot(Vector((N.x, N.y, 0))) < 0:
        o.data.flip_normals()
    return finir(o, couleur, 0.10)


def usee(claire, rouge):
    """Peinture passée au soleil en haut, encore rouge en bas."""
    a, b = [int(claire[i:i + 2], 16) for i in (0, 2, 4)], [int(rouge[i:i + 2], 16) for i in (0, 2, 4)]

    def couleur(centre, p):
        k = min(1, max(0, 1 - p[1] / 0.9 + 0.6 * bruit((p[0], p[1], 0), 0.25)))
        return "".join(f"{round(x + (y - x) * k):02x}" for x, y in zip(a, b))
    return couleur


def porte(gauche, large, haut, couleur, planche, penche):
    """Porte à neuf panneaux : montants, traverses, panneaux, cadre, gonds et serrure."""
    k = large / 1.02                                          # mesures prises sur la porte 2, large de 1,02 m
    d0, d1, d2 = FACE - 0.045, FACE - 0.020, FACE + 0.002
    T = lambda t: gauche + t * k
    H = lambda h: h * haut / 1.98
    feuille = [boite("Fond de porte", T(.055), T(.965), H(.02), H(1.945), d0, d1, "bois", BORDEAUX_FONCE, 0)]
    for a, b, c in ((.055, .175, 1.915), (.850, .965, 1.945)):
        feuille.append(boite("Montant", T(a), T(b), H(.02), H(c), d1, d2, "bois", couleur, varie=0.12))
    for a, b in ((.02, .105), (.612, .725), (1.242, 1.355), (1.868, 1.945)):
        feuille.append(boite("Traverse", T(.175), T(.850), H(a), H(b), d1, d2 - 0.001, "bois", couleur, varie=0.12, couche=True))
    for a, b in ((.105, .612), (.725, 1.242), (1.355, 1.868)):
        for c, e in ((.313, .447), (.580, .713)):
            feuille.append(boite("Montant fin", T(c), T(e), H(a), H(b), d1, d2 - 0.002, "bois", couleur, varie=0.12))
        for c, e in ((.175, .313), (.447, .580), (.713, .850)):
            feuille.append(panneau(T(c), T(e), H(a), H(b), d1 + 0.004, 0.026, "bois", couleur))
    if planche:                                               # vieille planche clouée en bas
        feuille.append(poutre("Vieille planche", (T(.055), H(.095), d2 + .012), (T(.985), H(.085), d2 + .012), 0.115, 0.024, "bois", BOIS_GRIS, 0.004, varie=0.25, couche=True))
        feuille.append(poutre("Vieille planche", (T(.050), H(.018), d2 + .012), (T(.985), H(.012), d2 + .012), 0.030, 0.030, "bois", "5d4d3e", 0.004, varie=0.25, couche=True))
    for h in (1.02, .93):
        feuille.append(boite("Serrure", T(.070), T(.110), H(h), H(h + .035), d2, d2 + .010, "metal", "8d8d88", 0.002))
    feuille.append(tuyau("Trou de serrure", [(T(.120), H(.86), d2 - .004), (T(.120), H(.86), d2 + .004)], 0.012, "uni", NOIR, 10))
    for h in (.30, 1.05, 1.70):
        feuille.append(tuyau("Gond", [(T(.972), H(h), d2 + .004), (T(.972), H(h + .09), d2 + .004)], 0.008, "metal", "4a3a38", 8))
    if penche:                                                # la porte s'est affaissée : elle tourne autour du gond du bas
        pivot = Vector(formes.b(place((T(.97), H(.3), d2))))
        axe = Vector((N.x, N.y, 0))
        from mathutils import Matrix
        m = Matrix.Translation(pivot) @ Matrix.Rotation(math.radians(penche), 4, axe) @ Matrix.Translation(-pivot)
        for o in feuille:
            o.data.transform(m)
    cadre = [boite("Cadre de porte", T(0), T(.050), 0, haut + .03, 0, FACE + .014, "bois", BORDEAUX_FONCE, 0.006, varie=0.2),
             boite("Cadre de porte", T(.978), T(1.022), 0, haut + .03, 0, FACE + .014, "bois", BORDEAUX_FONCE, 0.006, varie=0.2),
             poutre("Cadre de porte", (T(0), haut + .015, FACE / 2 + .008), (T(1.022), haut + .022, FACE / 2 + .008), 0.050, FACE + .018, "bois", BORDEAUX_FONCE, 0.006, varie=0.2, couche=True)]
    return feuille + cadre


# --- Les fenêtres ------------------------------------------------------------------------------------------
def fenetre(debut, large, bas, haut, verre, lames):
    """Cadre brun épais, petit cadre en bois au fond, et des lames de verre inclinées."""
    t0, t1, c = debut, debut + large, CADRE
    r = [boite("Cadre brun", t0, t0 + c, bas, haut, FACE - .02, FACE + .020, "peinture", BRUN, 0.007),
         boite("Cadre brun", t1 - c, t1, bas, haut, FACE - .02, FACE + .020, "peinture", BRUN, 0.007),
         boite("Cadre brun", t0 + c, t1 - c, haut - c, haut, FACE - .02, FACE + .019, "peinture", BRUN, 0.007),
         boite("Cadre brun", t0 + c, t1 - c, bas, bas + c, FACE - .02, FACE + .019, "peinture", BRUN, 0.007)]
    a, b, e, f = t0 + c, t1 - c, bas + c, haut - c
    for q in ((a, a + .025, e, f), (b - .025, b, e, f), (a, b, f - .025, f), (a, b, e, e + .025)):
        r.append(boite("Cadre en bois", *q, .02, FACE - .02, "bois", "4b3a36", 0.003))
    r.append(boite("Bord en metal", a + .025, a + .037, e + .02, f - .02, .035, .075, "metal", "93a3a8", 0.002))
    pas = (f - e - .05) / lames
    for i in range(lames):
        h = e + .025 + pas * (i + .5)
        r.append(poutre("Lame de verre", (a + .03, h, .055), (b - .025, h, .055), pas * 1.16, .005, "verre", verre, 0, (0, 1, -0.42)))
    r.append(boite("Bord blanc", a + .02, b - .02, e + .018, e + .034, .05, .088, "bois", "c9c6bb", 0.003, couche=True))
    return r


def linteau(t0, t1, h):
    return [boite("Linteau", t0, t1, h, h + .085, FACE - .02, FACE + .15, "peinture", BRUN, 0.009)]


# --- Les petits toits --------------------------------------------------------------------------------------
def auvent(milieu, demi, gouttiere):
    """Petit toit à deux pentes : lattes au plafond, planches écaillées devant, tôle ondulée dessus."""
    bas, faite, avance = 2.31, 2.73, 0.60
    pente = (faite - bas) / demi
    H = lambda x: faite - pente * x
    joint = pente / math.hypot(1, pente)                      # à l'avance d, les deux pentes se croisent à x = -joint * d
    f0, f1 = FACE, FACE + avance
    plafond, planches, toles = [], [], []
    for s in (-1, 1):
        axe = Vector((s, -pente, 0)).normalized()
        haut = Vector((s * pente, 1, 0)).normalized()
        P = lambda x, d, dessus=0.0: Vector((milieu + s * x, H(x), d)) + haut * dessus
        nb = 8
        for i in range(nb):                                   # lattes, avec une rainure entre elles
            d = f0 + (i + .5) * avance / nb
            plafond.append(poutre("Latte", P(0.0, d), P(demi, d), avance / nb - .007, .014, "bois", GRIS_BLANC, 0.004, (0, 0, 1), varie=0.10, couche=True))
        plafond.append(poutre("Fond des rainures", P(0, (f0 + f1) / 2, .010), P(demi, (f0 + f1) / 2, .010), avance, .006, "uni", "5b5d5c", 0, (0, 0, 1)))
        plafond.append(poutre("Tasseau", P(0, f0 + .016, -.018), P(demi - .02, f0 + .016, -.018), .030, .030, "bois", GRIS_BLANC, 0.004, varie=0.15, couche=True))
        # deux planches l'une sur l'autre, devant
        planches.append(poutre("Planche du haut", P(-joint * .114, f1 + .012 + .001 * s, .052), P(demi + .05, f1 + .012, .052), .125, .026, "bois_ecaille", "ffffff", 0.004, haut, couche=True))
        planches.append(poutre("Planche du bas", P(joint * .02, f1 + .003 + .001 * s, -.052), P(demi + .01, f1 + .003, -.052), .095, .022, "bois_ecaille", "f0f0ee", 0.004, haut, couche=True))
        planches.append(poutre("Planche du bord", P(demi + .012, f0, .01), P(demi + .012, f1, .01), .115, .024, "bois_ecaille", "e8e4e0", 0.004, couche=True))
        # la tôle : des vagues de l'arrière vers l'avant
        n = 9 * 8
        pts = []
        for i in range(n + 1):
            d = f0 - .01 + (avance + .055) * i / n
            v = .010 * math.cos(2 * math.pi * 9 * i / n)
            pts += [place(P(x, d, .128 + v)) for x in (-joint * .128, demi * .5, demi + .085)]
        o = objet("Tole", pts, [(i * 3 + j, i * 3 + j + 1, i * 3 + j + 4, i * 3 + j + 3) for i in range(n) for j in range(2)], "tole_unie", 60)
        if sum((q.normal * q.area for q in o.data.polygons), Vector()).z < 0:
            o.data.flip_normals()
        modifier(o, "SOLIDIFY", thickness=.004, offset=0)
        toles.append(finir(o, ROUGE_TOIT, 0.22))
        toles.append(poutre("Bande de rive", P(-joint * .138, f1 + .030 + .001 * s, .118), P(demi + .06, f1 + .030, .118), .040, .010, "tole_unie", ROUGE_TOIT, 0.003, haut, varie=.12))
    toles.append(tuyau("Faitage", [(milieu, faite + .142, f0), (milieu, faite + .142, f1 + .02)], .022, "tole_unie", ROUGE_TOIT, 10))
    if gouttiere:
        x, h = milieu + demi + .085, bas + .045
        toles.append(tuyau("Gouttiere", [(x, h, f0), (x, h, f1 + .035)], .046, "tole_unie", "7c2f2d", 14, demi=True))
        toles.append(tuyau("Bout de gouttiere", [(x, h - .004, f1 + .033), (x, h - .004, f1 + .038)], .036, "tole_unie", "c9cdcc", 14))
    return plafond, planches, toles


# --- Le bord du grand toit, le trottoir, le tuyau et le fil ------------------------------------------------
def grand_toit():
    pan = next(t for t in LIEU["toits"] if t["nom"] == "Toit de la maison B")["points"]
    coins = []
    for x, y, h in pan:
        q = Vector((x, y)) - A
        coins.append(Vector((q.dot(U), h, q.dot(N))))
    b0, b1, h1, h0 = coins                                    # bas gauche, bas droite, haut droite, haut gauche
    n = round((b1 - b0).length / 0.076) * 4
    pts = []
    for i in range(n + 1):
        v = Vector((0, .010 * math.cos(math.pi / 2 * i), 0))
        pts += [place(b0.lerp(b1, i / n) + v), place(h0.lerp(h1, i / n) + v)]
    o = objet("Tole du grand toit", pts, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n)], "tole_unie", 60)
    if sum((q.normal * q.area for q in o.data.polygons), Vector()).z < 0:
        o.data.flip_normals()
    r = [finir(o, ROUGE_TOIT, 0.18)]
    bas = Vector((0, -.115, 0))
    r.append(poutre("Planche de rive", b0 + bas + Vector((0, 0, -.015)), b1 + bas + Vector((0, 0, -.015)), .190, .028, "bois", "7a2f31", .005, varie=.15, couche=True))
    r.append(poutre("Planche de rive", b0 + bas + Vector((.014, 0, 0)), h0 + bas + Vector((.014, 0, 0)), .190, .028, "bois", "7a2f31", .005, varie=.15, couche=True))
    d = (b0.z + FACE) / 2
    r.append(poutre("Dessous du toit", (b0.x + .02, b0.y - .16, d), (b1.x - .02, b0.y - .16, d), b0.z - FACE, .012, "bois", "5a2b2c", 0, (0, 0, 1), couche=True))
    return r


def trottoir():
    """Bordure carrelée, coupée devant chaque porte par une dalle plus basse."""
    (g1, l1, _), (g2, l2, _) = PORTES
    r = []
    for a, b, h, d, dessus, cote in ((-.22, g1 - .10, .085, .27, "carreaux_clairs", "8b877c"), (g1 - .10, g1 + l1 + .12, .040, .33, "carreaux_clairs", "6f6b64"),
                                     (g1 + l1 + .12, g2 - .16, .085, .27, "carreaux_clairs", "8b877c"), (g2 - .16, g2 + l2 + .10, .045, .40, "carreaux_blancs", "9a968c"),
                                     (g2 + l2 + .10, 8.95, .085, .27, "carreaux_clairs", "8b877c")):
        r.append(boite("Bordure", a, b, 0, h - .006, FACE - .02, FACE + d, "beton", cote, .010))
        o = boite("Carrelage", a + .006, b - .006, h - .012, h, FACE - .02, FACE + d - .008, dessus, "ffffff", .003)
        r.append(o)
    return r


def tuyau_et_fil():
    g2 = PORTES[1][0]
    d = FACE + .30
    t = g2 - .82
    pvc = tuyau("Tuyau PVC", formes.courbe([(t, .125, FACE - .02), (t - .02, .125, FACE + .16), (t - .04, .118, d - .02), (t - .02, .055, d + .03), (t + .06, .030, d + .03),
                                            (t + .30, .028, d + .04), (g2 + .02, .026, d + .16)], 5), .021, "metal", "a9b4b8", 10)
    c = g2 + .50
    fil = tuyau("Fil", formes.courbe([(c, 2.60, FACE + .012), (c - .10, 2.52, FACE + .012), (c - .24, 2.40, FACE + .012), (c - .38, 2.28, FACE + .012),
                                      (c - .37, 2.20, FACE + .012), (c - .30, 2.17, FACE + .012), (c - .31, 2.02, FACE + .012)], 5), .005, "uni", "3a3431", 6)
    lampe = tuyau("Fil de lampe", formes.courbe([(c, 2.60, FACE + .012), (c + .05, 2.59, FACE + .05), (c + .06, 2.50, FACE + .06), (c + .055, 2.42, FACE + .06)], 5), .005, "uni", "3a3431", 6)
    douille = tuyau("Douille", [(c + .055, 2.43, FACE + .06), (c + .055, 2.375, FACE + .06)], .016, "uni", "2b2725", 10)
    return [pvc, fil, lampe, douille]


# --- Étapes ------------------------------------------------------------------------------------------------
def etapes():
    """(titre, explication, fonction, point regardé, distance)."""
    (g1, l1, h1), (g2, l2, h2) = PORTES
    c1, c2 = g1 + l1 / 2, g2 + l2 / 2
    toits = {}

    def petit_toit(morceau):
        def f():
            r = []
            for i, (c, demi, gout) in enumerate(((c1, .75, False), (c2, .75, True))):
                if i not in toits:
                    toits[i] = auvent(c, demi, gout)
                    for liste in toits[i]:
                        for o in liste:
                            o.hide_set(True)
                r += toits[i][morceau]
            for o in r:
                o.hide_set(False)
            return r
        return f
    return [
        ("Le mur", "Une grille de petits carrés, un peu bosselée comme du vrai crépi. Les portes et fenêtres sont de vrais trous.", crepi, (LONG / 2, 1.7, 0), 9.5),
        ("Fissures et éclats", "Des traits très fins et des petits morceaux clairs, comme sur tes photos.", fissures, (c2 + .3, 1.5, 0), 4.5),
        ("La porte de ta photo", "Neuf panneaux en relief, un cadre, des gonds, et la vieille planche en bas. Elle penche un peu, comme la vraie.",
         lambda: porte(g2, l2, h2, usee("8f6c6d", "76403f"), True, 1.0), (c2, 1.0, 0), 3.2),
        ("La première porte", "Le même modèle, à sa vraie largeur.", lambda: porte(g1, l1, h1, usee("876062", "724644"), False, -0.3), (c1, 1.0, 0), 3.2),
        ("Les fenêtres", "Un cadre brun épais, puis des lames de verre inclinées.",
         lambda: fenetre(*FENETRES[0], "a9b3a0", 4) + fenetre(*FENETRES[1], "5d6d6b", 4), (FENETRES[1][0] + .25, 1.75, 0), 2.2),
        ("Les linteaux", "Une dalle de béton qui dépasse au-dessus de chaque fenêtre.",
         lambda: linteau(FENETRES[0][0] - .10, FENETRES[0][0] + FENETRES[0][1] + .10, 2.165) + linteau(FENETRES[1][0] - .12, FENETRES[1][0] + FENETRES[1][1] + .16, 2.19), (FENETRES[0][0] + .3, 1.9, 0), 2.6),
        ("Petit toit : le plafond", "Des lattes posées une par une, avec une rainure entre elles.", petit_toit(0), (c2, 2.4, .3), 2.6),
        ("Petit toit : les planches", "Deux planches épaisses devant, avec la peinture qui s'écaille.", petit_toit(1), (c2, 2.5, .3), 2.6),
        ("Petit toit : la tôle", "La tôle ondulée, le faîtage, et la gouttière à droite.", petit_toit(2), (c2, 2.5, .3), 2.8),
        ("Le bord du grand toit", "La tôle ondulée et la grosse planche rouge.", grand_toit, (LONG / 2, 3.2, 0), 9.0),
        ("Le trottoir carrelé", "Une bordure épaisse, plus basse devant les portes.", trottoir, (c2, .3, .2), 3.6),
        ("Tuyau et fil électrique", "Les petits détails qui font vrai.", tuyau_et_fil, (g2 - .3, 1.2, .2), 3.6),
    ]


def matieres():
    for nom, c, metal, rugueux in (("peinture", "e0e0e0", 0, .95), ("bois", "d8d8d8", 0, .8), ("bois_ecaille", "e0e0e0", 0, .85), ("tole_unie", "e0e0e0", .1, .6),
                                   ("verre", "ffffff", .0, .12), ("metal", "ffffff", .5, .45), ("uni", "ffffff", 0, .9), ("beton", "e0e0e0", 0, .95),
                                   ("carreaux_clairs", "ffffff", 0, .5), ("carreaux_blancs", "ffffff", 0, .5), ("carreaux_bleus", "ffffff", 0, .5), ("porte_ecaillee", "ffffff", 0, .85), ("carreaux_rouges", "ffffff", 0, .5), ("claustra", "ffffff", 0, .9)):
        m = matiere(nom, c, metal, rugueux)
        arbre = m.node_tree
        fin = arbre.nodes["Principled BSDF"]
        sommets = arbre.nodes.new("ShaderNodeVertexColor")
        sommets.layer_name = "couleur"
        image = RACINE / f"jeu/monde/decor/lieu/textures/{nom}.png"
        if image.exists():
            tex = arbre.nodes.new("ShaderNodeTexImage")
            tex.image = bpy.data.images.load(str(image), check_existing=True)
            tex.image.colorspace_settings.name = "sRGB"
            produit = arbre.nodes.new("ShaderNodeMix")
            produit.data_type, produit.blend_type = "RGBA", "MULTIPLY"
            produit.inputs["Factor"].default_value = 1.0
            arbre.links.new(sommets.outputs["Color"], produit.inputs["A"])
            arbre.links.new(tex.outputs["Color"], produit.inputs["B"])
            arbre.links.new(produit.outputs["Result"], fin.inputs["Base Color"])
        else:
            arbre.links.new(sommets.outputs["Color"], fin.inputs["Base Color"])


def vider():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    for groupe in (bpy.data.meshes, bpy.data.materials):
        for x in list(groupe):
            groupe.remove(x)
    formes.MATIERES.clear()


def cuire_ombre(o, fichier):
    """Calcule les creux sombres (coins, joints, dessous des toits) dans une image, posée sur un deuxième dépliage."""
    import numpy as np
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 8 if "--rapide" in sys.argv else 48      # --rapide : ombres grossières, pour essayer
    monde = bpy.data.worlds.new("monde")
    sc.world = monde
    monde.light_settings.distance = 0.55
    sol = objet("Sol", [place(p) for p in ((-2, 0, 0), (12, 0, 0), (12, 0, 4), (-2, 0, 4))], [(0, 1, 2, 3)], "uni")
    uv = o.data.uv_layers.new(name="ombre")
    o.data.uv_layers.active = uv
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.002, area_weight=0.0)
    bpy.ops.object.mode_set(mode="OBJECT")
    image = bpy.data.images.new("ombre", 1024, 1024)
    image.colorspace_settings.name = "Non-Color"
    for m in o.data.materials:
        n = m.node_tree.nodes.new("ShaderNodeTexImage")
        n.image = image
        m.node_tree.nodes.active = n
    sc.render.bake.margin = 6
    bpy.ops.object.bake(type="AO")
    bpy.data.objects.remove(sol)
    image.filepath_raw, image.file_format = str(fichier), "PNG"
    image.save()
    v = np.array(image.pixels[:]).reshape(-1, 4)[:, 0]
    print(f"  ombre : moyenne {v.mean():.2f}")
    o.data.uv_layers.active = o.data.uv_layers["metres"]


def fabriquer(nom, etapes):
    """Construit toutes les étapes, calcule les ombres et enregistre le modèle pour le jeu."""
    vider()
    matieres()
    objets = []
    for titre, _, faire, *_ in etapes:
        r = faire()
        print(f"  {titre:28s} {sum(triangles(o) for o in r):6d} triangles")
        objets += r
    for o in objets:
        o.hide_set(False)
    maison = joindre(nom, objets)
    maison.data.color_attributes.active_color = maison.data.color_attributes["couleur"]
    print("  TOTAL", triangles(maison), "triangles,", len(maison.data.materials), "matières")
    cuire_ombre(maison, DOSSIER / f"textures/{nom}_ombre.png")
    bpy.ops.object.select_all(action="DESELECT")
    maison.select_set(True)
    for m in maison.data.materials:                           # le jeu met ses propres textures : on n'exporte que les noms
        for n in [n for n in m.node_tree.nodes if n.type == "TEX_IMAGE"]:
            m.node_tree.nodes.remove(n)
    sortie = DOSSIER / f"{nom}.glb"
    bpy.ops.export_scene.gltf(filepath=str(sortie), export_format="GLB", use_selection=True, export_yup=True, export_animations=False,
                              export_cameras=False, export_lights=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("  fichier", sortie.stat().st_size // 1024, "Ko")


if __name__ == "__main__":
    fabriquer("maison_b", etapes())
