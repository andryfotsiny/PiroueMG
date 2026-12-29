"""Source « invente » : prolonge une trace avec des droites et des virages imaginaires."""
import math


def cap(a, b):
    """Direction de a vers b, en radians (0 = est, pi/2 = nord)."""
    return math.atan2(b[1] - a[1], b[0] - a[0])


def prolonger(pts, morceaux, pas):
    """Points à ajouter après `pts`.

    morceaux : liste de ("droit", longueur_m) ou ("virage", angle_deg, rayon_m), angle > 0 = gauche.
    """
    h = cap(pts[max(0, len(pts) - 9)], pts[-1])   # direction moyenne des derniers mètres
    x, y = pts[-1]
    res = []
    for m in morceaux:
        if m[0] == "droit":
            n, dh = int(m[1] / pas), 0.0
        elif m[0] == "virage":
            total = math.radians(m[1])
            n = max(1, round(abs(total) * m[2] / pas))
            dh = total / n
        else:
            raise ValueError(f"morceau inconnu : {m[0]}")
        for _ in range(n):
            h += dh / 2
            x += math.cos(h) * pas
            y += math.sin(h) * pas
            h += dh / 2
            res.append((x, y))
    return res
