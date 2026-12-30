"""Lit les positions finales de murs.gd et compte celles qui sont hors de la cour."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parents[1]))
import creer_lieu as c


def dedans(p, contour):
    r = False
    for (x1, y1), (x2, y2) in zip(contour[-1:] + contour[:-1], contour):
        if (y1 > p[1]) != (y2 > p[1]) and p[0] < (x2 - x1) * (p[1] - y1) / (y2 - y1) + x1:
            r = not r
    return r


k = c.CORRECTION_ECHELLE
lignes = [l.split() for l in sys.stdin if l[:1].isdigit()]
dehors = sum(not any(dedans((float(x) / k, float(y) / k), list(s["contour"])) for s in c.SOLS) for _, x, y in lignes)
complet = len({l[0] for l in lignes}) == 144
print("OK   " if complet and not dehors else "ECHEC", len(lignes), "essais de murs,", dehors, "sorties")
