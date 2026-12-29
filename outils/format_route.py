"""Le format de route.json, le même pour toutes les sources (gps, osm, video, invente)."""
import json
import math

SOURCES = ("osm", "gps", "video", "invente")
CHAMPS = {"x", "y", "z", "largeur", "revetement", "source", "reel"}


def point(x, y, z, largeur, revetement, source):
    """Un point de route. x = est, y = nord, z = hauteur, en mètres."""
    return {"x": round(x, 3), "y": round(y, 3), "z": round(z, 3), "largeur": largeur,
            "revetement": revetement, "source": source, "reel": source != "invente"}


def verifier(route):
    """Lève ValueError si la route ne respecte pas le format."""
    points = route.get("points", [])
    if len(points) < 2:
        raise ValueError("il faut au moins 2 points")
    for i, p in enumerate(points):
        if set(p) != CHAMPS:
            raise ValueError(f"point {i} : champs attendus {sorted(CHAMPS)}, trouvés {sorted(p)}")
        if not all(math.isfinite(p[c]) for c in ("x", "y", "z", "largeur")):
            raise ValueError(f"point {i} : nombre invalide")
        if p["largeur"] <= 0:
            raise ValueError(f"point {i} : largeur négative ou nulle")
        if p["source"] not in SOURCES:
            raise ValueError(f"point {i} : source inconnue {p['source']}")
        if p["reel"] != (p["source"] != "invente"):
            raise ValueError(f"point {i} : « reel » ne correspond pas à la source")


def ecrire(chemin, description, origine_gps, points):
    route = {"description": description, "origine_gps": origine_gps, "points": points}
    verifier(route)
    chemin.parent.mkdir(parents=True, exist_ok=True)
    chemin.write_text(json.dumps(route, indent=1, ensure_ascii=False), encoding="utf-8")
