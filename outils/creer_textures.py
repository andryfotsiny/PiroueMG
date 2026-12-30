#!/usr/bin/env python3
"""Crée les matières de la cour (jeu/monde/decor/lieu/textures/) par calcul, sans rien télécharger.

Aucune image réelle n'est copiée : les motifs imitent ce qu'on voit dans les vidéos (béton fissuré,
peinture salie, carreaux cassés, bois, tôle). Chaque image se répète sans raccord visible.
Une texture grise est multipliée par la couleur donnée dans lieu.json. Les carreaux ont leurs couleurs.

Lancer :  .venv/bin/python outils/creer_textures.py
"""
import struct
import zlib
from pathlib import Path

import numpy as np

SORTIE = Path(__file__).resolve().parent.parent / "jeu/monde/decor/lieu/textures"
CARREAUX_BLEUS = ["#5f78ab", "#6f9186", "#93795a", "#a08a6c", "#b9bdb8", "#3b3e42", "#8b7f74", "#7f9a92"]
CARREAUX_ROUGES = ["#8f5a4a", "#a8705c", "#cfc6bc", "#7a4a3e", "#b79a86", "#d6d2ca", "#6b4a42"]
CARREAUX_BLANCS = ["#dcdedd", "#cfd3d3", "#e4e4e0", "#c3c8c9", "#d8d3c6"]
CARREAUX_CLAIRS = ["#2c2d30", "#cfcdc6", "#c4a56a", "#a78c66", "#d8d6d0", "#4a4744", "#b7ad9c"]


def hasard(graine):
    return np.random.default_rng(graine)


def nuages(taille, graine, pente=1.8, etire=(1.0, 1.0), grossier=1.0):
    """Bruit doux qui se répète. `etire` allonge les taches (vertical, horizontal). Résultat : moyenne 0, écart 1."""
    fy = np.fft.fftfreq(taille)[:, None] * taille * etire[0]
    fx = np.fft.fftfreq(taille)[None, :] * taille * etire[1]
    f = np.hypot(fx, fy)
    f[0, 0] = 1.0
    poids = 1.0 / np.maximum(f, grossier) ** pente
    poids[0, 0] = 0.0
    n = np.fft.ifft2(np.fft.fft2(hasard(graine).standard_normal((taille, taille))) * poids).real
    return (n - n.mean()) / n.std()


def cellules(taille, nb, graine, carre=False, desordre=0.8, deforme=None):
    """Découpe l'image en nb × nb morceaux. Renvoie (numéro du morceau, distance au bord, en pixels)."""
    r = hasard(graine)
    pas = taille / nb
    germes = (np.stack(np.meshgrid(np.arange(nb), np.arange(nb), indexing="ij"), -1) + 0.5
              + desordre * (r.random((nb, nb, 2)) - 0.5)) * pas
    y, x = np.mgrid[0:taille, 0:taille].astype(float)
    if deforme is not None:
        y, x = y + deforme[0], x + deforme[1]
    cy, cx = np.floor(y / pas).astype(int), np.floor(x / pas).astype(int)
    d1 = np.full((taille, taille), 1e9)
    d2 = d1.copy()
    numero = np.zeros((taille, taille), int)
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            gy, gx = cy + i, cx + j
            g = germes[gy % nb, gx % nb]
            dy = np.abs(y - g[..., 0] - (gy // nb) * taille)
            dx = np.abs(x - g[..., 1] - (gx // nb) * taille)
            d = np.maximum(dx, dy) if carre else np.hypot(dx, dy)
            proche = d < d1
            d2 = np.where(proche, d1, np.minimum(d2, d))
            numero = np.where(proche, (gy % nb) * nb + gx % nb, numero)
            d1 = np.minimum(d1, d)
    return numero, d2 - d1


def png(nom, image):
    """Écrit une image 0..1 en PNG : 3 couches (couleur) ou 4 (couleur et transparence)."""
    a = (np.clip(image, 0, 1) * 255 + 0.5).astype(np.uint8)
    h, l = a.shape[:2]
    brut = b"".join(b"\0" + a[i].tobytes() for i in range(h))

    def bloc(genre, d):
        return struct.pack(">I", len(d)) + genre + d + struct.pack(">I", zlib.crc32(genre + d))
    (SORTIE / f"{nom}.png").write_bytes(
        b"\x89PNG\r\n\x1a\n" + bloc(b"IHDR", struct.pack(">IIBBBBB", l, h, 8, 2 if a.shape[2] == 3 else 6, 0, 0, 0))
        + bloc(b"IDAT", zlib.compress(brut, 9)) + bloc(b"IEND", b""))


def relief(nom, hauteur, force):
    """Normal map : la direction de la surface en chaque pixel, calculée depuis les creux et les bosses."""
    dx = (np.roll(hauteur, -1, 1) - np.roll(hauteur, 1, 1)) * force
    dy = (np.roll(hauteur, -1, 0) - np.roll(hauteur, 1, 0)) * force
    n = np.stack([-dx, dy, np.ones_like(dx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    png(nom + "_relief", n * 0.5 + 0.5)


def gris(v, teinte=(1.0, 1.0, 1.0)):
    return v[..., None] * np.array(teinte)


def couleur(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])


def beton():
    """4 m × 4 m : taches claires et sombres, grain, longues fissures."""
    t = 1024
    taches, grain = nuages(t, 1, 1.7, grossier=2), nuages(t, 2, 0.5)
    plaques = np.clip(nuages(t, 3, 2.2, grossier=3) - 0.7, 0, 1)
    ondule = [nuages(t, 4, 1.9, grossier=4) * 16, nuages(t, 5, 1.9, grossier=4) * 16]
    _, bord = cellules(t, 5, 6, deforme=ondule)
    _, fin = cellules(t, 11, 8, deforme=[o * 0.8 for o in ondule])
    present = np.clip(nuages(t, 7, 2.0, grossier=2) * 1.5 + 0.2, 0, 1)      # les fissures s'arrêtent par endroits
    fissure = np.clip(1.0 - bord / 2.4, 0, 1) * present
    fissure = np.maximum(fissure, 0.6 * np.clip(1.0 - fin / 1.5, 0, 1) * np.clip(nuages(t, 9, 2.0, grossier=2), 0, 1))
    v = 0.90 + 0.020 * taches + 0.022 * grain + 0.05 * plaques - 0.42 * fissure
    image = gris(v)
    zones = nuages(t, 6, 2.0, grossier=1)                   # comme sur la vidéo : béton bleuté par endroits, sable ailleurs
    image *= 1 - 0.035 * np.clip(zones, 0, 2)[..., None] * np.array([1.0, 0.75, 0.5])
    image *= 1 - 0.025 * np.clip(-zones, 0, 2)[..., None] * np.array([0.0, 0.5, 1.6])
    png("beton", image)
    relief("beton", 0.10 * grain + 0.12 * taches - 2.2 * fissure + 0.5 * plaques, 0.55)


def peinture():
    """3 m × 3 m : coulures verticales légères et enduit un peu bosselé."""
    t = 512
    coulures, taches = nuages(t, 11, 1.5, (4.0, 0.6), 2), nuages(t, 12, 1.8, grossier=2)
    grain = nuages(t, 13, 0.6)
    png("peinture", gris(0.91 + 0.018 * coulures + 0.012 * taches + 0.012 * grain))
    relief("peinture", 0.12 * grain + 0.5 * taches, 0.45)


def carreaux(nom, palette, graine):
    """1,6 m × 1,6 m : morceaux de carreaux cassés, avec joints de ciment."""
    t = 512
    numero, bord = cellules(t, 13, graine, carre=True, desordre=0.75)
    r = hasard(graine + 1)
    teintes = np.array([couleur(c) for c in palette])[r.integers(0, len(palette), 13 * 13)]
    teintes = teintes * r.uniform(0.88, 1.08, (13 * 13, 1))
    joint = np.clip((4.0 - bord) / 2.0, 0, 1)[..., None]
    image = teintes[numero] * (1 + 0.05 * nuages(t, graine + 2, 1.2))[..., None]
    png(nom, image * (1 - joint) + couleur("#8d897f") * joint)
    relief(nom, -1.6 * joint[..., 0] + 0.05 * nuages(t, graine + 3, 1.0), 0.6)


def bois():
    """1 m × 1 m : fibres verticales."""
    t = 256
    fibres = nuages(t, 31, 1.2, (12.0, 0.8), 2)
    png("bois", gris(0.88 + 0.06 * fibres))
    relief("bois", 0.6 * fibres, 0.5)


def bois_ecaille():
    """1 m × 1 m, en couleur : peinture rouge partie par plaques sur du bois gris clair. Fibres verticales."""
    t = 256
    fibres = nuages(t, 33, 1.2, (12.0, 0.8), 2)
    nu = gris(0.68 + 0.06 * fibres + 0.04 * nuages(t, 35, 1.0), (1.0, 0.97, 0.94))
    peint = (0.92 + 0.05 * fibres)[..., None] * couleur("#8a4442")
    reste = np.clip((nuages(t, 34, 1.2, (2.2, 0.8), 5) + 0.35 * fibres - 0.95) * 4, 0, 1)
    png("bois_ecaille", nu * (1 - reste[..., None]) + peint * reste[..., None])
    relief("bois_ecaille", 0.5 * fibres + 0.8 * reste, 0.5)


def porte_ecaillee():
    """1 m × 1 m, en couleur : vieille peinture violette qui part en longues plaques blanches."""
    t = 256
    fibres = nuages(t, 36, 1.2, (12.0, 0.8), 2)
    peint = (0.95 + 0.05 * fibres)[..., None] * couleur("#5d4347")
    nu = gris(0.70 + 0.05 * fibres, (1.0, 0.98, 0.98))
    parti = np.clip((nuages(t, 37, 1.3, (3.0, 0.7), 4) + 0.3 * fibres - 0.85) * 6, 0, 1)
    png("porte_ecaillee", peint * (1 - parti[..., None]) + nu * parti[..., None])
    relief("porte_ecaillee", 0.5 * fibres - 0.8 * parti, 0.5)


def beton_rouge():
    """4 m × 4 m, en couleur : peinture rouge usée sur le béton du passage, rose par endroits, partie par plaques."""
    t = 512
    n = nuages(t, 75, 1.7, grossier=2)
    grain = nuages(t, 76, 0.6)
    use = np.clip((nuages(t, 77, 1.6, grossier=3) + 0.25 * grain - 0.55) * 1.3, 0, 0.85)[..., None]
    peint = (0.96 + 0.05 * n + 0.03 * grain)[..., None] * couleur("#af9791")
    nu = (0.95 + 0.05 * grain)[..., None] * couleur("#aaa69d")
    _, bord = cellules(t, 4, 78, desordre=0.9, deforme=(9 * nuages(t, 79, 1.6), 9 * nuages(t, 80, 1.6)))
    fente = np.clip(1 - bord / 1.1, 0, 1) * (nuages(t, 86, 1.6) > 0.3)
    png("beton_rouge", (peint * (1 - use) + nu * use) * (1 - 0.45 * fente[..., None]))
    relief("beton_rouge", 0.5 * grain - 0.5 * use[..., 0] - 2.0 * fente, 0.5)


def tole():
    """0,8 m × 0,8 m : 10 ondulations, qui descendent le long de la pente."""
    t = 256
    onde = np.tile(np.sin(np.arange(t) / t * 2 * np.pi * 10), (t, 1))
    png("tole", gris(0.88 + 0.07 * onde + 0.035 * nuages(t, 41, 1.6)))
    relief("tole", 4.0 * onde, 0.5)


def coulure():
    """Traînée noire d'humidité : plus forte en haut, elle s'efface vers le bas et sur les côtés."""
    t = 256
    x = np.linspace(-1, 1, t)[None, :]
    y = np.linspace(0, 1, t)[:, None]
    force = np.clip(1.15 - np.abs(x) * (1.15 + 0.6 * y), 0, 1) * np.clip((1 - y) * 2.0, 0, 1) * np.clip(y * 12, 0, 1)
    alpha = np.clip(force * (1.15 + 0.30 * nuages(t, 51, 1.3, (5.0, 0.7), 2) + 0.15 * nuages(t, 52, 1.0)), 0, 0.85)
    png("coulure", np.concatenate([np.ones((t, t, 3)) * couleur("#2e2c26"), alpha[..., None]], -1))


def moisi():
    """Moisissure sur le crépi : points noirs serrés au milieu, jaune-vert autour, bords perdus."""
    t = 256
    r = np.hypot(*np.meshgrid(np.linspace(-1, 1, t), np.linspace(-1, 1, t)))
    fond = np.clip(1.0 - r ** 1.6 + 0.30 * nuages(t, 53, 1.5, grossier=3), 0, 1) * np.clip((1 - r) * 5, 0, 1)
    points = np.clip((nuages(t, 54, 0.9, grossier=6) + 1.6 * fond - 1.0) * 1.2, 0, 1) * fond
    noir, jaune = couleur("#2b2a22"), couleur("#8a7a45")
    alpha = np.clip(0.30 * fond + 0.62 * points, 0, 0.85)
    png("moisi", np.concatenate([jaune + (noir - jaune) * np.clip(points * 1.8, 0, 1)[..., None], alpha[..., None]], -1))


def beton_casse():
    """Dessus du béton parti par plaques : plaques claires au bord net et ombré, trous gris et miettes au milieu."""
    t = 1024
    y, x = np.mgrid[0:t, 0:t] / t * 2 - 1
    r = np.hypot(x, y)
    ondule = [nuages(t, 71, 1.7, grossier=4) * 22, nuages(t, 72, 1.7, grossier=4) * 22]
    numero, bord = cellules(t, 7, 74, desordre=1.0, deforme=ondule)
    tirage = hasard(77).random(int(numero.max()) + 1)[numero]
    garde = tirage > 0.42 + 0.55 * r ** 3                       # moins de plaques vers les bords
    plaque = np.clip((bord - 9) / 3, 0, 1) * garde
    ombre = np.clip(np.roll(plaque, (5, 4), (0, 1)) - plaque, 0, 1)    # petite marche : ombre d'un seul côté
    creux = np.clip((nuages(t, 78, 1.5, grossier=5) - 0.7 - 1.3 * r ** 4) * 5, 0, 1) * (1 - plaque)
    miettes = np.clip(nuages(t, 79, 0.5, grossier=90) - 2.1, 0, 1) * np.clip(creux + 0.25, 0, 1) * (r < 0.95)
    grain = nuages(t, 73, 0.6)
    v = 0.64 + 0.07 * (tirage - 0.5) + 0.02 * grain
    v = v * (1 - creux) + (0.50 + 0.07 * grain) * creux - 0.45 * ombre - 0.35 * miettes
    alpha = np.maximum.reduce([0.50 * plaque, 0.65 * creux, 0.75 * ombre, 0.9 * np.clip(miettes * 2, 0, 1)])
    png("beton_casse", np.concatenate([gris(v, (1.0, 0.98, 0.93)), alpha[..., None]], -1))


def trait_blanc():
    """Trait de peinture blanche en arc, un peu effacé, devant la petite porte."""
    t = 256
    y, x = np.mgrid[0:t, 0:t] / t
    d = np.abs(np.hypot((x - 1.0) / 0.93, (y - 0.0) / 0.90) - 1.0 - 0.012 * nuages(t, 101, 2.0, grossier=2))
    use = np.clip(nuages(t, 102, 1.2, grossier=4) * 0.6 + 1.1, 0.15, 1)
    png("trait_blanc", np.concatenate([gris(0.86 + 0 * x), (np.clip((0.022 - d) * 90, 0, 0.85) * use)[..., None]], -1))


def sable():
    """Sable orange étalé : dense au milieu, quelques graviers, bords perdus."""
    t = 512
    r = np.hypot(*np.meshgrid(np.linspace(-1, 1, t), np.linspace(-1, 1, t)))
    dense = np.clip(0.62 + 0.30 * nuages(t, 81, 1.7, grossier=3) + 0.10 * nuages(t, 82, 0.5) - 0.9 * r ** 2, 0, 0.62)
    gravier = np.clip(nuages(t, 83, 0.7, grossier=60) - 2.6, 0, 1) * (r < 0.85)
    image = gris(0.66 + 0.04 * nuages(t, 84, 0.5), (1.0, 0.89, 0.77)) * (1 - 0.5 * gravier[..., None])
    png("sable", np.concatenate([image, np.maximum(dense, 0.8 * gravier)[..., None]], -1))


def ecaille():
    """Peinture partie d'une porte : éclats blancs allongés, plus nombreux au milieu et en bas."""
    t = 256
    y, x = np.mgrid[0:t, 0:t] / t * 2 - 1
    n = nuages(t, 91, 1.3, (0.6, 1.5), 5) + 0.6 * y - 1.4 * np.abs(x) ** 3 - 1.2 * np.abs(y) ** 6
    png("ecaille", np.concatenate([gris(0.80 + 0.04 * nuages(t, 92, 1.0)), np.clip((n - 0.95) * 6, 0, 0.9)[..., None]], -1))


def balustres():
    """3 balustres tournés, blancs, devant un fond sombre. Hauteur de l'image = hauteur du panneau."""
    t = 256
    y, x = np.mgrid[0:t, 0:t] / t
    u = np.abs((x * 3) % 1 - 0.5) * 2
    profil = 0.42 + 0.26 * np.exp(-((y - 0.68) / 0.14) ** 2) + 0.12 * np.exp(-((y - 0.25) / 0.10) ** 2)
    profil = np.where((y < 0.09) | (y > 0.91), 0.80, profil)
    dedans = np.clip((profil - u) * 14, 0, 1)
    rond = np.sqrt(np.clip(1 - (u / profil) ** 2, 0, 1))
    png("balustres", gris(0.16 + dedans * (0.42 + 0.40 * rond)))
    relief("balustres", rond * 9 * dedans, 0.5)


def claustra():
    """Panneau ajouré : losanges blancs et trous sombres."""
    t = 256
    y, x = np.mgrid[0:t, 0:t] / t * 5
    d = np.abs((x + y) % 1 - 0.5) + np.abs((x - y) % 1 - 0.5)
    trou = np.clip((0.44 - d) * 12, 0, 1)
    png("claustra", gris(0.96 - 0.74 * trou))
    relief("claustra", -5.0 * trou, 0.5)


def ciel():
    """Nuages blancs de beau temps, comme le jour des vidéos. L'image fait le tour de l'horizon."""
    n = nuages(1024, 61, 1.9, (0.8, 1.4), 14)[:512]
    n[-64:] = n[-64:] * np.linspace(1, 0, 64)[:, None]
    couvert = np.clip((n - 0.35) * 1.3, 0, 1) ** 0.8
    ombre = 0.80 + 0.12 * np.clip(nuages(1024, 62, 1.6, (0.8, 1.4), 12)[:512], -1, 1.6)
    png("ciel", np.concatenate([gris(ombre), couvert[..., None]], -1))


if __name__ == "__main__":
    SORTIE.mkdir(parents=True, exist_ok=True)
    beton()
    peinture()
    carreaux("carreaux_bleus", CARREAUX_BLEUS, 21)
    carreaux("carreaux_clairs", CARREAUX_CLAIRS, 25)
    carreaux("carreaux_rouges", CARREAUX_ROUGES, 29)
    carreaux("carreaux_blancs", CARREAUX_BLANCS, 27)
    bois()
    bois_ecaille()
    porte_ecaillee()
    beton_rouge()
    tole()
    coulure()
    moisi()
    beton_casse()
    sable()
    ecaille()
    trait_blanc()
    balustres()
    claustra()
    ciel()
    for f in sorted(SORTIE.glob("*.png")):
        print(f"{f.name} : {f.stat().st_size / 1024:.0f} Ko")
