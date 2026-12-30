"""Fabrique par calcul le klaxon et le clignotant. Ce ne sont PAS les vrais sons du G6 : à remplacer par un enregistrement.
Usage : .venv/bin/python outils/creer_sons.py

Klaxon : une membrane qui bat, environ 420 fois par seconde (estimé, valeur courante pour un klaxon de scooter),
         avec beaucoup d'harmoniques et la résonance du pavillon. Boucle de 1 s : un nombre entier de battements.
Clignotant : le « clic » du relais qui se ferme, puis le « clac » plus grave quand il s'ouvre.
"""
import wave
from pathlib import Path

import numpy as np

SORTIE = Path(__file__).resolve().parents[1] / "jeu/moto/moteur/sons"
HZ = 32000
NOTE = 420                                 # battements par seconde
RESONANCES = [(1250, 380, 1.0), (2600, 600, 0.8), (3900, 900, 0.35)]      # Hz, largeur, force


def klaxon():
    t = np.arange(HZ) / HZ
    alea = np.random.default_rng(6)
    son = np.zeros(HZ)
    for k in range(1, int(HZ * 0.45 / NOTE)):
        f = k * NOTE
        force = 0.25 / k + sum(g * np.exp(-((f - c) / l) ** 2) for c, l, g in RESONANCES) / k ** 0.35
        son += force * np.sin(2 * np.pi * f * t + alea.uniform(0, 2 * np.pi))
    son *= 1 + 0.05 * np.sin(2 * np.pi * 7 * t) + 0.03 * np.sin(2 * np.pi * 23 * t)       # il tremble un peu
    son = np.tanh(1.4 * son / np.abs(son).max())
    return 0.5 * son / np.abs(son).max()


def clic(frequences, duree, force, graine):
    t = np.arange(int(HZ * duree)) / HZ
    alea = np.random.default_rng(graine)
    son = 0.5 * alea.normal(size=t.size) * np.exp(-t / 0.0012)                  # le choc du contact
    for f, tenue in frequences:                                                # la boîte en plastique résonne
        son += np.sin(2 * np.pi * f * t) * np.exp(-t / tenue)
    son *= np.minimum(t / 0.0003, 1) * np.minimum((duree - t) / 0.01, 1)
    return force * son / np.abs(son).max()


def ecrire(nom, son):
    with wave.open(str(SORTIE / f"{nom}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(HZ)
        f.writeframes((son * 32767).astype("<i2").tobytes())
    print(f"{nom} : {son.size / HZ:.2f} s, saut de boucle {abs(son[0] - son[-1]):.3f}")


if __name__ == "__main__":
    ecrire("klaxon", klaxon())
    ecrire("clignotant_clic", clic([(2100, 0.006), (3400, 0.004), (900, 0.008)], 0.06, 0.45, 1))
    ecrire("clignotant_clac", clic([(1500, 0.007), (2500, 0.004), (650, 0.010)], 0.07, 0.38, 2))
