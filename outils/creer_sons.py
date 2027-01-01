"""Fabrique par calcul le klaxon, le clignotant, les pneus et les freins. Ce ne sont PAS les vrais sons du G6 : à remplacer par un enregistrement.
Usage : .venv/bin/python outils/creer_sons.py

Klaxon : une membrane qui bat, environ 420 fois par seconde (estimé, valeur courante pour un klaxon de scooter),
         avec beaucoup d'harmoniques et la résonance du pavillon. Boucle de 1 s : un nombre entier de battements.
Clignotant : le « clic » du relais qui se ferme, puis le « clac » plus grave quand il s'ouvre.
Pneus : un souffle grave, plus de petits grains de béton. Boucle de 5 s.
Sols : terre, gravier, herbe, sable et boue sous les roues. Même souffle, avec plus ou moins de grave et de petits cailloux.
Vent : un souffle large dans le casque, avec de lentes rafales. Boucle de 6 s.
Freins : les plaquettes qui frottent sur le disque, un souffle plus aigu. Boucle de 3 s. Pas de grincement ajouté.
Choc : le coup sourd du châssis, le plastique qui craque, puis le métal qui tremble. Corps : un coup sourd et mou.
"""
import wave
from pathlib import Path

import numpy as np

SORTIE = Path(__file__).resolve().parents[1] / "jeu/moto/moteur/sons"
COURSE = SORTIE.parents[2] / "modes/course/sons"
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


def souffle(duree, bandes, graine, grains=0, tenue=0.002):
    """Bruit qui boucle sans raccord. bandes : (Hz, largeur en octaves, force). grains : petits chocs par seconde."""
    n = int(HZ * duree)
    alea = np.random.default_rng(graine)
    source = alea.normal(size=n) * 0.05
    if grains:
        ou = alea.integers(0, n, int(grains * duree))
        source[ou] += alea.normal(size=ou.size) * alea.random(ou.size) ** 3 * 4
    f = np.maximum(np.fft.rfftfreq(n, 1 / HZ), 1)
    filtre = sum(g * np.exp(-(np.log2(f / c) / l) ** 2) for c, l, g in bandes)
    filtre = filtre / (1 + 1j * f * 2 * np.pi * tenue / 8)
    son = np.fft.irfft(np.fft.rfft(source) * filtre, n)
    son = np.tanh(son / np.sqrt(np.mean(son ** 2)) * 0.15)
    return son


def vagues(son, graine, nombre, creux):
    """Le bruit monte et descend au hasard, sans casser la boucle. nombre : bosses par boucle ; creux : 0 = régulier, 1 = avec des silences."""
    alea = np.random.default_rng(graine)
    tours = 2 * np.pi * np.arange(son.size) / son.size
    forme = sum(alea.uniform(0.4, 1) * np.sin(k * tours + alea.uniform(0, 6)) for k in alea.integers(nombre // 2, nombre, 6))
    forme = (forme - forme.min()) / (forme.max() - forme.min())
    son = son * (1 - creux + creux * forme ** 2)
    return son * 0.15 / np.sqrt(np.mean(son ** 2))          # tous les sols ont la même force au départ


def choc(duree, coup, craque, metal, graine, mou=1):
    """Un choc. coup : (Hz, tenue, force). craque : (petits bruits, étalés sur s, force). metal : [(Hz, tenue, force)]. mou : étouffe l'aigu."""
    t = np.arange(int(HZ * duree)) / HZ
    alea = np.random.default_rng(graine)
    f, tenue, force = coup
    son = force * np.sin(2 * np.pi * f * tenue * (1 - np.exp(-t / tenue)) + 2 * np.pi * f * 0.5 * t) * np.exp(-t / tenue)      # descend un peu
    nombre, etale, force = craque
    for quand in np.concatenate([[0.0], alea.random(nombre) ** 2 * etale]):
        i = int(quand * HZ)
        k = t[: t.size - i]
        bruit = np.convolve(alea.normal(size=k.size), np.hanning(alea.integers(5, 15) * mou + 2) / (4 * mou ** 0.5), "same")
        son[i:] += force * alea.uniform(0.4, 1.0) * np.exp(-quand / etale) * bruit * np.exp(-k / alea.uniform(0.006, 0.03))
    for f, tenue, force in metal:
        son += force * np.sin(2 * np.pi * f * t + alea.uniform(0, 6)) * np.exp(-t / tenue)
    son *= np.minimum(t / 0.001, 1) * np.minimum((duree - t) / 0.05, 1)
    son = np.tanh(1.6 * son / np.abs(son).max())
    return 0.8 * son / np.abs(son).max()


def bip(frequence, duree):
    """Le signal du feu de départ : une note simple, qui commence et finit en douceur."""
    t = np.arange(int(duree * HZ)) / HZ
    bords = np.clip(np.minimum(t, duree - t) / 0.01, 0, 1)
    return 0.5 * bords * (np.sin(2 * np.pi * frequence * t) + 0.25 * np.sin(4 * np.pi * frequence * t)) / 1.25


def ecrire(nom, son, dossier=SORTIE):
    with wave.open(str(dossier / f"{nom}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(HZ)
        f.writeframes((son * 32767).astype("<i2").tobytes())
    print(f"{nom} : {son.size / HZ:.2f} s, saut de boucle {abs(son[0] - son[-1]):.3f}")


if __name__ == "__main__":
    ecrire("klaxon", klaxon())
    ecrire("clignotant_clic", clic([(2100, 0.006), (3400, 0.004), (900, 0.008)], 0.06, 0.45, 1))
    ecrire("clignotant_clac", clic([(1500, 0.007), (2500, 0.004), (650, 0.010)], 0.07, 0.38, 2))
    ecrire("pneus", souffle(5.0, [(170, 1.0, 1.0), (650, 0.9, 0.45), (1800, 0.8, 0.12)], 3, grains=350))
    ecrire("sol_terre", vagues(souffle(4.0, [(120, 0.9, 1.0), (480, 0.9, 0.6), (1500, 0.8, 0.25)], 41, grains=140), 51, 12, 0.3))
    ecrire("sol_gravier", vagues(souffle(4.0, [(300, 0.9, 0.35), (1300, 0.9, 0.7), (3000, 0.8, 1.0)], 42, grains=260, tenue=0.0006), 52, 24, 0.4))
    ecrire("sol_herbe", vagues(souffle(4.0, [(260, 1.0, 0.2), (2400, 0.9, 0.8), (5200, 0.7, 1.0)], 43, tenue=0.0004), 53, 16, 0.5))
    ecrire("sol_sable", vagues(souffle(4.0, [(95, 0.8, 1.0), (330, 0.9, 0.5), (3200, 0.9, 0.10)], 44), 54, 8, 0.3))
    ecrire("sol_boue", vagues(souffle(4.0, [(150, 0.7, 1.0), (430, 0.5, 0.9), (950, 0.4, 0.5)], 45, grains=30), 55, 22, 0.95))
    vent = souffle(6.0, [(220, 1.3, 1.0), (800, 1.0, 0.55), (2400, 0.9, 0.18)], 9, tenue=0.001)
    tours = 2 * np.pi * np.arange(vent.size) / vent.size             # des tours entiers : la boucle reste sans raccord
    ecrire("vent", vent * (1 + 0.16 * np.sin(3 * tours) + 0.10 * np.sin(7 * tours + 1)))
    ecrire("freins", souffle(3.0, [(1300, 0.7, 0.5), (2600, 0.6, 1.0), (450, 0.8, 0.25)], 4, tenue=0.0005))
    ecrire("crisse", souffle(2.5, [(1050, 0.09, 1.0), (1380, 0.07, 0.6), (2150, 0.12, 0.45), (500, 0.8, 0.12)], 21, tenue=0.0005))
    ecrire("frotte", souffle(2.5, [(3300, 0.5, 1.0), (5600, 0.35, 0.7), (1150, 0.3, 0.45)], 22, grains=900, tenue=0.0004))
    ecrire("choc", choc(0.8, (75, 0.07, 1.0), (14, 0.30, 0.55), [(743, 0.09, 0.16), (1287, 0.12, 0.12), (2341, 0.07, 0.08), (3710, 0.05, 0.05)], 31))
    ecrire("casse", choc(0.45, (410, 0.010, 0.5), (16, 0.16, 1.0), [(2870, 0.05, 0.14), (4630, 0.07, 0.10), (6120, 0.04, 0.06)], 33))
    ecrire("corps", choc(0.4, (58, 0.06, 1.0), (3, 0.08, 0.5), [], 32, mou=6))
    ecrire("bip_rouge", bip(620, 0.18), COURSE)
    ecrire("bip_vert", bip(1240, 0.55), COURSE)
