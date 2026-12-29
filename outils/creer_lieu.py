#!/usr/bin/env python3
"""Crée jeu/donnees/lieu.json (la cour) et docs/plan_cour.svg (plan vu de dessus, à valider).

Les positions ci-dessous ont été relevées dans le modèle COLMAP des deux vidéos.
x = est, y = nord, en mètres. La cour est considérée comme plate (z = 0).

L'échelle vient d'une mesure : les 2 portes du garage font 5 m. Si une nouvelle mesure montre que
tout est trop petit ou trop grand, il suffit de changer CORRECTION_ECHELLE et de relancer.

Lancer :  python3 outils/creer_lieu.py
"""
import json
import math
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent
CORRECTION_ECHELLE = 1.0

# Couleurs brutes, à régler à l'étape 4 en comparant avec la vidéo (voir INVENTAIRE_COUR.md)
CREME, BRUN, ROSE, VERT, VIF = "#c9b79a", "#2c2826", "#b4506c", "#86bfa8", "#8fb552"
NOIR, BOIS, ROUGE, BETON, BLANC = "#24272c", "#4f3b39", "#6e3230", "#aba8a3", "#cfd2d6"
MAISON_ROUGE, CARREAUX, BEIGE = "#4a2328", "#8d8f94", "#c4b08c"


def mur(nom, a, b, hauteur, couleur, bas=None, precision="estimé", ouvertures=(), epaisseur=0.2):
    """bas = (hauteur, couleur) du soubassement peint."""
    return {"nom": nom, "a": a, "b": b, "hauteur": hauteur, "epaisseur": epaisseur, "couleur": couleur,
            "bas": {"hauteur": bas[0], "couleur": bas[1]} if bas else None,
            "ouvertures": list(ouvertures), "source": "video", "precision": precision}


def ouverture(genre, debut, largeur, bas, haut, couleur, precision="estimé"):
    """debut = distance depuis le point a du mur ; bas et haut = hauteurs au-dessus du sol."""
    return {"type": genre, "debut": debut, "largeur": largeur, "bas": bas, "haut": haut,
            "couleur": couleur, "precision": precision}


def volume(nom, contour, haut, couleur, bas=0.0, groupe="objet"):
    return {"nom": nom, "contour": contour, "bas": bas, "haut": haut, "couleur": couleur,
            "groupe": groupe, "source": "video", "precision": "estimé"}


MURS = [
    # Garage : les 2 portes et le pilier entre elles font 5 m (mesuré)
    mur("Garage", (-6.31, -5.34), (-11.73, -3.64), 2.6, VERT, (1.32, ROSE), "mesuré", [
        ouverture("porte_garage", 0.40, 2.10, 0.0, 2.04, NOIR, "estimé"),
        ouverture("porte_garage_grille", 2.84, 2.58, 0.0, 1.94, NOIR, "estimé")]),
    mur("Portail", (-10.60, 1.25), (-9.75, 4.60), 1.45, NOIR, epaisseur=0.06),
    mur("Petite porte du portail", (-9.45, 5.30), (-8.50, 6.00), 1.45, NOIR, epaisseur=0.06),
    mur("Mur beige", (-8.40, 6.10), (-7.85, 11.30), 3.3, BEIGE, (1.15, ROSE)),
    mur("Mur d'enclos", (-7.85, 11.25), (-1.60, 10.95), 2.3, VERT, (1.2, ROSE)),
    mur("Mur beige du bac", (-12.60, -3.90), (-11.70, 0.70), 3.3, BEIGE),
    # Maison B
    mur("Maison B, pignon", (-1.55, 11.00), (-2.15, 7.40), 4.5, VERT, (1.31, BRUN), ouvertures=[
        ouverture("porte", 1.35, 0.55, 0.0, 1.78, BOIS),
        ouverture("fenetre", 0.90, 0.20, 0.83, 1.8, BOIS),
        ouverture("fenetre", 2.28, 0.20, 0.83, 1.8, BOIS)]),
    mur("Maison B, long mur", (-2.15, 7.40), (5.95, 5.70), 2.9, CREME, (1.36, BRUN), ouvertures=[
        ouverture("porte", 1.53, 0.75, 0.0, 1.8, BOIS),
        ouverture("fenetre", 4.70, 0.46, 1.36, 1.9, BRUN),
        ouverture("porte", 5.56, 0.95, 0.0, 1.8, BOIS),
        ouverture("fenetre", 7.45, 0.40, 1.4, 1.87, BRUN)]),
    # Maison A
    mur("Maison A, côté cour", (5.40, 2.20), (-2.40, 5.00), 5.0, CREME, (0.95, BRUN), ouvertures=[
        ouverture("porte", 4.40, 0.80, 0.1, 1.9, BOIS)]),
    mur("Maison A, sous le porche", (-2.00, 3.60), (-5.10, -3.90), 2.5, VIF, (0.95, BRUN), ouvertures=[
        ouverture("fenetre", 1.0, 1.1, 0.95, 1.85, BLANC)]),
    mur("Maison A, côté passage", (1.00, -8.80), (5.40, 2.20), 5.0, CREME, (0.90, BRUN), ouvertures=[
        ouverture("fenetre", 1.90, 0.80, 0.9, 1.9, BOIS),
        ouverture("porte", 6.60, 0.90, 0.2, 1.95, BOIS),
        ouverture("porte", 8.40, 0.90, 0.2, 1.95, BOIS),
        ouverture("fenetre", 10.60, 0.70, 0.95, 1.9, BOIS)]),
    # Passage et cour du linge
    mur("Muret rouge du passage", (1.85, -10.90), (5.75, -2.50), 0.95, ROUGE, epaisseur=0.3),
    mur("Muret rouge derrière l'abri", (6.85, -2.95), (8.35, 1.75), 1.0, ROUGE, epaisseur=0.3),
    mur("Muret rouge de la cour du linge", (8.35, 1.75), (10.30, 7.40), 1.0, ROUGE, epaisseur=0.3),
    mur("Mur du fond du passage", (2.05, -11.00), (0.30, -9.95), 2.4, BLANC, ouvertures=[
        ouverture("porte", 0.54, 0.60, 0.0, 1.65, BOIS)]),
]

VOLUMES = [
    volume("Niches à chien", [(-7.75, 8.10), (-6.95, 8.05), (-6.70, 10.60), (-7.50, 10.70)], 1.0, BOIS),
    volume("Muret rose arrondi", [(-8.40, 5.90), (-8.00, 5.95), (-7.75, 6.60), (-7.65, 8.10), (-8.20, 8.10)],
           0.97, ROSE),
    volume("Pilier gauche du portail", [(-11.0, 0.70), (-10.5, 0.60), (-10.4, 1.10), (-10.9, 1.20)], 2.9, BLANC),
    volume("Pilier droit du portail", [(-9.85, 4.75), (-9.35, 4.65), (-9.25, 5.15), (-9.75, 5.25)], 2.9, BLANC),
    volume("Bac rose", [(-11.45, -3.70), (-10.85, 0.60), (-11.75, 0.75), (-12.55, -3.40)], 1.0, ROSE),
    volume("Porche, sol", [(-2.39, 5.45), (-3.83, 2.91), (-4.64, 1.63), (-6.25, -2.39), (-6.40, -3.40),
                           (-5.10, -3.90), (-2.00, 3.60)], 0.12, CARREAUX),
    volume("Balustrade", [(-4.05, 2.45), (-6.00, -2.60), (-5.86, -2.65), (-3.91, 2.40)], 0.75, NOIR),
    volume("Pilier du porche 1", [(-2.65, 5.00), (-2.35, 5.10), (-2.25, 4.80), (-2.55, 4.70)], 2.5, BLANC),
    volume("Pilier du porche 2", [(-4.00, 2.45), (-3.70, 2.35), (-3.80, 2.05), (-4.10, 2.15)], 2.5, BLANC),
    volume("Balcon de la maison B", [(-2.55, 8.70), (-1.95, 8.60), (-1.75, 9.90), (-2.35, 10.00)], 2.75, BRUN, 2.05),
    volume("Banquette carrelée", [(5.74, 1.83), (4.85, -0.35), (4.40, -0.15), (5.30, 2.02)], 0.35, CARREAUX),
    volume("Banquette du passage", [(3.40, -4.00), (1.60, -8.60), (1.10, -8.50), (2.95, -3.85)], 0.35, CARREAUX),
    volume("Abri", [(5.80, -2.50), (6.95, 0.00), (7.80, -0.40), (6.75, -2.90)], 1.95, BLANC),
    volume("Table en béton", [(6.75, 0.05), (7.35, 1.40), (8.05, 1.10), (7.45, -0.30)], 0.65, BETON),
    volume("Escalier", [(6.10, 5.40), (6.72, 5.25), (7.45, 8.20), (6.80, 8.35)], 2.9, BETON),
] + [volume(f"Poteau à linge {i}", [(x - .08, y - .08), (x + .08, y - .08), (x + .08, y + .08), (x - .08, y + .08)],
            1.6, BETON)
     for i, (x, y) in enumerate([(6.60, 2.00), (7.80, 1.65), (8.00, 5.55), (9.35, 5.10)], 1)]

VOISINS = [
    volume("Grande maison rouge", [(9.30, -1.40), (6.10, -7.90), (11.0, -10.3), (14.2, -3.80)], 5.5,
           MAISON_ROUGE, groupe="voisin"),
    volume("Maison derrière le portail", [(-12.7, 0.60), (-13.8, -6.60), (-18.0, -6.00), (-17.0, 1.20)], 5.5,
           BLANC, groupe="voisin"),
    volume("Maison à balcon", [(-9.0, -11.2), (-12.6, -13.2), (-14.0, -16.0), (-9.5, -15.0)], 6.0,
           BLANC, groupe="voisin"),
    volume("Maison en brique", [(3.80, -18.7), (6.20, -18.7), (6.20, -23.0), (3.80, -23.0)], 2.0,
           "#a5764f", groupe="voisin"),
    volume("Grand arbre", [(10.3, 1.7), (11.5, 1.7), (11.5, 3.0), (10.3, 3.0)], 2.8, "#2f4a2c", groupe="voisin"),
]

# Cotes affichées sur le plan : (texte, point 1, point 2, place du texte)
COTES = [
    ("2 portes du garage", (-6.69, -5.22), (-11.50, -3.71), (-9.3, -5.5)),
    ("portail", (-10.60, 1.25), (-9.75, 4.60), (-11.9, 2.2)),
    ("mur d'enclos", (-7.85, 11.25), (-1.60, 10.95), (-4.7, 11.7)),
    ("maison B", (-2.15, 7.40), (5.95, 5.70), (2.2, 7.3)),
    ("entre A et B", (1.50, 3.60), (2.08, 6.51), (1.8, 4.6)),
    ("maison A, côté passage", (1.00, -8.80), (5.40, 2.20), (0.6, -3.0)),
    ("muret du passage", (1.85, -10.90), (5.75, -2.50), (5.9, -8.9)),
    ("largeur du passage", (2.35, -6.80), (3.62, -7.25), (0.0, -6.6)),
    ("grande cour", (-9.10, -4.40), (-6.50, 11.18), (-6.6, 6.6)),
]


def agrandir(e):
    """Multiplie toutes les longueurs par CORRECTION_ECHELLE."""
    longueurs = {"a", "b", "hauteur", "epaisseur", "contour", "bas", "haut", "debut", "largeur"}

    def f(v):
        if isinstance(v, (int, float)):
            return round(v * CORRECTION_ECHELLE, 3)
        if isinstance(v, (list, tuple)):
            return [f(x) for x in v]
        return agrandir(v) if isinstance(v, dict) else v
    return {c: ([agrandir(o) for o in v] if c == "ouvertures" else f(v) if c in longueurs else v)
            for c, v in e.items()}


def plan_svg(lieu):
    ppm, x0, y1 = 44, -14.5, 13.0
    l, h = int(29.5 * ppm), int(25.5 * ppm)

    def p(q):
        return f"{(q[0] - x0) * ppm:.1f},{(y1 - q[1]) * ppm:.1f}"

    s = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{l}" height="{h}" viewBox="0 0 {l} {h}" '
         'font-family="sans-serif" font-size="14">', f'<rect width="{l}" height="{h}" fill="#f7f6f2"/>']
    for g in lieu["voisins"] + lieu["volumes"]:
        style = 'fill-opacity="0.35" stroke-dasharray="6 4"' if g["groupe"] == "voisin" else 'fill-opacity="0.8"'
        s.append(f'<polygon points="{" ".join(map(p, g["contour"]))}" fill="{g["couleur"]}" {style} stroke="#555"/>')
    for m in lieu["murs"]:
        a, b = m["a"], m["b"]
        d = math.dist(a, b)
        u = ((b[0] - a[0]) / d, (b[1] - a[1]) / d)
        c = m["bas"]["couleur"] if m["bas"] else m["couleur"]
        s.append(f'<polyline points="{p(a)} {p(b)}" stroke="{c}" stroke-width="8" fill="none"/>')
        for o in m["ouvertures"]:
            q = [(a[0] + u[0] * t, a[1] + u[1] * t) for t in (o["debut"], o["debut"] + o["largeur"])]
            c = "#ffffff" if o["type"].startswith("porte") else "#7fc4e8"
            s.append(f'<polyline points="{p(q[0])} {p(q[1])}" stroke="{c}" stroke-width="4" fill="none"/>')
    k = CORRECTION_ECHELLE
    for texte, a, b, place in COTES:
        a, b = [c * k for c in a], [c * k for c in b]
        xt, yt = p([c * k for c in place]).split(",")
        (xa, ya), (xb, yb) = (map(float, p(q).split(",")) for q in (a, b))
        s.append(f'<line x1="{xa}" y1="{ya}" x2="{xb}" y2="{yb}" stroke="#d1006c" stroke-width="1.5" stroke-dasharray="3 3"/>')
        s.append(f'<text x="{xt}" y="{yt}" text-anchor="middle" fill="#a80057" '
                 f'font-weight="bold" stroke="#fff" stroke-width="4" paint-order="stroke">{texte} : '
                 f'{f"{math.dist(a, b):.1f}".replace(".", ",")} m</text>')
    for texte, q in (("GRANDE COUR", (-6.4, 4.2)), ("MAISON A", (0.6, 0.2)), ("MAISON B", (2.6, 8.4)),
                     ("GARAGE", (-9.3, -6.3)), ("porche", (-4.0, -0.4)), ("abri", (6.8, -1.6)), ("table", (7.4, .5)),
                     ("escalier", (6.8, 8.8)), ("niches", (-7.2, 9.3)), ("COUR DU LINGE", (7.2, 3.7)),
                     ("maison rouge (voisin)", (10.6, -5.6)), ("arbre", (10.9, 2.3)), ("PORTAIL", (-11.6, 3.4)),
                     ("petite porte", (1.0, -11.4)), ("voisin", (-13.6, -2.4))):
        x, y = p([c * k for c in q]).split(",")
        s.append(f'<text x="{x}" y="{y}" text-anchor="middle" fill="#222" stroke="#fff" stroke-width="3" '
                 f'paint-order="stroke">{texte}</text>')
    s += [f'<line x1="40" y1="{h - 40}" x2="{40 + 5 * ppm}" y2="{h - 40}" stroke="#000" stroke-width="4"/>',
          f'<text x="40" y="{h - 50}">5 mètres</text>',
          f'<path d="M{l - 50} 90 L{l - 50} 30 M{l - 60} 48 L{l - 50} 28 L{l - 40} 48" stroke="#000" fill="none" stroke-width="3"/>',
          f'<text x="{l - 50}" y="110" text-anchor="middle">nord</text>',
          f'<text x="300" y="{h - 34}">Blanc : portes. Bleu : fenêtres. Pointillés : voisins, position estimée.</text>', "</svg>"]
    return "\n".join(s)


def main():
    lieu = {"description": "Cour de Michel. x = est, y = nord, en mètres, sol plat.",
            "echelle": "2 portes du garage = 5 m (mesure au mètre ruban)",
            "murs": [agrandir(m) for m in MURS], "volumes": [agrandir(v) for v in VOLUMES],
            "voisins": [agrandir(v) for v in VOISINS]}
    (RACINE / "jeu/donnees/lieu.json").write_text(json.dumps(lieu, indent=1, ensure_ascii=False), encoding="utf-8")
    (RACINE / "docs/plan_cour.svg").write_text(plan_svg(lieu), encoding="utf-8")
    print(f"{len(MURS)} murs, {len(VOLUMES)} volumes, {len(VOISINS)} voisins")
    for texte, a, b, _ in COTES:
        print(f"  {texte} : {math.dist(a, b) * CORRECTION_ECHELLE:.2f} m")


if __name__ == "__main__":
    main()
