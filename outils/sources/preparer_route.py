"""Prépare la RN7 pour le jeu : jeu/donnees/route_rn7.json, tout en mètres, sans latitude ni longitude.

Route : tracé d'OpenStreetMap, coins juste arrondis. Hauteur : Copernicus DEM lissé, ponts tirés tout droit.
Relief : une grille fine autour de la route, une grille large pour l'horizon. Hauteur 0 = le départ.
    .venv/bin/python outils/sources/preparer_route.py
"""
import json
import math

import numpy as np
from decor_route import Decor
from route_osm import LONGUEUR, MAILLE, NORD_DU_MORCEAU, altitude, chaine, charger, extraire, metres

SORTIE = "jeu/donnees/route_rn7.json"
DECOR = "jeu/donnees/route_rn7_decor.json"
CASES = 25            # cases de 10 m par morceau de sol, comme dans route_reelle_3d.gd
PAS = 3.0             # m entre deux points : un trait de la ligne du milieu
MARGE = 90.0          # m de route avant le départ et après l'arrivée
ARRONDI = 9.0         # m : adoucit les coins du tracé
LARGEUR = 6.0         # estimée : absente d'OpenStreetMap ; Michel a lu 5 à 6 m (Banque mondiale, document non vérifié)
LARGEUR_VILLAGE = 7.0 # estimée, choisie par Michel
VILLAGES = [(-MARGE, 700.0), (3380.0, 3600.0), (4080.0, 4400.0)]     # m après le départ : là où les maisons d'OpenStreetMap touchent la route
PASSAGE = 40.0        # m pour passer d'une largeur à l'autre, avant et après le village
PLATEAU, PENTE = 16.0, 60.0          # m : le sol suit la route, puis rejoint l'altitude
SOUS_ROUTE = 0.12     # m : le sol passe juste sous le goudron
FINE, AUTOUR = 10.0, 320.0
LARGE = 125.0
HORIZON = (-6000.0, 10500.0, -6500.0, 7500.0)


def flou(y, sigma):
    n = int(3 * sigma) + 1
    p = np.exp(-.5 * (np.arange(-n, n + 1) / sigma) ** 2); p /= p.sum()
    y = np.concatenate([2 * y[0] - y[n:0:-1], y, 2 * y[-1] - y[-2:-n - 2:-1]])
    return np.convolve(y, p, "valid")


def grille(z, o, xs, ys):
    """Altitude de tous les points (x, y), d'un coup."""
    lon = o[1] + xs / (111320 * math.cos(math.radians(o[0]))); lat = o[0] + ys / 110750
    l, c = (NORD_DU_MORCEAU - lat) / MAILLE, (lon - 47) / MAILLE
    L, C = np.meshgrid(l, c, indexing="ij"); i, j = L.astype(int), C.astype(int); u, v = L - i, C - j
    return z[i, j] * (1-u) * (1-v) + z[i+1, j] * u * (1-v) + z[i, j+1] * (1-u) * v + z[i+1, j+1] * u * v


def preparer():
    r = extraire(); el, z = charger(); o = r["o"]
    # le même chemin, mais commencé plus à l'ouest : la route existe aussi derrière le départ
    geo, tags, noeuds = chaine(el, (o[0], o[1] - .004)); P = np.array([metres(*g, o) for g in geo])
    S = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))]); S -= S[noeuds.index(r["noeuds"][0])]
    assert S[0] < -MARGE - 30, "pas assez de route avant le départ"
    s = np.arange(-MARGE, LONGUEUR + MARGE + .1, PAS)
    large = np.arange(s[0] - 60, s[-1] + 60.1, PAS); k = slice(20, 20 + len(s))
    ligne = np.stack([np.interp(large, S, P[:, i]) for i in (0, 1)], 1)
    doux = np.stack([flou(ligne[:, i], ARRONDI / PAS) for i in (0, 1)], 1)
    ecart = np.hypot(*(doux - ligne)[k].T).max()
    lat, lon = o[0] + ligne[:, 1] / 110750, o[1] + ligne[:, 0] / (111320 * math.cos(math.radians(o[0])))
    sol = np.array([altitude(z, a, b) for a, b in zip(lat, lon)]); ponts = []
    for (_, t), s0, s1 in zip(tags, S, S[1:]):
        if t.get("bridge") and s[0] < s0 < s[-1]:
            d0, d1 = s0 - 30, s1 + 30; dans = (large > d0) & (large < d1)
            sol[dans] = np.interp(large[dans], [d0, d1], np.interp([d0, d1], large, sol)); ponts.append((s0, s1))
    h = flou(sol, 60 / PAS)[k]; Q = doux[k]; zero = float(np.interp(0, s, h))
    z2 = z.copy()
    for axe in (0, 1): z2 = np.apply_along_axis(lambda y: flou(y, 1.0), axe, z2)
    xs = np.arange(math.floor((Q[:, 0].min() - AUTOUR) / FINE) * FINE, Q[:, 0].max() + AUTOUR, FINE)
    ys = np.arange(math.floor((Q[:, 1].min() - AUTOUR) / FINE) * FINE, Q[:, 1].max() + AUTOUR, FINE)
    G = grille(z2, o, xs, ys); X, Y = np.meshgrid(xs, ys); D = np.empty_like(G); I = np.empty(G.shape, int)
    for j in range(len(ys)):
        d = np.hypot(X[j][:, None] - Q[:, 0], Y[j][:, None] - Q[:, 1]); I[j] = d.argmin(1); D[j] = d.min(1)
    t = np.clip((D - PLATEAU) / (PENTE - PLATEAU), 0, 1); t = t * t * (3 - 2 * t)
    F = (h[I] - SOUS_ROUTE) * (1 - t) + G * t
    sur_pont = np.zeros(F.shape, bool)
    for s0, s1 in ponts:
        sous = (s[I] > s0 + 1) & (s[I] < s1 - 1) & (D < PENTE); F[sous] = np.minimum(G, h[I] - 2.5)[sous]; sur_pont |= sous
    decor = Decor(el, lambda a, b: metres(a, b, o), Q, xs, ys, D, sur_pont); F = decor.tout(F, G)
    lx, ly = np.arange(HORIZON[0], HORIZON[1] + 1, LARGE), np.arange(HORIZON[2], HORIZON[3] + 1, LARGE); H = grille(z2, o, lx, ly)
    for j, y in enumerate(ly):          # sous la grille fine, l'horizon passe toujours plus bas
        for i, x in enumerate(lx):
            if xs[0] <= x <= xs[-1] and ys[0] <= y <= ys[-1]:
                H[j, i] = F[(abs(ys - y) <= LARGE)][:, abs(xs - x) <= LARGE].min() - 1.0
    cm = lambda A: np.round((A - zero) * 100).astype(int).ravel().tolist()
    pose = lambda gx, gy, pas, A: {"x0": float(gx[0]), "y0": float(gy[0]), "pas": pas, "colonnes": len(gx), "lignes": len(gy), "cm": cm(A)}
    ind = lambda d: int(round((d - s[0]) / PAS))
    json.dump({
        "source": "osm", "credit": "© les contributeurs d'OpenStreetMap",
        "credit_altitude": "Copernicus DEM GLO-30 © DLR 2010-2014, © Airbus 2014-2018, fourni par l'UE et l'ESA",
        "revetement": "goudron", "largeur": LARGEUR, "largeur_village": LARGEUR_VILLAGE,
        "villages": [[ind(a), ind(b)] for a, b in VILLAGES], "passage": PASSAGE, "largeur_precision": "estimée", "hauteur_ponts": "estimée",
        "pas": PAS, "depart": ind(0), "arrivee": ind(LONGUEUR), "ponts": [[ind(a), ind(b)] for a, b in ponts],
        "points": [[round(float(a), 2), round(float(b), 2), round(float(c - zero), 3)] for (a, b), c in zip(Q, h)],
        "relief": pose(xs, ys, FINE, F) | {"sols": "".join(map(str, decor.sol.ravel()))}, "horizon": pose(lx, ly, LARGE, H)}, open(SORTIE, "w"), ensure_ascii=False, separators=(",", ":"))
    json.dump({"credit": "© les contributeurs d'OpenStreetMap", "estime": "sorte et hauteur des maisons, place de chaque arbre, buissons, largeur des chemins et des ruisseaux, bornes et poteaux",
               "morceaux": decor.ranger(CASES, zero)}, open(DECOR, "w"), ensure_ascii=False, separators=(",", ":"))
    print(dict(decor.compte), "cases d'eau", len(decor.cases), "chemins", sum(len(v[2]) for v in decor.voies))
    pas = np.hypot(*np.diff(Q, axis=0).T); cap = np.unwrap(np.arctan2(*np.diff(Q, axis=0).T[::-1])); courbe = abs(np.diff(cap)) / PAS
    print("points %d, écart au tracé %.2f m au plus, longueur %.0f m, virage le plus serré %.0f m de rayon" % (len(Q), ecart, pas[ind(0):ind(LONGUEUR)].sum(), 1 / courbe.max()))
    print("pente %.1f à %.1f %%, hauteur %.1f à %.1f m ; relief %s, horizon %s, monts jusqu'à %.0f m" % (np.diff(h).min() / PAS * 100, np.diff(h).max() / PAS * 100, h.min() - zero, h.max() - zero, G.shape, H.shape, H.max() - zero))
    for s0, s1 in ponts:
        a, b = ind(s0), ind(s1); print("pont %d-%d : %.1f m au-dessus du sol" % (s0, s1, max(h[i] - F[abs(ys - Q[i, 1]).argmin(), abs(xs - Q[i, 0]).argmin()] for i in range(a, b))))

    ecrire_cartes(Q[ind(0):ind(LONGUEUR) + 1], h[ind(0):ind(LONGUEUR) + 1] - zero, pas[ind(0):ind(LONGUEUR)].sum())


def ecrire_cartes(Q, h, longueur):
    """Les petits dessins de la page « choisis ta carte »."""
    cour = [[p["x"], p["y"]] for p in json.load(open("jeu/donnees/route.json"))["points"]]
    droite = lambda m: {"id": "piste_%d" % m, "nom": "PISTE %d M" % m, "info": "Droite et plate", "scene": "res://modes/course/course.tscn",
                        "piste": m, "longueur": m, "trace": [[0, 0], [0, m]]}
    rn7 = {"id": "rn7", "nom": "ROUTE RN7", "info": "D'Ampopoka vers Ambalakely", "scene": "res://modes/balade/route_rn7.tscn", "longueur": round(float(longueur)),
           "trace": Q[::25].round(1).tolist() + [Q[-1].round(1).tolist()], "profil": h[::25].round(1).tolist()}
    m = sum(math.dist(a, b) for a, b in zip(cour, cour[1:]))
    json.dump({"credit": "RN7 : © les contributeurs d'OpenStreetMap. Hauteurs : Copernicus DEM GLO-30, © DLR 2010-2014, © Airbus 2014-2018, fourni par l'UE et l'ESA.",
               "balade": [{"id": "cour", "nom": "MA COUR", "info": "Du passage au garage", "scene": "res://modes/balade/balade.tscn", "longueur": round(m), "trace": cour}, rn7],
               "course": [droite(300), droite(500), rn7 | {"info": "Chrono pas encore prêt", "bientot": True}]},
              open("jeu/donnees/cartes.json", "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    preparer()
