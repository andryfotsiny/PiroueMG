"""Le tout premier son du moteur, calculé, gardé pour les échappements de gros calibre (atelier, étape 1C).
Usage : .venv/bin/python outils/creer_son_gros_calibre.py [dossier]        (sinon : jeu/moto/moteur/sons)

Tout est calculé : ce n'est PAS un vrai échappement enregistré. Un cylindre, quatre temps : une explosion tous les
deux tours. Mêmes régimes que les boucles du vrai G6 (decouper_sons.py), pour que le jeu puisse passer de l'un à l'autre.
"""
import sys
import wave
from pathlib import Path

import numpy as np

SORTIE = Path(__file__).resolve().parents[1] / "jeu/moto/moteur/sons"
HZ = 32000
TOURS = (2000, 3000, 5000, 7200)           # mêmes valeurs que dans son_moteur.gd
DUREE = 7.0                                # s
POINTS, ESSAIS = 480, 32                   # points par explosion, décalages essayés par boucle
FORCES = {2000: 0.13, 3000: 0.15, 5000: 0.19, 7200: 0.24}      # aussi fort que le vrai : le jeu règle ensuite le bruit du pot
hasard = np.random.default_rng(6)


def filtrer(son, gain):
    """Filtre en boucle : la fin se raccorde au début. `gain` : fonction fréquence -> force."""
    f = np.fft.rfftfreq(len(son), 1 / HZ)
    return np.fft.irfft(np.fft.rfft(son) * gain(f), len(son))


def bosse(f, centre, largeur):
    return 1 / (1 + ((f - centre) / largeur) ** 2)


def egal(son, force):
    return son / np.sqrt(np.mean(son ** 2)) * force


def boucle(tours):
    cycle = round(120 / tours * HZ)                          # comme decouper_sons.py : même longueur, au point près
    cycles = round(DUREE * HZ / cycle)
    n = cycle * cycles
    vite = min(max((tours - 1700) / 5800, 0), 1)             # 0 au ralenti, 1 en haut
    temps = np.arange(n)
    choc, soupapes = np.zeros(n), np.zeros(n)
    irregulier = 0.035 * (1 - vite) + 0.006                  # le ralenti est moins régulier
    chute = 0.0065 - 0.0035 * vite
    for i in range(cycles):
        debut = (i + hasard.normal(0, irregulier)) * cycle
        force = 1 + hasard.normal(0, 0.16 * (1 - vite) + 0.05)
        t = ((temps - debut) % n) / HZ                       # secondes depuis l'explosion
        choc += force * (1 - np.exp(-t / 0.0007)) * np.exp(-t / chute)
        for part, f in ((0.31, 0.7), (0.56, 1.0)):           # soupapes : deux petits clics par cycle
            soupapes += f * np.exp(-((temps - debut - part * cycle) % n) / HZ / 0.0012)
    bruit = hasard.normal(0, 1, n)
    # Résonances du tuyau, aigus étouffés. Peu de graves : un téléphone ne sait pas les jouer
    coupe = 1500 + 1700 * vite
    pot = lambda f: (f / (f + 600)) ** 2 * (0.55 + 1.5 * bosse(f, 96, 34) + 1.3 * bosse(f, 205, 45) + 1.5 * bosse(f, 390, 90)
                                            + 1.3 * bosse(f, 760, 160) + 0.7 * bosse(f, 1350, 260)) / (1 + (f / coupe) ** 2)
    son = egal(filtrer(choc - choc.mean(), pot), 1.0)
    son += egal(filtrer(bruit * choc, lambda f: bosse(f, 420, 330) / (1 + (f / 2600) ** 2)), 0.22 + 0.10 * vite)
    son += egal(filtrer(bruit * soupapes, lambda f: bosse(f, 3100, 900)), 0.09)
    # Ventilateur et courroie : souffle régulier, plus fort quand ça tourne vite
    son += egal(filtrer(hasard.normal(0, 1, n), lambda f: bosse(f, 900 + 900 * vite, 700) * (f > 150)), 0.03 + 0.13 * vite)
    son += (0.008 + 0.028 * vite) * np.sin(2 * np.pi * round(tours / 60 * 11 * n / HZ) * temps / n)      # onze pales
    return egal(np.tanh(egal(son, 0.25) * 2.6), FORCES[tours])      # les pointes arrondies : plus fort sans grésiller


def une_explosion(son, tours):
    """L'explosion moyenne, ramenée à POINTS points : ce qui se répète, sans le souffle."""
    cycle = round(120 / tours * HZ)
    moyenne = son.reshape(-1, cycle).mean(0)
    return np.interp(np.arange(POINTS) * cycle / POINTS, np.arange(cycle + 1), np.append(moyenne, moyenne[0]))


def lire(tours):
    with wave.open(str(SORTIE / f"moteur_{tours}.wav")) as w:
        return np.frombuffer(w.readframes(-1), "<i2") / 32768


def caler(gros, vrais):
    """Le jeu joue plusieurs boucles ensemble. Si leurs explosions ne tombent pas au même moment, elles se gomment et le
    son faiblit. On essaie tous les décalages, et on garde ceux où le mélange reste le plus fort, dans le pire des cas."""
    v = np.array([une_explosion(x, t) for t, x in zip(TOURS, vrais)])
    g = np.array([une_explosion(x, t) for t, x in zip(TOURS, gros)])
    seul = lambda x: np.mean(x ** 2, axis=-1)
    pas = POINTS // ESSAIS
    tournes = np.array([[np.roll(x, k * pas) for k in range(ESSAIS)] for x in g])
    croise = [[tournes[i] @ tournes[i + 1].T / POINTS for i in range(3)], [[tournes[i] @ v[j] / POINTS for j in range(4)] for i in range(4)]]
    d = np.meshgrid(*[np.arange(ESSAIS)] * 4, indexing="ij")
    pire = np.full(d[0].shape, 9.0)
    for i in range(3):                                       # entre deux boucles voisines ...
        for place in np.linspace(0, np.pi / 2, 7):
            for part in np.linspace(0, np.pi / 2, 5)[1:]:    # ... et entre le vrai son et le gros
                a, b, c, s = np.cos(place), np.sin(place), np.cos(part), np.sin(part)
                vrai = (a * a * seul(v[i]) + b * b * seul(v[i + 1]) + 2 * a * b * np.mean(v[i] * v[i + 1])) * c * c
                ensemble = vrai + s * s * (a * a * seul(g[i]) + b * b * seul(g[i + 1]) + 2 * a * b * croise[0][i][d[i], d[i + 1]])
                for x, m in ((a, i), (b, i + 1)):
                    for y, n in ((a, i), (b, i + 1)):
                        ensemble = ensemble + 2 * s * c * x * y * croise[1][m][n][d[m]]
                attendu = c * c * (a * a * seul(v[i]) + b * b * seul(v[i + 1])) + s * s * (a * a * seul(g[i]) + b * b * seul(g[i + 1]))
                pire = np.minimum(pire, ensemble / attendu)
    choix = np.unravel_index(int(pire.argmax()), pire.shape)
    print(f"calage : force dans le pire mélange {10 * np.log10(max(pire[0, 0, 0, 0], 1e-3)):.1f} dB avant, {10 * np.log10(pire.max()):.1f} dB après")
    return [np.roll(x, round(k / ESSAIS * 120 / t * HZ)) for x, k, t in zip(gros, choix, TOURS)]


if __name__ == "__main__":
    dossier = Path(sys.argv[1]) if len(sys.argv) > 1 else SORTIE
    dossier.mkdir(parents=True, exist_ok=True)
    for tours, son in zip(TOURS, caler([boucle(t) for t in TOURS], [lire(t) for t in TOURS])):
        assert np.abs(son).max() < 1, tours
        with wave.open(str(dossier / f"gros_{tours}.wav"), "wb") as w:
            w.setparams((1, 2, HZ, 0, "NONE", ""))
            w.writeframes((son * 32767).astype("<i2").tobytes())
