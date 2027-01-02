#!/usr/bin/env python3
"""Crée les nuages de la RN7 (jeu/monde/ambiance/nuages.png) par calcul, sans rien télécharger.

Des cumulus de beau temps avec un vrai volume : base plate et grise, sommets blancs du côté du soleil de 15 h 30.
Chaque point de l'image est un regard vers le ciel, qui traverse la couche de nuages en plusieurs pas.
L'image fait le tour de l'horizon (largeur) et monte jusqu'au zénith (hauteur, plus fine en bas). Rouge : nuage ou non.
Vert : sa lumière. Bleu : voile fin très haut. Les couleurs sont données par ciel_rn7.gdshader.
Lancer :  .venv/bin/python outils/creer_ciel.py [largeur]
"""
import sys

import numpy as np

import creer_textures as t
from creer_textures import nuages, png

SOLEIL = np.radians((40.3, 257.2))       # hauteur, direction (0 = nord, 90 = est) : comme Ambiance.APRES_MIDI
T, TUILE = 1024, 34.0                    # le champ de nuages : 34 km, répété
BASE, EPAIS, PAS = 1.1, 0.85, 48         # km, km, pas par regard


def doux(a, b, v):
    v = np.clip((v - a) / (b - a), 0, 1)
    return v * v * (3 - 2 * v)


def champ():
    """Hauteur du sommet des nuages en chaque lieu, de 0 (rien) à 1."""
    gros = nuages(T, 401, 2.4, grossier=13) + 0.35 * nuages(T, 402, 2.0, grossier=3)
    return np.sqrt(doux(0.85, 2.9, gros)).astype(np.float32)             # racine : des dômes ronds, pas des pointes


V, TUILE_V = 128, 2.2                     # bruit en volume : 2,2 km, répété


def bosses():
    """Des boules de toutes les tailles, en volume : ce sont elles qui font le chou-fleur. De 0 (creux) à 1 (bosse)."""
    f = np.fft.fftfreq(V) * V
    d = np.sqrt(f[:, None, None] ** 2 + f[None, :, None] ** 2 + f[None, None, :] ** 2)
    total = 0
    for graine, grossier, part in ((1, 3.5, 0.48), (2, 9.0, 0.32), (3, 22.0, 0.20)):
        poids = 1 / np.maximum(d, grossier) ** 3.2
        poids[0, 0, 0] = 0
        n = np.fft.ifftn(np.fft.fftn(np.random.default_rng(graine).standard_normal((V, V, V))) * poids).real
        total = total + part * (1 - np.clip(np.abs(n / n.std()) / 1.6, 0, 1))
    return total.astype(np.float32)


def lire3(volume, x, y, z):
    c = [v * (V / TUILE_V) for v in (x, y, z)]
    i = [np.floor(v).astype(np.int32) for v in c]
    u = [(v - k).astype(np.float32) for v, k in zip(c, i)]
    i = [(k % V, (k + 1) % V) for k in i]
    s = 0
    for a in (0, 1):
        for b in (0, 1):
            for d in (0, 1):
                s = s + volume[i[0][a], i[1][b], i[2][d]] * (u[0] if a else 1 - u[0]) * (u[1] if b else 1 - u[1]) * (u[2] if d else 1 - u[2])
    return s


def lire(image, x, y):
    """Lecture adoucie : sans elle, les bords sont en escalier."""
    x, y = x * (T / TUILE), y * (T / TUILE)
    i, j = np.floor(x).astype(np.int32), np.floor(y).astype(np.int32)
    u, v = (x - i).astype(np.float32), (y - j).astype(np.float32)
    i, j, i2, j2 = i % T, j % T, (i + 1) % T, (j + 1) % T
    return (image[j, i] * (1 - u) + image[j, i2] * u) * (1 - v) + (image[j2, i] * (1 - u) + image[j2, i2] * u) * v


def bande(haut, trouble, az, el):
    """Une bande de regards. Renvoie (nuage, lumière)."""
    dx, dy = np.broadcast_arrays(np.sin(az) / np.tan(el), np.cos(az) / np.tan(el))      # km parcourus par km de hauteur
    forme = dx.shape
    dx, dy = dx.ravel(), dy.ravel()
    sx, sy, sz = np.sin(SOLEIL[1]) * np.cos(SOLEIL[0]), np.cos(SOLEIL[1]) * np.cos(SOLEIL[0]), np.sin(SOLEIL[0])
    passe, lumiere = np.ones_like(dx), np.zeros_like(dx)
    long = np.minimum(EPAIS / PAS / np.broadcast_to(np.sin(el), forme).ravel(), 0.25)
    decale = np.random.default_rng(7).random(dx.shape, np.float32)      # chaque regard part d'un peu plus loin : pas de marches
    for i in range(PAS):
        h = (i + decale) / PAS
        sommet = lire(haut, dx * (BASE + h * EPAIS), dy * (BASE + h * EPAIS))
        ici = np.nonzero((sommet > h - 0.08) & (sommet > 0.02) & (passe > 0.01))[0]
        h, sommet = h[ici], sommet[ici]
        x, y = dx[ici] * (BASE + h * EPAIS), dy[ici] * (BASE + h * EPAIS)
        rond = lire3(trouble, x, y, h * EPAIS)
        plein_ici = sommet - h - 0.85 * (1 - rond) * (0.30 + 0.70 * h)
        dense = doux(0.0, 0.13, plein_ici) * doux(0, 0.10, h + 0.01)
        cache = 0
        for d in (0.05, 0.14, 0.32):                                    # ce qu'il y a entre ce point et le soleil
            cache = cache + np.clip(lire(haut, x + sx * d, y + sy * d) - h - sz * d / EPAIS, 0, 0.5)
        bord = (1 - doux(0.0, 0.30, plein_ici)) * (0.5 + 0.5 * h)              # les bosses prennent la lumière, les creux restent gris
        eclat = np.exp(-2.2 * cache) * 0.42 + 0.26 * bord + 0.50 * h / np.maximum(sommet, 0.3) * (0.15 + 0.85 * rond)
        a = 1 - np.exp(-dense * long[ici] * 22)
        lumiere[ici] += passe[ici] * a * np.clip(eclat * 1.15, 0, 1)
        passe[ici] *= 1 - a
    plein = 1 - passe
    return plein.reshape(forme), (lumiere / np.maximum(plein, 1e-3)).reshape(forme)


def adoucir(image):
    """Enlève le grain laissé par le départ au hasard des regards."""
    for axe in (0, 1):
        voisins = [np.roll(image, d, axe) for d in (-1, 1)]
        image = 0.5 * image + 0.25 * (voisins[0] + voisins[1])
    return image


def ciel(large):
    lignes = large // 4
    haut, trouble = champ(), bosses()
    az = ((np.arange(large) + 0.5) / large * 2 * np.pi).astype(np.float32)[None, :]
    v = (np.arange(lignes) + 0.5) / lignes                              # 0 : zénith, 1 : horizon
    el = np.maximum(np.arcsin((1 - v) ** 2), np.radians(0.9)).astype(np.float32)[:, None]      # comme dans ciel_rn7.gdshader
    morceaux = [bande(haut, trouble, az, el[i:i + 64]) for i in range(0, lignes, 64)]
    plein, lumiere = (np.concatenate([m[k] for m in morceaux]) for k in (0, 1))
    plein = plein * doux(1.0, 11.0, np.degrees(el))                      # ils se perdent dans la brume
    lumiere = np.where(plein > 0.02, lumiere, 0.75)
    plein, lumiere = adoucir(plein), adoucir(lumiere)
    x, y = np.sin(az) / np.tan(el), np.cos(az) / np.tan(el)             # voile à 7 km
    voile = doux(0.3, 2.4, lire(nuages(T, 406, 2.1, (0.7, 2.2), 3), x * 7, y * 7)) * doux(8, 25, np.degrees(el))
    png("nuages", np.stack([plein, lumiere, voile], -1))


if __name__ == "__main__":
    t.SORTIE = t.SORTIE.parents[2] / "ambiance"
    ciel(int(sys.argv[1]) if len(sys.argv) > 1 else 3072)
