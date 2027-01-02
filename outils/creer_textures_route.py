#!/usr/bin/env python3
"""Crée l'usure de la RN7 (jeu/monde/piste/textures/) par calcul : aucune photo n'est copiée.

  goudron_use.png et goudron_use_relief.png : 2 m × 2 m, cailloux fins, se répète sans raccord.
  bord.png : 8 m le long de la route sur 1,6 m en travers, pour le bord cassé. Ce n'est pas une image à regarder :
             rouge = forme du bord, vert = cailloux, bleu = leur ton et celui de la terre, transparence = fissures.
  terre_use.png et terre_use_relief.png : 4 m en travers sur 16 m le long, terre avec traces de roues et cailloux.
  usure.png : 1024 points, plaques de réparation et fissures. Transparence : combien le goudron s'assombrit.
Lancer :  .venv/bin/python outils/creer_textures_route.py
"""
import numpy as np

import creer_textures as t
from creer_textures import cellules, gris, nuages, png, relief

T = 512
NOIR, TERRE = np.array([0.02, 0.02, 0.025]), np.array([0.42, 0.28, 0.18])


def doux(bas, haut, v):
    v = np.clip((v - bas) / (haut - bas), 0, 1)
    return v * v * (3 - 2 * v)


def goudron_use():
    numero, bord = cellules(T, 112, 51, desordre=1.0)
    caillou = np.clip(bord / 2.2, 0, 1)
    r = np.random.default_rng(52)
    clair = r.random(112 * 112)[numero]
    pale = (r.random(112 * 112) > 0.93)[numero]             # quelques cailloux plus clairs
    taches = nuages(T, 53, 1.8, grossier=3)
    png("goudron_use", gris(0.60 + 0.26 * caillou * (0.2 + clair) + 0.12 * caillou * pale + 0.025 * taches))
    relief("goudron_use", 1.3 * caillou * (0.4 + 0.6 * clair), 0.5)


def melanger(image, couleur, force):
    """Pose une couleur par-dessus ce qui est déjà dessiné."""
    a = image[..., 3]
    plein = force + a * (1 - force)
    poids = np.where(plein > 0, force / np.maximum(plein, 1e-6), 0)[..., None]
    image[..., :3] = image[..., :3] * (1 - poids) + couleur * poids
    image[..., 3] = plein


def plaque(graine, boites, tour_noir):
    """3 m × 1,5 m. « boites » : milieu et demi-taille, en points. Bord irrégulier, avec ou sans tour de bitume."""
    y, x = np.mgrid[0:256, 0:512].astype(float)
    d = np.full((256, 512), 1e9)
    for cx, cy, a, b in boites:
        dx, dy = np.abs(x - cx) - a, np.abs(y - cy) - b
        d = np.minimum(d, np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0))
    d += 4.0 * nuages(T, graine, 1.7, grossier=4)[:256] + 1.0 * nuages(T, graine + 1, 0.8, grossier=20)[:256]
    image = np.zeros((256, 512, 4))
    ton = 0.27 + 0.03 * nuages(T, graine + 2, 1.5, grossier=3)[:256] + 0.03 * nuages(T, graine + 3, 0.3)[:256]
    melanger(image, NOIR, np.clip(ton, 0, 1) * (1 - doux(-1.5, 1.5, d)))
    large = 5.0 + 2.0 * nuages(T, graine + 4, 1.5, grossier=5)[:256]
    if tour_noir:
        melanger(image, NOIR, 0.62 * (1 - doux(large - 1.5, large + 1.5, np.abs(d))))
    else:                                                    # bord ouvert par endroits, avec un peu de terre
        ouvert = doux(0.2, 0.9, nuages(T, graine + 5, 1.6, grossier=4)[:256])
        melanger(image, NOIR, 0.75 * ouvert * (1 - doux(1.0, 3.0, np.abs(d))))
        melanger(image, TERRE, 0.55 * ouvert * doux(0.3, 1.0, nuages(T, graine + 6, 1.2, grossier=9)[:256]) * (1 - doux(2.0, 6.0, np.abs(d - 5))))
    return image


def trait(haut, large, points, epais, onde):
    """Distance à une ligne brisée, moins son épaisseur. « points » : (x, y). « onde » la tord, pour casser les angles."""
    y, x = np.mgrid[0:haut, 0:large].astype(float)
    y, x = y + onde[0], x + onde[1]
    d = np.full((haut, large), 1e9)
    for (ax, ay), (bx, by), e in zip(points, points[1:], epais):
        ux, uy = bx - ax, by - ay
        k = np.clip(((x - ax) * ux + (y - ay) * uy) / (ux * ux + uy * uy), 0, 1)
        d = np.minimum(d, np.hypot(x - ax - k * ux, y - ay - k * uy) - e)
    return d


def fissure(graine, ouverte):
    """6 m × 0,75 m : une longue fissure et ses branches. « ouverte » : plus large, avec de la terre dedans."""
    r = np.random.default_rng(graine)
    onde = [3.5 * nuages(1024, graine + k, 1.5, grossier=18)[:128] + 0.9 * nuages(1024, graine + k + 2, 0.8, grossier=90)[:128] for k in (1, 2)]
    xs = np.arange(20, 1005, 14.0)
    ys = np.clip(64 + np.cumsum(r.normal(0, 4.5, xs.size)) * 0.6 + r.normal(0, 2.0, xs.size), 30, 98)
    bout = np.minimum(xs - 20, xs[-1] - xs) / 200
    epais = (1.0 + (2.6 * r.random(xs.size) ** 2 if ouverte else 0.5 * r.random(xs.size))) * np.clip(bout, 0.3, 1)
    d = trait(128, 1024, list(zip(xs, ys)), epais, onde)
    for _ in range(9 if ouverte else 5):
        k, sens = r.integers(4, xs.size - 8), r.choice([-1, 1])
        p = [(xs[k], ys[k])]
        for _ in range(r.integers(3, 7)):
            p.append((p[-1][0] + r.uniform(5, 16), np.clip(p[-1][1] + sens * r.uniform(1, 9), 8, 120)))
        d = np.minimum(d, trait(128, 1024, p, np.linspace(0.9, 0.3, len(p)), onde))
    image = np.zeros((128, 1024, 4))
    fin = np.clip(np.minimum(np.arange(1024), 1023 - np.arange(1024)) / 60, 0, 1)[None, :]
    melanger(image, NOIR, 0.10 * (1 - doux(0, 16, d)) * fin)
    d = d - 1.1 * nuages(1024, graine + 7, 1.0, grossier=40)[:128] * (1.0 if ouverte else 0.4)      # épaisseur irrégulière
    melanger(image, NOIR, 0.85 * (1 - doux(-0.4, 1.3, d)) * fin)
    if ouverte:
        melanger(image, TERRE, 0.75 * (1 - doux(-2.6, -1.2, d)) * fin)
    return image


def faiencage(graine):
    """3 m × 1,5 m : le goudron fendu en petits morceaux, comme une peau de crocodile."""
    onde = [nuages(T, graine + k, 1.6, grossier=5) * 5 for k in (1, 2)]
    _, bord = cellules(T, 15, graine, deforme=onde)
    y, x = np.mgrid[0:256, 0:512].astype(float)
    dedans = 1 - np.hypot((x - 256) / 225, (y - 128) / 105) + 0.16 * nuages(T, graine + 3, 1.6, grossier=3)[:256]
    dedans = doux(0.0, 0.35, dedans) * doux(0, 14, np.minimum(np.minimum(x, 511 - x), np.minimum(y, 255 - y)))
    image = np.zeros((256, 512, 4))
    melanger(image, NOIR, 0.12 * dedans)
    melanger(image, NOIR, 0.72 * (1 - doux(0.6, 2.4, bord[:256])) * dedans)
    melanger(image, TERRE, 0.5 * (1 - doux(0.2, 1.4, bord[:256])) * dedans * doux(0.2, 1.0, nuages(T, graine + 4, 1.4, grossier=4)[:256]))
    return image


def usure():
    """Rangées du haut vers le bas : 4 plaques, 2 fissures, 2 zones fendues. Mêmes cases que usure_route.gd."""
    haut = np.concatenate([plaque(60, [(256, 128, 205, 82)], True), plaque(70, [(256, 128, 212, 74)], False)], 1)
    bas = np.concatenate([plaque(80, [(180, 128, 130, 84), (350, 102, 110, 52)], True), plaque(90, [(200, 138, 150, 70), (340, 110, 115, 74)], False)], 1)
    fentes = np.concatenate([fissure(101, True), fissure(111, False)], 0)
    fendu = np.concatenate([faiencage(120), faiencage(130)], 1)
    image = np.concatenate([haut, bas, fentes, fendu], 0)
    vide = image[..., 3] == 0
    image[vide, :3] = NOIR
    png("usure", image)


def bord():
    """Quatre dessins gris dans une seule image, mélangés par bord_route.gdshader. Se répète dans la longueur."""
    n, h = 1024, 256
    long = nuages(n, 201, 3.2, grossier=9)[0]                # grandes morsures rondes, tous les 1 à 2 m
    forme = 0.40 + 0.20 * long + 0.10 * nuages(n, 202, 2.4, grossier=22)[:h] + 0.022 * nuages(n, 203, 1.3, grossier=60)[:h]
    cailloux, ton = np.zeros((h, n)), 0.55 + 0.13 * nuages(n, 204, 1.3, grossier=12)[:h] + 0.06 * nuages(n, 205, 0.4)[:h]
    for nb, graine, part in ((150, 206, 0.30), (70, 207, 0.16)):     # petits, puis gros
        numero, creux = cellules(n, nb, graine, desordre=1.0)
        r = np.random.default_rng(graine + 10)
        garde = (r.random(nb * nb) < part)[numero][:h]
        rond = np.clip((creux[:h] - 1.2) / 2.0, 0, 1) * garde
        teinte = np.where(r.random(nb * nb) < 0.6, r.uniform(0.0, 0.25, nb * nb), r.uniform(0.5, 1.0, nb * nb))[numero][:h]
        cailloux = np.maximum(cailloux, rond)
        ton = np.where(rond > 0.3, teinte, ton)
    onde = [nuages(n, 208 + k, 1.6, grossier=8) * 9 for k in (0, 1)]
    _, creux = cellules(n, 26, 210, deforme=onde)
    fentes = (1 - doux(0.4, 2.0, creux[:h])) * doux(-0.3, 0.7, nuages(n, 211, 1.6, grossier=5)[:h])
    png("bord", np.clip(np.stack([forme, cailloux, ton, fentes], -1), 0, 1))


TRACES = (0.35, 1.45, 2.55, 3.65)                            # m, en miroir : les deux bas-côtés montrent les mêmes


def terre_use():
    """128 points par mètre. Calculée en carré de 2048, puis coupée : elle se répète dans les deux sens."""
    n, l = 2048, 512

    def bruit(graine, pente, grossier):                      # quatre morceaux fondus : la largeur se répète aussi
        b = nuages(n, graine, pente, grossier=grossier)[:, :l + 128]
        k = doux(0, 1, np.arange(128) / 127)[None, :]
        b[:, :128] = b[:, :128] * k + b[:, l:l + 128] * (1 - k)
        return b[:, :l]
    grain, taches, creux = bruit(301, 0.5, 30), bruit(302, 1.8, 6), bruit(303, 2.2, 24)
    y, x = np.mgrid[0:n, 0:l].astype(float)
    haut = 0.45 * grain + 1.0 * creux
    ton = 0.82 + 0.035 * grain + 0.03 * taches + 0.02 * creux
    serpents, presence = nuages(n, 310, 3.0, grossier=3), nuages(n, 320, 2.0, grossier=4)
    for k, milieu in enumerate(TRACES):
        onde = serpents[k * 500] * 9    # la trace serpente un peu
        d = np.abs((x - milieu * 128 - onde[:, None] + l / 2) % l - l / 2)
        vue = doux(-1.2, 0.5, presence[k * 500])[:, None] * doux(-2.2, -0.4, np.roll(taches, k * 300, 0))
        fond = (1 - doux(9, 15, d)) * vue                    # 20 cm de large, tassé
        bord = np.exp(-((d - 18) / 4.0) ** 2) * vue          # la terre poussée sur les côtés
        dessin = ((y + d * 0.9) % 8 < 3.2) * (d < 11) * vue      # chevrons du pneu, tous les 6 cm
        haut += -3.4 * fond + 2.4 * bord - 1.3 * dessin
        ton += -0.075 * fond + 0.05 * bord - 0.05 * dessin
    image = ton[..., None] * (1 + np.clip(taches, 0, 2)[..., None] * np.array([0.02, -0.035, -0.06]))     # plus rouge par endroits
    for nb, graine, part, force in ((400, 340, 0.05, 1.0), (200, 341, 0.03, 2.2)):
        numero, c = cellules(n, nb, graine, desordre=1.0)
        r = np.random.default_rng(graine + 9)
        garde = r.random(nb * nb) < part
        garde[np.unique(numero[:, [0, l - 1]])] = False      # pas de caillou coupé au raccord
        rond = (np.clip((c - 1.0) / 2.5, 0, 1) * garde[numero])[:, :l]
        gris_ = r.uniform(0.16, 0.30, nb * nb)[:, None] / np.array([0.69, 0.48, 0.31])      # gris, une fois teinté par la couleur de la terre
        pale = np.array([1.0, 1.0, 1.0]) * r.uniform(0.92, 1.0, nb * nb)[:, None]
        pierre = np.where(r.random(nb * nb)[:, None] < 0.55, gris_, pale)[numero[:, :l]]
        image = image * (1 - rond[..., None]) + pierre * rond[..., None]
        haut += force * rond
    png("terre_use", np.clip(image, 0, 1))
    relief("terre_use", haut, 0.5)


if __name__ == "__main__":
    t.SORTIE = t.SORTIE.parents[2] / "piste/textures"
    goudron_use()
    usure()
    bord()
    terre_use()
    for nom in ("goudron_use", "goudron_use_relief", "usure", "bord", "terre_use", "terre_use_relief"):
        print(f"{nom}.png : {(t.SORTIE / (nom + '.png')).stat().st_size / 1024:.0f} Ko")
