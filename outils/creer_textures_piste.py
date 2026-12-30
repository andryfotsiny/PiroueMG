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
    png("goudron", gris(0.74 + 0.16 * caillou * (0.4 + clair) + 0.02 * taches - 0.22 * fissure))
    relief("goudron", 1.1 * caillou * (0.5 + 0.5 * clair) - 1.2 * fissure, 0.5)


def terre():
    """4 m × 4 m : terre sèche, sable fin et petits graviers. La couleur est donnée par le jeu."""
    grain, taches = nuages(T, 11, 0.6), nuages(T, 12, 1.7, grossier=3)
    gravier = np.clip(nuages(T, 13, 0.7, grossier=50) - 1.9, 0, 1)
    png("terre", gris(0.82 + 0.035 * taches + 0.035 * grain + 0.16 * gravier))
    relief("terre", 0.25 * grain + 0.25 * taches + 1.6 * gravier, 0.5)


if __name__ == "__main__":
    t.SORTIE = t.SORTIE.parents[2] / "piste/textures"
    t.SORTIE.mkdir(parents=True, exist_ok=True)
    goudron()
    terre()
    for f in sorted(t.SORTIE.glob("*.png")):
        print(f"{f.name} : {f.stat().st_size / 1024:.0f} Ko")
