#!/usr/bin/env python3
"""Crée jeu/donnees/route.json : trace GPS de donnees/test2, puis prolongement INVENTÉ.

Route d'essai du prototype. ATTENTION : elle remplace le parcours de la cour. Pour revenir à la cour,
lancer outils/creer_lieu.py.
Lancer :  python3 outils/creer_route.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import format_route
from sources import gps, invente

RACINE = Path(__file__).resolve().parent.parent
GPS_CSV = RACINE / "donnees" / "test2" / "gps.csv"
SORTIE = RACINE / "jeu" / "donnees" / "route.json"

PAS_M = 1.0              # distance entre deux points de la route
LARGEUR_M = 6.0
REVETEMENT = "bitume"
FENETRE_LISSAGE = 7      # nombre de points GPS moyennés (impair)
PARTIE_INVENTEE = [
    ("droit", 120.0),
    ("virage", +70.0, 60.0),    # à gauche
    ("droit", 100.0),
    ("virage", -80.0, 70.0),    # à droite
    ("droit", 200.0),
]


def construire():
    """Renvoie (origine_gps, points au format route.json). Hauteur z = 0 : route d'essai plate."""
    brut, lat0, lon0 = gps.lire_gps(GPS_CSV)
    reel = gps.redecouper(gps.lisser(brut, FENETRE_LISSAGE), PAS_M)
    suite = invente.prolonger(reel, PARTIE_INVENTEE, PAS_M)
    points = [format_route.point(x, y, 0.0, LARGEUR_M, REVETEMENT, "gps") for x, y in reel]
    points += [format_route.point(x, y, 0.0, LARGEUR_M, REVETEMENT, "invente") for x, y in suite]
    return {"latitude": lat0, "longitude": lon0}, points


def main():
    origine, points = construire()
    format_route.ecrire(SORTIE, "x = est, y = nord, z = hauteur (m). reel=false : INVENTÉ.", origine, points)
    n = sum(p["reel"] for p in points)
    print(f"écrit : {SORTIE}\npoints réels : {n} ; points inventés : {len(points) - n}")


if __name__ == "__main__":
    main()
