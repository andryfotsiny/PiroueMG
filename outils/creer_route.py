#!/usr/bin/env python3
"""Crée jeu/donnees/route.json à partir du GPS (donnees/test2/gps.csv).

Étapes :
  1. lat/lon  ->  mètres (x = est, y = nord), origine = 1er point GPS
  2. lissage de la trace (le GPS tremble de ~4 m)
  3. re-découpage en points tous les 1 m
  4. prolongement INVENTÉ : ligne droite + 2 virages ("reel": false)

Lancer :  python3 -I outils/creer_route.py
"""
import csv
import json
import math
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent
GPS_CSV = RACINE / "donnees" / "test2" / "gps.csv"
SORTIE = RACINE / "jeu" / "donnees" / "route.json"

PAS_M = 1.0              # distance entre deux points de la route
LARGEUR_ROUTE_M = 6.0
FENETRE_LISSAGE = 7      # nb de points GPS moyennés (impair)

# Partie inventée : (type, longueur_m, angle_deg, rayon_m)
#   "droit"  : ligne droite de longueur_m
#   "virage" : angle_deg > 0 = gauche, < 0 = droite, sur un arc de rayon_m
PARTIE_INVENTEE = [
    ("droit", 120.0, 0.0, 0.0),
    ("virage", 0.0, +70.0, 60.0),    # virage 1 : à gauche
    ("droit", 100.0, 0.0, 0.0),
    ("virage", 0.0, -80.0, 70.0),    # virage 2 : à droite
    ("droit", 200.0, 0.0, 0.0),
]


def lire_gps():
    with open(GPS_CSV, newline="", encoding="utf-8") as f:
        lignes = list(csv.DictReader(f))
    lat0 = float(lignes[0]["latitude"])
    lon0 = float(lignes[0]["longitude"])
    r = 6371000.0
    pts = []
    for l in lignes:
        x = math.radians(float(l["longitude"]) - lon0) * math.cos(math.radians(lat0)) * r
        y = math.radians(float(l["latitude"]) - lat0) * r
        pts.append((x, y))
    return pts, lat0, lon0


def lisser(pts, fenetre):
    """Moyenne glissante ; la fenêtre rétrécit sur les bords."""
    demi = fenetre // 2
    res = []
    for i in range(len(pts)):
        k = min(demi, i, len(pts) - 1 - i)
        seg = pts[i - k:i + k + 1]
        res.append((sum(p[0] for p in seg) / len(seg), sum(p[1] for p in seg) / len(seg)))
    return res


def redecouper(pts, pas):
    """Points régulièrement espacés de `pas` mètres le long de la trace."""
    res = [pts[0]]
    reste = pas
    for a, b in zip(pts, pts[1:]):
        d = math.dist(a, b)
        pos = 0.0
        while d - pos >= reste:
            pos += reste
            t = pos / d
            res.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
            reste = pas
        reste -= d - pos
    return res


def cap(a, b):
    """Direction de a vers b, en radians (0 = est, pi/2 = nord)."""
    return math.atan2(b[1] - a[1], b[0] - a[0])


def prolonger(reel):
    """Ajoute la partie inventée à la suite du dernier point réel."""
    # direction de sortie = moyenne sur les ~8 derniers mètres réels
    h = cap(reel[-9], reel[-1])
    x, y = reel[-1]
    inv = []
    for genre, longueur, angle, rayon in PARTIE_INVENTEE:
        if genre == "droit":
            for _ in range(int(longueur / PAS_M)):
                x += math.cos(h) * PAS_M
                y += math.sin(h) * PAS_M
                inv.append((x, y))
        else:
            total = math.radians(abs(angle))
            sens = 1 if angle > 0 else -1
            n = max(1, int(round(total * rayon / PAS_M)))
            dh = sens * total / n
            for _ in range(n):
                h += dh / 2
                x += math.cos(h) * PAS_M
                y += math.sin(h) * PAS_M
                h += dh / 2
                inv.append((x, y))
    return inv


def main():
    brut, lat0, lon0 = lire_gps()
    lisse = lisser(brut, FENETRE_LISSAGE)
    reel = redecouper(lisse, PAS_M)
    inv = prolonger(reel)

    points = [{"x": round(x, 3), "y": round(y, 3), "reel": True} for x, y in reel]
    points += [{"x": round(x, 3), "y": round(y, 3), "reel": False} for x, y in inv]

    # contrôle : plus grand changement de direction entre deux segments voisins
    pts = [(p["x"], p["y"]) for p in points]
    caps = [cap(a, b) for a, b in zip(pts, pts[1:])]
    sauts = [abs((c2 - c1 + math.pi) % (2 * math.pi) - math.pi) for c1, c2 in zip(caps, caps[1:])]

    donnees = {
        "description": "Route PiroueMG. x = est (m), y = nord (m), origine = 1er point GPS. "
                       "reel=true : issu du GPS ; reel=false : INVENTE (prolongement).",
        "origine_gps": {"latitude": lat0, "longitude": lon0},
        "pas_m": PAS_M,
        "largeur_route_m": LARGEUR_ROUTE_M,
        "nb_points_reels": len(reel),
        "nb_points_inventes": len(inv),
        "points": points,
    }
    SORTIE.parent.mkdir(parents=True, exist_ok=True)
    SORTIE.write_text(json.dumps(donnees, indent=1), encoding="utf-8")

    print(f"écrit : {SORTIE}")
    print(f"partie réelle   : {len(reel)} points (~{len(reel) * PAS_M:.0f} m)")
    print(f"partie inventée : {len(inv)} points (~{len(inv) * PAS_M:.0f} m)")
    print(f"changement de direction max entre 2 points voisins : {math.degrees(max(sauts)):.1f}°")
    print(f"point de départ : (0, 0) ; point d'arrivée : ({pts[-1][0]:.0f}, {pts[-1][1]:.0f})")


if __name__ == "__main__":
    main()
