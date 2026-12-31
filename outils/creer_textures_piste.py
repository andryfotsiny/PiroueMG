#!/usr/bin/env python3
"""Crée les matières de la piste d'essai (jeu/monde/piste/textures/) par calcul, sans rien télécharger.

Petites images de 512 points qui se répètent sans raccord : la route de 600 m n'en demande que deux.
Lancer :  .venv/bin/python outils/creer_textures_piste.py
"""
import numpy as np

import creer_textures as t
from creer_textures import cellules, gris, nuages, png, relief

T = 512


def goudron():
    """3 m × 3 m : petits cailloux serrés dans le goudron, quelques taches, une fissure fine."""
    _, bord = cellules(T, 90, 1)
    caillou = np.clip(bord / 3.0, 0, 1)
    numero, _ = cellules(T, 90, 1)
    clair = np.random.default_rng(2).random(90 * 90)[numero]
    taches = nuages(T, 3, 1.8, grossier=2)
    _, f = cellules(T, 3, 4, deforme=[nuages(T, 5, 1.8, grossier=4) * 12, nuages(T, 6, 1.8, grossier=4) * 12])
    fissure = np.clip(1 - f / 1.3, 0, 1) * np.clip(nuages(T, 7, 2.0, grossier=2), 0, 1)
    png("goudron", gris(0.64 + 0.27 * caillou * (0.25 + clair) + 0.03 * taches - 0.22 * fissure))
    relief("goudron", 1.1 * caillou * (0.5 + 0.5 * clair) - 1.2 * fissure, 0.5)


def terre():
    """4 m × 4 m : terre sèche, sable fin et petits graviers. La couleur est donnée par le jeu."""
    grain, taches = nuages(T, 11, 0.6), nuages(T, 12, 1.7, grossier=3)
    gravier = np.clip(nuages(T, 13, 0.7, grossier=50) - 1.9, 0, 1)
    png("terre", gris(0.82 + 0.035 * taches + 0.035 * grain + 0.16 * gravier))
    relief("terre", 0.25 * grain + 0.25 * taches + 1.6 * gravier, 0.5)


def feuilles():
    """Un bouquet de feuilles longues et fines qui pendent (type eucalyptus), sur fond transparent."""
    t2, r = 256, np.random.default_rng(21)
    y, x = np.mgrid[0:t2, 0:t2] / t2
    image, plein = np.full((t2, t2, 3), 0.55), np.zeros((t2, t2))
    for _ in range(230):
        a, d = r.uniform(0, 2 * np.pi), 0.40 * r.random() ** 0.6
        cx, cy = 0.5 + d * np.cos(a), 0.5 + d * np.sin(a)
        angle = r.normal(np.pi / 2, 0.6)                    # surtout vers le bas
        dx, dy = x - cx, y - cy
        long, large = dx * np.cos(angle) + dy * np.sin(angle), -dx * np.sin(angle) + dy * np.cos(angle)
        l = r.uniform(0.05, 0.085)
        dedans = np.abs(large) < 0.014 * np.clip(1 - (long / l) ** 2, 0, 1)
        ton = r.uniform(0.62, 1.0)
        image[dedans] = np.array([ton * r.uniform(0.9, 1.0), ton, ton * 0.86])
        plein[dedans] = 1
    fond = image[plein > 0].mean(0)                         # sous le vide, la même couleur : pas de bord clair au loin
    image[plein == 0] = fond
    png("feuilles", np.concatenate([image, plein[..., None]], -1))


def briques():
    """2 m × 2 m : briques cuites à la main, joints en terre."""
    y, x = np.mgrid[0:T, 0:T] / T
    rangs = 24
    rang = np.floor(y * rangs).astype(int)
    u = x * 9 + 0.5 * (rang % 2)
    n = (np.floor(u).astype(int) % 9) + rang * 9
    ton = np.random.default_rng(31).uniform(0.72, 1.0, 9 * rangs)[n]
    joint = (np.minimum(u % 1, 1 - u % 1) / 9 < 0.006) | (np.minimum(y * rangs % 1, 1 - y * rangs % 1) / rangs < 0.005)
    v = np.where(joint, 0.66, ton) + 0.03 * nuages(T, 32, 0.7) + 0.03 * nuages(T, 33, 1.8, grossier=2)
    png("briques", gris(np.clip(v, 0, 1)))


def granite():
    """Grande paroi de granite : longues coulures verticales sombres. Se répète sur les côtés."""
    v = 0.90 + 0.035 * nuages(T, 41, 1.4, (1.6, 0.10), 3) + 0.03 * nuages(T, 42, 1.3)
    png("granite", gris(np.clip(v, 0, 1), (0.97, 0.985, 1.0)))


if __name__ == "__main__":
    t.SORTIE = t.SORTIE.parents[2] / "piste/textures"
    t.SORTIE.mkdir(parents=True, exist_ok=True)
    goudron()
    terre()
    feuilles()
    briques()
    granite()
    for f in sorted(t.SORTIE.glob("*.png")):
        print(f"{f.name} : {f.stat().st_size / 1024:.0f} Ko")
