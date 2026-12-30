"""Tire les boucles du moteur de l'enregistrement du vrai G6 de Michel (donnees/moto/son_g6.mp4, jamais publié).
Usage : .venv/bin/python outils/decouper_sons.py          (il faut ffmpeg)

1. On mesure les tours du moteur à chaque instant (une explosion tous les deux tours).
2. On étire le son pour que les tours restent fixes, même quand le vrai moteur accélérait.
3. On superpose au hasard des morceaux de quelques explosions : les bruits étrangers s'effacent, et la boucle
   dure 7 s sans motif qui revient.
"""
import subprocess
import wave
from pathlib import Path

import numpy as np

RACINE = Path(__file__).resolve().parents[1]
SOURCE = RACINE / "donnees/moto/son_g6.mp4"
SORTIE = RACINE / "jeu/moto/moteur/sons"
HZ = 32000
PAS = 0.01                                 # s entre deux mesures des tours
DUREE = 7.0
GRAIN = 4                                  # explosions par morceau
# tours de la boucle -> (moments de l'enregistrement en secondes, force)
BOUCLES = {
    2000: ([(3.2, 7.4)], 0.13),
    3000: ([(12.95, 13.75), (17.45, 18.3)], 0.15),
    5000: ([(11.9, 12.75), (16.35, 17.1)], 0.19),
    7200: ([(9.2, 11.3), (14.9, 15.8)], 0.24),
}
DEMARREUR = (2.06, 3.15)
# Explosions par seconde lues sur le spectre (secondes, valeur) : empêche de se tromper d'octave.
GUIDE = [(2.9, 17.5), (4, 19.6), (5, 19), (6, 17.4), (7.4, 16.6), (8, 45), (8.5, 55), (9.5, 60.5), (10, 59), (11, 60.6),
         (11.5, 56), (12, 51.3), (12.5, 42.6), (13, 29), (13.5, 25.3), (14, 21.1), (14.5, 55), (15, 59), (15.5, 60.5),
         (16, 56), (16.5, 51.3), (17, 41.7), (17.5, 29.4), (18, 23.3), (18.6, 20)]
hasard = np.random.default_rng(6)


def lire():
    brut = subprocess.run(["ffmpeg", "-v", "error", "-i", str(SOURCE), "-vn", "-ac", "1", "-ar", str(HZ), "-f", "f32le", "-"],
                          capture_output=True, check=True).stdout
    son = np.frombuffer(brut, "<f4").astype(float)
    f = np.fft.rfftfreq(len(son), 1 / HZ)                   # sans le grondement très grave du micro
    return np.fft.irfft(np.fft.rfft(son) * (f / (f + 45)) ** 2, len(son))


def mesurer(son):
    """Explosions par seconde, tous les PAS. On garde le chemin le plus régulier (Viterbi)."""
    temps = np.arange(2.9, len(son) / HZ - 0.25, PAS)
    guide = np.interp(temps, *zip(*GUIDE))
    ecarts = np.linspace(-0.16, 0.16, 81)
    notes = np.zeros((len(temps), len(ecarts)))
    for i, t in enumerate(temps):
        demi = 2.2 / guide[i]
        a = son[int((t - demi) * HZ):int((t + demi) * HZ)]
        a = (a - a.mean()) * np.hanning(len(a))
        c = np.fft.irfft(np.abs(np.fft.rfft(a, 32768)) ** 2)
        for m, poids in ((1, 1.0), (2, 0.5)):
            notes[i] += poids * np.interp(m * HZ / (guide[i] * (1 + ecarts)), np.arange(16384), c[:16384]) / c[0]
    cout = 6.0 * np.abs(ecarts[:, None] - ecarts[None, :])
    total, retour = notes[0], []
    for n in notes[1:]:
        choix = total[None, :] - cout
        retour.append(choix.argmax(1))
        total = choix.max(1) + n
    k = [int(total.argmax())]
    for r in reversed(retour):
        k.append(int(r[k[-1]]))
    f = guide * (1 + ecarts[k[::-1]])
    lisse = np.hanning(9) / np.hanning(9).sum()
    return temps, np.convolve(np.pad(f, 4, "edge"), lisse, "valid")


def etirer(son, temps, f, debut, fin, periode):
    """Rejoue le morceau pour qu'il y ait exactement `periode` points entre deux explosions."""
    instants = np.arange(debut, fin, 1 / HZ)
    phase = np.concatenate([[0], np.cumsum(np.interp(instants, temps, f))[:-1]]) / HZ
    voulus = np.arange(0, int(phase[-1] * periode)) / periode
    quand = np.interp(voulus, phase, instants) * HZ
    return np.interp(quand, np.arange(len(son)), son)


def adoucir(son):
    """Un peu moins d'aigus : ils fatiguent vite l'oreille."""
    f = np.fft.rfftfreq(len(son), 1 / HZ)
    return np.fft.irfft(np.fft.rfft(son) * (0.35 + 0.65 / (1 + (f / 1300) ** 2)), len(son))


def meilleur_depart(p, d, modele, large):
    """Déplace d de moins de `large` points pour que les explosions tombent comme dans le modèle."""
    n = len(modele)
    bas, haut = max(0, d - large), min(len(p) - n, d + large)
    scores = [np.dot(p[k:k + n], modele) / (np.linalg.norm(p[k:k + n]) + 1e-9) for k in range(bas, haut)]
    k = int(np.argmax(scores))
    return bas + k, scores[k] / np.linalg.norm(modele)


def choisir_grains(pieces, n, large):
    """Tous les morceaux de GRAIN explosions, bien calés. Ceux qui ont un bruit étranger (choc, voix) sont écartés."""
    long = n * GRAIN
    modele = pieces[0][len(pieces[0]) // 2:][:long]
    for _ in range(3):                                      # le modèle devient la moyenne des morceaux
        grains = []
        for p in pieces:
            for d in range(0, len(p) - long - 1, n // 2):
                k, note = meilleur_depart(p, d, modele, n // 2 if _ == 0 else large)
                g = p[k:k + long]
                grains.append((note, g / np.sqrt(np.mean(g ** 2))))
        grains.sort(key=lambda x: -x[0])
        garde = [g for _note, g in grains[:max(8, int(len(grains) * 0.7))]]
        modele = np.mean(garde, axis=0)
    creux = [np.abs(g).max() for g in garde]                # un clic dépasse nettement les explosions normales
    return [g for g, c in zip(garde, creux) if c < 1.35 * np.median(creux)]


def assembler(pieces, periode):
    """Une explosion après l'autre, chacune faite de GRAIN morceaux superposés : le moteur, qui se répète,
    reste ; les bruits de hasard s'effacent. Nombre entier d'explosions : les boucles restent calées entre elles."""
    n = int(round(periode))
    grains = choisir_grains(pieces, n, max(2, n // 12))
    nombre = round(DUREE * HZ / n)
    fenetre = np.hanning(n * GRAIN + 1)[:-1]
    sortie = np.zeros(n * nombre)
    recents = []
    for i in [*range(nombre)] * 3:                          # trois couches : le hasard s'efface encore mieux
        libres = [k for k in range(len(grains)) if k not in recents]
        k = int(hasard.choice(libres))
        recents = (recents + [k])[-max(1, len(grains) // 2):]
        ou = (np.arange(n * GRAIN) + i * n) % len(sortie)
        np.add.at(sortie, ou, grains[k] * fenetre)
    explosion = np.abs(sortie).reshape(nombre, n).mean(0)
    explosion = np.fft.irfft(np.fft.rfft(explosion) * (np.arange(n // 2 + 1) < 4), n)
    return np.roll(sortie, -int(np.argmax(explosion))), len(grains)     # l'explosion tombe au tout début


def regulier(x, periode):
    """1 = toutes les explosions tombent juste."""
    x = x - x.mean()
    c = np.fft.irfft(np.abs(np.fft.rfft(x, 2 * len(x))) ** 2)
    return round(float(c[int(periode * 0.97):int(periode * 1.03)].max() / c[0]), 2)


def ecrire(nom, son):
    assert np.abs(son).max() < 1, (nom, np.abs(son).max())
    with wave.open(str(SORTIE / nom), "wb") as w:
        w.setparams((1, 2, HZ, 0, "NONE", ""))
        w.writeframes((son * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    SORTIE.mkdir(parents=True, exist_ok=True)
    son = lire()
    temps, f = mesurer(son)
    for tours, (moments, force) in BOUCLES.items():
        periode = 120 / tours * HZ
        pieces = [etirer(son, temps, f, a, b, periode) for a, b in moments]
        boucle, nombre = assembler(pieces, periode)
        boucle = adoucir(boucle)
        boucle = np.tanh(boucle / np.sqrt(np.mean(boucle ** 2)) * force)
        ecrire(f"moteur_{tours}.wav", boucle)
        vus = [f"{np.interp(a, temps, f) * 120:.0f} à {np.interp(b, temps, f) * 120:.0f}" for a, b in moments]
        print(f"{tours} tours : {len(boucle) / HZ:.2f} s, sommet {np.abs(boucle).max():.2f}, tours d'origine {vus}, "
              f"régularité {[regulier(p, periode) for p in pieces]}, boucle {regulier(boucle, periode)}, {nombre} morceaux")
    d = son[int(DEMARREUR[0] * HZ):int(DEMARREUR[1] * HZ)].copy()
    t = np.arange(len(d)) / HZ
    d *= np.minimum(1, t / 0.01) * np.minimum(1, (t[-1] - t) / 0.35)
    ecrire("demarreur.wav", np.tanh(adoucir(d)))
