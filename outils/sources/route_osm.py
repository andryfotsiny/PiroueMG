"""Extrait les 5 premiers km de la RN7 (OpenStreetMap) et leur altitude (Copernicus DEM, 30 m).

Lit et écrit seulement dans donnees/route_5km/ (jamais sur GitHub). Rien n'est inventé : ce qui manque reste vide.
    .venv/bin/python outils/sources/route_osm.py
"""
import collections
import json
import math

import numpy as np

D = "donnees/route_5km/"
LONGUEUR = 5000.0
PAS = 10.0            # un point d'altitude tous les 10 m
LISSAGE = 60.0        # écart-type du lissage : deux mailles de l'altitude
BORD = 50.0           # « au bord de la route »
MAILLE = 1 / 3600
NORD_DU_MORCEAU = -21 - 1024 * MAILLE


def charger():
    return json.load(open(D + "osm.json", encoding="utf-8"))["elements"], np.load(D + "altitude.npy")


def chaine(elements, depart, vers_est=True):
    """Met bout à bout les morceaux de N 7, du point le plus proche de `depart` vers l'est."""
    bouts = [e for e in elements if e["type"] == "way" and e.get("tags", {}).get("ref") == "N 7"]
    voisins, place, tags = collections.defaultdict(list), {}, {}
    for w in bouts:
        for n, g in zip(w["nodes"], w["geometry"]):
            place[n] = (g["lat"], g["lon"])
        for a, b in zip(w["nodes"], w["nodes"][1:]):
            voisins[a].append(b); voisins[b].append(a)
            tags[a, b] = tags[b, a] = (w["id"], w["tags"])
    assert all(len(v) <= 2 for v in voisins.values()), "la route se sépare : à regarder"
    n = min(place, key=lambda k: math.hypot(place[k][0] - depart[0], (place[k][1] - depart[1]) * .93))
    suite, avant = [n], None
    prochain = max(voisins[n], key=lambda k: place[k][1])
    while prochain is not None:
        avant = suite[-1]; suite.append(prochain)
        prochain = next((k for k in voisins[prochain] if k != avant), None)
    return [place[k] for k in suite], [tags[a, b] for a, b in zip(suite, suite[1:])], suite


def metres(lat, lon, o):
    return ((lon - o[1]) * 111320 * math.cos(math.radians(o[0])), (lat - o[0]) * 110750)


def altitude(z, lat, lon):
    l, c = (NORD_DU_MORCEAU - lat) / MAILLE, (lon - 47) / MAILLE
    i, j = int(l), int(c); u, v = l - i, c - j
    return float(z[i, j] * (1-u) * (1-v) + z[i+1, j] * u * (1-v) + z[i, j+1] * (1-u) * v + z[i+1, j+1] * u * v)


def lisser(y):
    k = np.arange(-int(3 * LISSAGE / PAS), int(3 * LISSAGE / PAS) + 1) * PAS
    p = np.exp(-.5 * (k / LISSAGE) ** 2); n = len(k) // 2
    bords = np.concatenate([2 * y[0] - y[n:0:-1], y, 2 * y[-1] - y[-2:-n-2:-1]])      # les bouts gardent leur pente
    return np.convolve(bords, p / p.sum(), "valid")


def proche(p, P, S):
    """(distance à la route, km, côté) du point p ; côté : D = droite en roulant vers Ambalakely."""
    a, b = P[:-1], P[1:]; d = b - a; L2 = (d ** 2).sum(1)
    t = np.clip(((p - a) * d).sum(1) / L2, 0, 1); q = a + d * t[:, None]; r = np.hypot(*(p - q).T); i = int(r.argmin())
    croix = d[i, 0] * (p - a[i])[1] - d[i, 1] * (p - a[i])[0]
    return float(r[i]), float(S[i] + t[i] * math.sqrt(L2[i])), "G" if croix > 0 else "D"


def extraire():
    el, z = charger()
    s = next(e for e in el if e.get("tags", {}).get("name") == "Efitrano Fanjakana Ampopoka")["bounds"]
    depart = ((s["minlat"] + s["maxlat"]) / 2, (s["minlon"] + s["maxlon"]) / 2)
    geo, tags, noeuds = chaine(el, depart)
    o = geo[0]; P = np.array([metres(*g, o) for g in geo]); S = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
    m = np.arange(0, LONGUEUR + PAS + 600, PAS); m = m[m <= S[-1]]      # un peu plus loin, pour bien lisser la fin
    lat = np.interp(m, S, [g[0] for g in geo]); lon = np.interp(m, S, [g[1] for g in geo])
    brut = np.array([altitude(z, a, b) for a, b in zip(lat, lon)]); sol = brut.copy()
    for (_, g), s0, s1 in zip(tags, S, S[1:]):          # le satellite voit la rivière, pas le tablier : droite d'un bout à l'autre
        if g.get("bridge"):
            d0, d1 = s0 - 30, s1 + 30; dans = (m > d0) & (m < d1); sol[dans] = np.interp(m[dans], [d0, d1], np.interp([d0, d1], m, brut))
    doux = lisser(sol)
    return dict(el=el, z=z, geo=geo, tags=tags, noeuds=noeuds, o=o, P=P, S=S, m=m, brut=brut, doux=doux, depart=depart)


if __name__ == "__main__":
    r = extraire(); P, S, m = r["P"], r["S"], r["m"]; k = m <= LONGUEUR
    pente = np.gradient(r["doux"], PAS) * 100
    fin = [float(np.interp(LONGUEUR, S, P[:, i])) for i in (0, 1)]
    print("route totale lue %.0f m ; points OSM dans 5 km : %d ; écart moyen %.0f m, max %.0f m" % (S[-1], (S <= LONGUEUR).sum(), np.diff(S[S <= LONGUEUR]).mean(), np.diff(S[S <= LONGUEUR]).max()))
    print("arrivée à %.0f m du départ à vol d'oiseau" % math.hypot(*fin))
    print("altitude brute %.0f à %.0f ; lissée %.0f à %.0f ; pente max +%.1f %% %.1f %% ; brute-lissée max %.1f m" % (r["brut"][k].min(), r["brut"][k].max(), r["doux"][k].min(), r["doux"][k].max(), pente[k].max(), pente[k].min(), abs(r["brut"] - r["doux"])[k].max()))
    print("montée %.0f m, descente %.0f m" % (np.diff(r["doux"][k]).clip(0).sum(), -np.diff(r["doux"][k]).clip(None, 0).sum()))
    for e in r["el"]:
        if e.get("tags", {}).get("name") in ("Ambalakely", "Hotel Ambalakely") and "lat" in e:
            print(e["tags"], "%.0f m, km %.2f" % proche(np.array(metres(e["lat"], e["lon"], r["o"])), P, S)[:2])

    # Ce qu'OpenStreetMap montre, tous les 500 m
    T = [collections.defaultdict(list) for _ in range(10)]
    def ajouter(q, quoi, texte):
        if 0 <= q < LONGUEUR: T[int(q // 500)][quoi].append(texte)
    route = set(r["noeuds"])
    for e in r["el"]:
        t = e.get("tags", {})
        if e["type"] == "node":
            g = [(e["lat"], e["lon"])]
        elif "geometry" in e:
            g = [(q["lat"], q["lon"]) for q in e["geometry"] if q]
        else:
            continue
        Q = np.array([metres(*q, r["o"]) for q in g])
        if "building" in t:
            d, q, c = proche(Q.mean(0), P, S)
            if d < BORD: ajouter(q, "maisons " + c, d)
            if d < BORD: ajouter(q, "types", (t["building"], t.get("building:levels"), t.get("name")))
        elif "highway" in t and e["type"] == "way" and t.get("ref") != "N 7":
            for n, p in zip(e["nodes"], Q):
                if n in route: d, q, c = proche(p, P, S); ajouter(q, "croisements", (round(q), t["highway"], t.get("name")))
        elif e["type"] == "way" and any(x in t for x in ("landuse", "natural", "waterway", "barrier", "leisure", "amenity")):
            quoi = next(x + "=" + t[x] for x in ("landuse", "natural", "waterway", "barrier", "leisure", "amenity") if x in t)
            fins = [np.linspace(a, b, max(2, int(np.hypot(*(b - a)) // 15) + 2)) for a, b in zip(Q, Q[1:])]
            vus = [proche(p, P, S) for p in (np.concatenate(fins) if fins else Q)]
            for i in range(10):
                w = [v for v in vus if i * 500 <= v[1] < (i + 1) * 500 and v[0] < 100]
                if w: v = min(w); T[i]["zones"].append((quoi, round(v[0]), round(v[1]), v[2], t.get("crop") or t.get("name")))
        elif e["type"] == "node" and ("shop" in t or "amenity" in t or "place" in t or t.get("natural") == "tree" or "power" in t or "highway" in t):
            d, q, c = proche(Q[0], P, S)
            if d < 60: ajouter(q, "points", (next(x + "=" + t[x] for x in ("shop", "amenity", "place", "natural", "power", "highway") if x in t), round(q), c, t.get("name")))
    for (a, b), (_, t), s0, s1 in zip(zip(r["noeuds"], r["noeuds"][1:]), r["tags"], S, S[1:]):
        if t.get("bridge"): ajouter(s0, "ponts", (round(s0), round(s1 - s0, 1)))
    for i, x in enumerate(T):
        j = (m >= i * 500) & (m <= i * 500 + 500)
        print("\n== %d-%d m | altitude %.0f -> %.0f, pente %.1f à %.1f %%" % (i*500, i*500+500, r["doux"][j][0], r["doux"][j][-1], pente[j].min(), pente[j].max()))
        print(" maisons G", len(x["maisons G"]), "D", len(x["maisons D"]), collections.Counter(str(q) for q in x["types"]).most_common(4))
        for q in ("ponts", "croisements", "zones", "points"): print(" ", q, x[q])
    cap = np.degrees(np.unwrap(np.arctan2(*np.diff(P, axis=0).T[::-1]))); mi = (S[1:] + S[:-1]) / 2
    json.dump({"source": "© les contributeurs d'OpenStreetMap (ODbL) ; altitude Copernicus DEM GLO-30", "depart": "Ampopoka, au bord de la RN7",
               "x_y_m": P[S <= LONGUEUR + 200].round(2).tolist(), "distance_m": S[S <= LONGUEUR + 200].round(2).tolist(),
               "altitude": {"pas_m": PAS, "brute": r["brut"][k].round(2).tolist(), "lissee": r["doux"][k].round(2).tolist()},
               "largeur": None, "revetement": "asphalt"}, open(D + "route_extraite.json", "w"), ensure_ascii=False)
