"""Source « gps » : transforme un gps.csv du collecteur en trace propre, en mètres."""
import csv
import math

RAYON_TERRE_M = 6371000.0


def latlon_vers_metres(lat, lon, lat0, lon0):
    """Position en mètres par rapport à (lat0, lon0) : x = est, y = nord.

    Valable pour quelques dizaines de km autour de l'origine.
    """
    x = math.radians(lon - lon0) * math.cos(math.radians(lat0)) * RAYON_TERRE_M
    y = math.radians(lat - lat0) * RAYON_TERRE_M
    return x, y


def lire_gps(chemin):
    """Renvoie (points en mètres, lat0, lon0). L'origine est le premier point."""
    with open(chemin, newline="", encoding="utf-8") as f:
        lignes = list(csv.DictReader(f))
    if not lignes:
        raise ValueError(f"aucune position dans {chemin}")
    lat0 = float(lignes[0]["latitude"])
    lon0 = float(lignes[0]["longitude"])
    pts = [latlon_vers_metres(float(l["latitude"]), float(l["longitude"]), lat0, lon0) for l in lignes]
    return pts, lat0, lon0


def lisser(pts, fenetre):
    """Moyenne glissante ; la fenêtre rétrécit sur les bords, donc les extrémités ne bougent pas."""
    demi = fenetre // 2
    res = []
    for i in range(len(pts)):
        k = min(demi, i, len(pts) - 1 - i)
        seg = pts[i - k:i + k + 1]
        res.append((sum(p[0] for p in seg) / len(seg), sum(p[1] for p in seg) / len(seg)))
    return res


def redecouper(pts, pas):
    """Points espacés de `pas` mètres le long de la trace."""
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
