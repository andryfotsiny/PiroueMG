#!/usr/bin/env python3
"""Crée jeu/donnees/lieu.json (la cour), jeu/donnees/route.json (le parcours) et docs/plan_cour.svg.

Les positions ci-dessous ont été relevées dans le modèle COLMAP des deux vidéos.
x = est, y = nord, en mètres. La cour est considérée comme plate (z = 0).

Les nombres du fichier sont calés sur « 2 portes du garage = 5 m ». Les photos avec le scooter (Kymco G6)
et une personne de 1,68 m ont montré que tout était environ 10 % trop petit : CORRECTION_ECHELLE agrandit
donc toute la cour. Si une nouvelle mesure le demande, changer ce seul nombre et relancer.

Lancer :  python3 outils/creer_lieu.py
"""
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import format_route
from sources import gps

RACINE = Path(__file__).resolve().parent.parent
CORRECTION_ECHELLE = 1.10

# Couleurs brutes, à régler à l'étape 4 en comparant avec la vidéo (voir INVENTAIRE_COUR.md)
CREME, BRUN, ROSE, VERT, VIF = "#dccfae", "#3d322e", "#c04a68", "#96cfae", "#a3cc58"
NOIR, BOIS, ROUGE, BETON, BLANC = "#24262a", "#6b4644", "#7b332b", "#a7a8a4", "#cdcdcb"
MAISON_ROUGE, CARREAUX, BEIGE = "#6b2a2a", "#8f8b84", "#d8c59d"
DESSUS_MURET = "#b5ae9d"
SOL_ROUGE, TOLE, BLANC_PUR, FEUILLES = "#b39a90", "#9a4f47", "#dcdcda", "#3a5a34"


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
    mur("Petite porte du portail", (-9.45, 5.30), (-8.50, 6.00), 1.80, NOIR, epaisseur=0.06),
    mur("Mur beige", (-8.40, 6.10), (-7.85, 11.30), 3.3, BEIGE, (1.15, ROSE)),
    mur("Mur d'enclos", (-7.85, 11.25), (-1.60, 10.95), 2.3, VERT, (1.2, ROSE)),
    # Maison B
    mur("Maison B, pignon", (-1.55, 11.00), (-2.39, 7.45), 2.9, VERT, (1.31, BRUN), ouvertures=[
        ouverture("volet", 0.48, 0.28, 1.14, 1.78, BOIS),
        ouverture("volet", 1.20, 0.83, 0.88, 1.78, BOIS),
        ouverture("volet", 2.56, 0.28, 1.14, 1.78, BOIS)]),
    mur("Maison B, long mur", (-2.39, 7.45), (5.95, 5.70), 3.35, CREME, (1.36, BRUN), ouvertures=[
        ouverture("porte", 1.78, 0.82, 0.0, 1.8, BOIS),
        ouverture("fenetre", 4.636, 0.53, 1.36, 1.909, BRUN),
        ouverture("porte", 5.873, 0.927, 0.0, 1.8, BOIS),
        ouverture("fenetre", 7.336, 0.50, 1.309, 1.845, BRUN)]),
    # Maison A
    mur("Maison A, côté cour", (5.40, 2.20), (-1.62, 4.72), 5.2, CREME, (0.95, BRUN), ouvertures=[
        ouverture("porte", 4.40, 0.80, 0.1, 1.9, BOIS)]),
    mur("Maison A, sous le porche", (-1.62, 4.75), (-5.69, -5.36), 2.5, VIF, (0.95, BRUN), ouvertures=[
        ouverture("volet", 0.38, 0.70, 0.97, 1.91, BOIS), ouverture("fenetre", 1.10, 0.60, 0.97, 1.91, BLANC),
        ouverture("fenetre", 3.48, 0.34, 0.95, 1.90, BLANC), ouverture("porte", 3.84, 0.73, 0.1, 1.90, BOIS),
        ouverture("porte", 6.50, 0.90, 0.1, 1.87, BOIS),
        ouverture("volet", 9.15, 0.58, 0.80, 1.82, BOIS), ouverture("fenetre", 9.75, 0.60, 0.80, 1.82, BLANC)]),
    mur("Maison A, côté passage", (1.00, -8.80), (5.40, 2.20), 5.2, "#d6cfbf", (0.90, BRUN), ouvertures=[
        ouverture("volet", 2.45, 0.80, 0.9, 1.9, BOIS),
        ouverture("fenetre", 5.66, 0.32, 1.45, 1.95, BRUN),
        ouverture("porte", 6.60, 0.90, 0.2, 1.95, BOIS),
        ouverture("porte", 8.40, 0.90, 0.2, 1.95, BOIS),
        ouverture("volet", 10.40, 0.90, 0.95, 1.9, BOIS)]),
    # Passage et cour du linge
    mur("Muret rouge du passage", (1.85, -10.90), (5.75, -2.50), 0.95, ROUGE, epaisseur=0.3),
    mur("Muret rouge derrière l'abri", (6.85, -2.95), (8.35, 1.75), 1.0, ROUGE, epaisseur=0.3),
    mur("Muret rouge de la cour du linge", (8.35, 1.75), (10.30, 7.40), 1.0, ROUGE, epaisseur=0.3),
    mur("Mur du fond du passage", (2.05, -11.00), (0.30, -9.95), 2.4, BLANC, ouvertures=[
        ouverture("porte", 0.54, 0.60, 0.0, 1.65, BOIS)]),
    mur("Deuxième porte du fond", (0.98, -10.02), (1.02, -8.80), 1.10, "#4a3a34", epaisseur=0.05),
]

def sur_mur(a, b, t, dehors=0.0):
    """Point à t mètres de a sur la ligne a-b, décalé de `dehors` mètres vers la droite du sens a -> b."""
    d = math.dist(a, b)
    ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d
    return (round(a[0] + ux * t + uy * dehors, 3), round(a[1] + uy * t - ux * dehors, 3))


def bande(a, b, t0, t1, d0, d1):
    """Rectangle le long de la ligne a-b : de t0 à t1 dans la longueur, de d0 à d1 dans l'épaisseur."""
    return [sur_mur(a, b, t0, d0), sur_mur(a, b, t1, d0), sur_mur(a, b, t1, d1), sur_mur(a, b, t0, d1)]


def carre(x, y, cote):
    c = cote / 2
    return [(x - c, y - c), (x + c, y - c), (x + c, y + c), (x - c, y + c)]


def pan(nom, points, couleur, groupe="objet"):
    """Morceau de toit : 3 ou 4 points (x, y, hauteur)."""
    return {"nom": nom, "points": points, "couleur": couleur, "groupe": groupe, "source": "video",
            "precision": "estimé"}


def auvent(nom, a, b, t, largeur, h_bas, h_haut, avance, couleur):
    """Petit toit à deux pentes au-dessus d'une porte (dehors = droite du sens a -> b)."""
    g0, g1 = sur_mur(a, b, t - largeur / 2), sur_mur(a, b, t - largeur / 2, avance)
    d0, d1 = sur_mur(a, b, t + largeur / 2), sur_mur(a, b, t + largeur / 2, avance)
    f0, f1 = sur_mur(a, b, t), sur_mur(a, b, t, avance)
    return [pan(nom, [(*g0, h_bas), (*g1, h_bas), (*f1, h_haut), (*f0, h_haut)], couleur),
            pan(nom, [(*f0, h_haut), (*f1, h_haut), (*d1, h_bas), (*d0, h_bas)], couleur)]


B1, B2 = (-2.39, 7.45), (5.95, 5.70)              # long mur de la maison B
P1, P2 = (-2.39, 7.45), (-1.55, 11.00)            # pignon de la maison B
PORTAIL_A, PORTAIL_B = (-10.60, 1.25), (-9.75, 4.60)
PORCHE_A, PORCHE_B = (-3.91, 2.40), (-5.86, -2.65)    # ligne de la balustrade, du nord au sud
ABRI_A, ABRI_B = (5.80, -2.50), (6.95, 0.00)
GARAGE_A, GARAGE_B = (-6.31, -5.34), (-11.73, -3.64)

SOLS = [
    {"nom": "Béton de la cour", "couleur": BETON, "revetement": "beton", "contour": [
        (-11.75, -3.60), (-6.30, -5.35), (-5.10, -3.90), (-1.62, 4.75), (5.40, 2.20),
        (4.55, 0.05), (6.75, -0.05), (8.35, 1.75), (10.30, 7.40), (7.40, 8.60), (6.10, 5.60), (-2.39, 7.45),
        (-1.55, 11.00), (-7.85, 11.25), (-8.40, 6.00), (-9.60, 5.30), (-10.60, 1.20), (-11.75, 0.70)]},
    {"nom": "Béton rouge du passage", "couleur": SOL_ROUGE, "revetement": "beton", "contour": [
        (1.45, -9.60), (2.45, -9.60), (5.75, -2.50), (6.75, -0.05), (4.55, 0.05), (1.20, -8.40)]},
    {"nom": "Béton sous l'abri", "couleur": BETON, "revetement": "beton", "contour": [
        (5.75, -2.50), (6.85, -2.95), (8.35, 1.75), (6.75, -0.05)]},
    {"nom": "Béton du fond du passage", "couleur": BETON, "revetement": "beton", "contour": [
        (0.30, -9.95), (2.05, -11.00), (2.45, -9.60), (1.45, -9.60), (1.20, -8.40), (0.70, -9.00)]},
]

VOLUMES = [
    # Grande cour
    volume("Dessus du garage", bande(GARAGE_A, GARAGE_B, -0.05, 5.80, 0.05, -0.30), 2.70, BLANC_PUR, 2.60),
    volume("Garage, côté", bande(GARAGE_A, GARAGE_B, 0.0, 0.18, 0.0, 1.35), 2.60, VERT),
    volume("Muret rose arrondi", [(-8.40, 5.90), (-8.00, 5.95), (-7.75, 6.60), (-7.65, 8.10), (-8.20, 8.10)],
           0.97, ROSE),
    volume("Niche à chien 1", [(-7.75, 8.10), (-6.95, 8.05), (-6.88, 8.80), (-7.68, 8.85)], 0.65, BOIS),
    volume("Enclos des niches", [(-7.68, 8.85), (-6.98, 8.80), (-6.85, 9.75), (-7.58, 9.80)], 0.70, "#6b5a50"),
    volume("Niche à chien 2", [(-7.60, 9.80), (-6.80, 9.75), (-6.70, 10.60), (-7.50, 10.70)], 0.75, BOIS),
    volume("Dessus du mur d'enclos", bande((-7.85, 11.25), (-1.60, 10.95), 0, 6.26, 0.05, -0.25), 2.38, BLANC_PUR, 2.30),
    volume("Marches de la petite porte", [(-9.30, 5.05), (-8.35, 5.75), (-8.55, 6.05), (-9.50, 5.35)], 0.15, ROSE),
    volume("Bac rose", [(-11.45, -3.70), (-10.85, 0.60), (-11.75, 0.75), (-12.55, -3.40)], 1.20, ROSE),
    # Porche et étage de la maison A
    volume("Porche, sol", [(-2.39, 5.45), (-3.83, 2.91), (-4.64, 1.63), (-6.25, -2.39), (-6.40, -3.40),
                           (-5.10, -3.90), (-1.62, 4.75)], 0.12, CARREAUX),
    volume("Pilier du porche 1, bas", carre(-2.45, 4.90, 0.30), 0.95, BRUN),
    volume("Pilier du porche 1, haut", carre(-2.45, 4.90, 0.30), 2.35, BLANC_PUR, 0.95),
    volume("Pilier du porche 2", carre(-3.90, 2.25, 0.32), 2.35, BLANC_PUR),
    volume("Pilier du porche 3", carre(-5.92, -2.80, 0.32), 2.35, BLANC_PUR),
    volume("Bord blanc de l'étage", [(-2.62, 5.10), (-6.20, -3.10), (-5.00, -3.70), (-1.60, 4.70)],
           2.50, BLANC_PUR, 2.35),
    volume("Étage au-dessus du porche", [(-2.60, 5.08), (-3.95, 2.00), (-2.75, 1.90), (-1.60, 4.70)],
           5.20, CREME, 2.50),
    volume("Étage en retrait", [(-2.70, 1.90), (-5.10, -3.90), (-4.95, -3.96), (-2.55, 1.84)], 5.20, CREME, 2.50),
    volume("Balcon de la maison A", bande((-3.95, 2.00), (-6.20, -3.10), 0, 5.55, 0.10, -0.06), 2.80, NOIR, 2.30),
    volume("Rambarde du balcon A", bande((-3.95, 2.00), (-6.20, -3.10), 0, 5.55, 0.04, -0.02), 3.20, BLANC, 2.80),
    volume("Main courante du balcon A", bande((-3.95, 2.00), (-6.20, -3.10), 0, 5.55, 0.08, -0.05), 3.28, NOIR, 3.20),
    volume("Dalle au-dessus des portes", bande((1.00, -8.80), (5.40, 2.20), 4.8, 9.6, 0.0, 0.75), 2.45, "#b9ad97", 2.30),
    # Maison B
    volume("Balcon de la maison B", [(-2.55, 8.70), (-1.95, 8.60), (-1.75, 9.90), (-2.35, 10.00)], 2.60, BRUN, 2.02),
    volume("Rambarde du balcon B", [(-2.57, 8.90), (-2.54, 8.90), (-2.39, 9.82), (-2.42, 9.82)], 2.52, BLANC_PUR, 2.15),
    volume("Bordure de la maison B", bande(B1, B2, -0.2, 8.1, 0.0, 0.25), 0.07, CARREAUX),
    # Cour du linge et passage
    volume("Banquette carrelée", [(5.74, 1.83), (4.85, -0.35), (4.40, -0.15), (5.30, 2.02)], 0.35, CARREAUX),
    volume("Marche des portes", [(4.72, -0.60), (3.40, -3.95), (2.95, -3.80), (4.28, -0.45)], 0.18, "#3c4247"),
    volume("Banquette du passage", [(3.40, -4.00), (1.60, -8.60), (1.10, -8.50), (2.95, -3.85)], 0.35, CARREAUX),
    volume("Pilier gris du fond", carre(0.98, -10.15, 0.25), 1.20, BETON),
    volume("Abri, planche rouge du toit", bande((5.45, -2.75), (6.68, -0.10), 0.0, 2.92, -0.03, 0.02), 1.90, ROUGE, 1.70),
    volume("Abri, banc", bande(ABRI_A, ABRI_B, 0.25, 2.10, 0.05, 0.45), 0.47, "#6d6660", 0.40),
    volume("Abri, pied du banc 1", bande(ABRI_A, ABRI_B, 0.85, 0.95, 0.05, 0.45), 0.40, ROUGE),
    volume("Abri, pied du banc 2", bande(ABRI_A, ABRI_B, 1.75, 1.85, 0.05, 0.45), 0.40, ROUGE),
    volume("Abri, muret du fond", bande(ABRI_A, ABRI_B, 0.0, 2.33, 0.85, 1.0), 0.80, ROUGE),
    volume("Abri, dessus du muret", bande(ABRI_A, ABRI_B, 0.0, 2.33, 0.80, 1.05), 0.88, BLANC, 0.80),
    volume("Table, plateau", [(6.65, 0.02), (7.35, 1.45), (8.05, 1.10), (7.42, -0.33)], 0.65, BETON, 0.57),
    volume("Table, pied 1", [(6.80, 0.10), (6.90, 0.30), (7.62, -0.02), (7.52, -0.22)], 0.57, "#8a5a50"),
    volume("Table, pied 2", [(7.20, 1.10), (7.30, 1.30), (7.95, 1.00), (7.85, 0.80)], 0.57, BETON),
    volume("Mur de l'escalier", [(6.72, 5.25), (6.86, 5.21), (7.56, 8.17), (7.42, 8.20)], 2.6, BETON),
    volume("Porte en planches", bande(B1, B2, 9.51, 10.05, 0.05, 0.09), 1.80, BOIS),
]
# Piliers bicolores de l'abri
for i, t in enumerate((0.0, 2.05), 1):
    c = bande(ABRI_A, ABRI_B, t, t + 0.28, 0.0, 0.55)
    VOLUMES += [volume(f"Abri, pilier {i}, bas", c, 0.77, ROUGE), volume(f"Abri, pilier {i}, haut", c, 1.65, BLANC_PUR, 0.77)]
# Piliers du portail : rose, blanc rayé de noir, rouge, chapeau blanc
for cote, x, y in (("gauche", -10.70, 0.90), ("droit", -9.55, 4.95)):
    for bas, haut, couleur in ((0, 0.90, ROSE), (0.90, 1.50, BLANC_PUR), (1.50, 1.54, NOIR), (1.54, 1.95, BLANC_PUR),
                               (1.95, 1.99, NOIR), (1.99, 2.35, "#7a3431"), (2.35, 2.45, BLANC_PUR)):
        VOLUMES.append(volume(f"Pilier {cote} du portail", carre(x, y, 0.56 if haut == 2.45 else 0.48), haut, couleur, bas))
# Pointes du portail
VOLUMES += [volume("Pointe du portail", carre(*sur_mur(PORTAIL_A, PORTAIL_B, 0.1 + 0.18 * i), 0.025), 1.80, NOIR, 1.45)
            for i in range(19)]
VOLUMES.append(volume("Barre du portail", bande(PORTAIL_A, PORTAIL_B, 0, 3.46, -0.02, 0.02), 1.68, NOIR, 1.65))
# Petits rebords bruns au-dessus des fenêtres de la maison B
VOLUMES += [volume("Rebord de fenêtre", bande(a, b, t0, t1, 0.0, 0.14), 2.02, BRUN, 1.94)
            for a, b, t0, t1 in [(P2, P1, 0.09, 0.76), (P2, P1, 2.31, 3.00), (B1, B2, 4.84, 5.55)]]
# Balustrade du porche : cadre noir, panneaux blancs, portillon à lattes
VOLUMES += [volume("Balustrade, bas", bande(PORCHE_A, PORCHE_B, -0.26, 5.4, -0.08, 0.08), 0.25, NOIR),
            volume("Balustrade, dessus", bande(PORCHE_A, PORCHE_B, -0.26, 5.4, -0.10, 0.10), 0.80, NOIR, 0.72)]
VOLUMES.append(volume("Bordure du porche", bande(PORCHE_A, PORCHE_B, -0.36, 5.5, 0.08, 0.42), 0.13, CARREAUX))
for t in (0.0, 0.95, 1.85, 2.65, 3.55, 4.45, 5.28):
    VOLUMES.append(volume("Balustrade, poteau", bande(PORCHE_A, PORCHE_B, t, t + 0.12, -0.08, 0.08), 0.72, NOIR, 0.25))
for genre, t0, t1 in (("claustra", 0.12, 0.95), ("balustres", 1.07, 1.85), ("balustres", 2.77, 3.55),
                      ("claustra", 3.67, 4.45), ("claustra", 4.57, 5.28)):
    VOLUMES.append(volume(f"Panneau {genre}", bande(PORCHE_A, PORCHE_B, t0, t1, -0.03, 0.03), 0.72, BLANC, 0.25))
VOLUMES += [volume("Portillon", bande(PORCHE_A, PORCHE_B, 1.98 + 0.11 * i, 2.05 + 0.11 * i, 0.09, 0.12), 0.95, BLANC_PUR, 0.15)
            for i in range(6)]
# Escalier : 10 marches
VOLUMES += [volume("Escalier, marche", bande((6.10, 5.40), (6.83, 8.36), 0.28 * i, 3.05, 0.0, 0.63), 0.2 * (i + 1), BETON
                   if i < 3 else "#5b514d") for i in range(10)]
# Poteaux et barres à linge
LINGE = [(6.60, 2.00), (7.80, 1.65), (8.00, 5.55), (9.35, 5.10)]
VOLUMES += [volume("Pilier du mur beige", bande((-8.40, 6.10), (-7.85, 11.30), 2.75, 3.05, -0.17, 0.17), 3.25, "#eadbb6", 1.15)]
VOLUMES += [volume(f"Poteau à linge {i}", carre(x, y, 0.15), 1.58, BETON) for i, (x, y) in enumerate(LINGE, 1)]
VOLUMES += [volume("Barre à linge", bande(a, b, -0.1, math.dist(a, b) + 0.1, -0.03, 0.03), 1.62, NOIR, 1.58)
            for a, b in (LINGE[:2], LINGE[2:])]
VOLUMES += [volume("Fil à linge", bande(sur_mur(*LINGE[:2], 0.25 + 0.25 * i), sur_mur(*LINGE[2:], 0.25 + 0.28 * i),
                                        0, 3.75, -0.004, 0.004), 1.63, "#b9bd86", 1.622) for i in range(4)]
# Tuyaux : verts devant le bac, gris le long de la maison A
VOLUMES += [volume("Tuyau vert", carre(-11.32 + 0.03 * i, -3.45 + 0.17 * i, 0.035), 0.92, "#4f8f7d") for i in range(3)]
VOLUMES += [volume("Tuyau de descente", carre(x, y, 0.10), 5.0, "#8b9096")
            for x, y in ((-2.20, 5.12), (5.05, 2.45), (2.60, -5.10))]
# Pilastres du muret (le premier est relevé, les suivants sont espacés à l'estime)
VOLUMES += [volume("Pilastre du muret", bande((1.85, -10.90), (5.75, -2.50), t, t + 0.25, -0.22, 0.0), 0.95, ROUGE)
            for t in (1.25, 3.50, 5.75, 8.00)]
VOLUMES += [volume("Pilastre du muret", bande((8.35, 1.75), (10.30, 7.40), t, t + 0.25, -0.22, 0.0), 1.0, ROUGE)
            for t in (0.0, 2.10, 4.20)]
VOLUMES.append(volume("Bas rouge du mur du fond", bande((2.05, -11.00), (0.30, -9.95), 1.16, 1.62, 0.0, 0.12), 0.88, ROUGE))
# Dessus en béton des murets
for a, b, h in (((1.85, -10.90), (5.75, -2.50), 0.95), ((6.85, -2.95), (8.35, 1.75), 1.0), ((8.35, 1.75), (10.30, 7.40), 1.0)):
    VOLUMES.append(volume("Dessus du muret", bande(a, b, 0, math.dist(a, b), -0.21, 0.21), h + 0.09, "#b5ae9d", h))

BOULES = [{"nom": n, "centre": c, "rayon": r, "couleur": k, "groupe": g} for n, c, r, k, g in [
    ("Boule du portail", (-10.70, 0.90, 2.57), 0.13, BLANC, "objet"),
    ("Boule du portail", (-9.55, 4.95, 2.57), 0.13, BLANC, "objet"),
    ("Boule du portillon", (*sur_mur(PORCHE_A, PORCHE_B, 1.91), 0.92), 0.13, BLANC_PUR, "objet"),
    ("Boule du portillon", (*sur_mur(PORCHE_A, PORCHE_B, 2.71), 0.92), 0.13, BLANC_PUR, "objet"),
    ("Boule de la balustrade", (*sur_mur(PORCHE_A, PORCHE_B, -0.13), 0.92), 0.13, BLANC_PUR, "objet"),
    ("Boule du balcon B", (-2.50, 8.72, 2.72), 0.12, BLANC_PUR, "objet"),
    ("Grand arbre", (10.9, 2.35, 1.9), 0.95, FEUILLES, "voisin"),
    ("Grand arbre", (11.0, 2.40, 1.1), 1.15, FEUILLES, "voisin"),
]]

def toit_niche(nom, coins, bas, haut, couleur):
    """Petit toit à deux pentes, faîte du sud au nord : la vidéo montre la porte de la niche côté sud."""
    so, se, ne, no = coins
    milieu = lambda p, q: ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, haut)
    s, n = milieu(so, se), milieu(no, ne)
    return [pan(nom, [(*se, bas), (*ne, bas), n, s], couleur), pan(nom, [(*so, bas), (*no, bas), n, s], couleur)]


TOITS = (
    auvent("Auvent de la porte 1", B1, B2, 2.20, 1.5, 2.10, 2.50, 0.55, TOLE)
    + auvent("Auvent de la porte 2", B1, B2, 6.33, 1.5, 2.10, 2.50, 0.55, TOLE)
    + toit_niche("Toit de la niche 1", [(-7.75, 8.10), (-6.95, 8.05), (-6.88, 8.80), (-7.68, 8.85)], 0.65, 0.95, "#a8405a")
    + toit_niche("Toit de la niche 2", [(-7.60, 9.80), (-6.80, 9.75), (-6.70, 10.60), (-7.50, 10.70)], 0.75, 1.10, "#8c4a45")
    + [
        pan("Pignon de la maison B, haut", [(-2.39, 7.45, 2.90), (-2.39, 7.45, 3.35), (-1.85, 9.20, 4.35),
                                            (-1.85, 9.20, 2.90)], CREME),
        pan("Pignon de la maison B, haut", [(-1.85, 9.20, 2.90), (-1.85, 9.20, 4.35), (-1.55, 11.0, 3.35),
                                            (-1.55, 11.0, 2.90)], CREME),
        pan("Toit de la maison B", [(-2.89, 7.25, 3.25), (6.10, 5.36, 3.25), (6.45, 7.50, 4.38), (-2.86, 9.42, 4.38)], TOLE),
        pan("Toit de la maison B", [(-2.86, 9.42, 4.38), (6.45, 7.50, 4.38), (6.80, 9.60, 3.25), (-2.19, 11.45, 3.25)], TOLE),
        pan("Toit de l'abri", [(5.45, -2.75), (6.68, -0.10), (7.80, -0.62), (6.60, -3.25)], TOLE),
        pan("Auvent du fond", [(1.55, -10.65, 1.85), (0.85, -10.22, 1.85), (1.03, -9.92, 1.60), (1.73, -10.35, 1.60)], "#c9c6c4"),
    ])
for t in TOITS:      # l'abri est donné en plan : haut côté passage, bas côté voisin
    if t["nom"] == "Toit de l'abri":
        t["points"] = [(x, y, h) for (x, y), h in zip(t["points"], (1.88, 1.88, 1.65, 1.65))]

# Voisins : volumes simples, « estimé ». Coins recoupés entre la vidéo et les photos du scooter.
ROUGE_N, ROUGE_S = (9.55, -0.40), (6.93, -7.53)          # façade de la maison rouge, côté passage
ROUGE_E = (15.80, -2.75)                                 # autre coin du pignon
BLANC_N, BLANC_S = (-11.70, 0.70), (-13.30, -7.30)       # maison du portail, face à la cour
BALCON_D, BALCON_G = (-13.49, -12.76), (-8.73, -15.83)   # faîte du toit de la maison à balcon
MURS_VOISINS = [
    mur("Grande maison rouge, façade", ROUGE_N, ROUGE_S, 3.60, MAISON_ROUGE, ouvertures=[
        ouverture("fenetre", 0.95, 1.00, 1.95, 3.03, BLANC), ouverture("fenetre", 3.45, 1.10, 1.95, 3.05, BLANC)]),
    mur("Grande maison rouge, pignon", ROUGE_E, ROUGE_N, 3.60, MAISON_ROUGE, ouvertures=[
        ouverture("fenetre", 2.40, 0.45, 2.55, 3.25, BLANC), ouverture("fenetre", 3.60, 0.45, 2.55, 3.25, BLANC)]),
    mur("Maison du portail, bas beige", BLANC_N, sur_mur(BLANC_N, BLANC_S, 3.90), 5.4, BLANC, (3.58, BEIGE), ouvertures=[
        ouverture("fenetre", 1.29, 0.82, 2.65, 3.75, NOIR)]),
    mur("Maison du portail, façade", sur_mur(BLANC_N, BLANC_S, 3.90), BLANC_S, 5.4, BLANC, ouvertures=[
        ouverture("fenetre", 0.05, 0.60, 2.85, 4.05, NOIR),
        ouverture("fenetre", 2.05, 0.95, 4.42, 5.24, "#7a2f35")]),
    mur("Maison à balcon, façade", sur_mur(BALCON_G, BALCON_D, 0.0, 1.7), sur_mur(BALCON_G, BALCON_D, 5.66, 1.7),
        5.95, BLANC, ouvertures=[
        ouverture("fenetre", 1.05, 0.85, 4.00, 5.36, "#6b3a26"), ouverture("fenetre", 3.76, 0.88, 4.00, 5.35, "#5e2329")]),
]
VOISINS = [
    volume("Grande maison rouge", bande(ROUGE_N, ROUGE_S, 0.1, 7.6, -6.60, -0.12), 3.60, MAISON_ROUGE, groupe="voisin"),
    volume("Maison derrière le portail", bande(BLANC_N, BLANC_S, 0.0, 8.15, 0.12, 4.0), 5.4, BLANC, groupe="voisin"),
    volume("Bord du toit en béton", bande(BLANC_N, BLANC_S, 0.0, 8.0, -0.45, 4.1), 5.72, "#8b877d", 5.4, groupe="voisin"),
    volume("Maison à balcon", bande(BALCON_G, BALCON_D, 0.0, 5.66, -1.7, 1.55), 5.95, BLANC, groupe="voisin"),
    volume("Dalle du balcon", bande(BALCON_G, BALCON_D, 0.1, 6.5, 1.7, 3.05), 3.72, BLANC, 3.50, groupe="voisin"),
    volume("Rambarde du balcon", bande(BALCON_G, BALCON_D, 0.1, 6.5, 2.95, 3.07), 4.55, BLANC, 3.72, groupe="voisin"),
    volume("Immeuble gris derrière le garage", [(-17.1, -18.6), (-20.6, -16.35), (-22.8, -19.7), (-19.3, -22.0)], 8.65,
           "#827c6b", groupe="voisin"),
    volume("Fenêtre bleue de l'immeuble gris", bande((-17.1, -18.6), (-20.6, -16.35), 0.59, 1.64, -0.03, 0.03), 6.66,
           "#4a7fb5", 5.70, groupe="voisin"),
    volume("Maison en brique", [(3.80, -18.7), (6.20, -18.7), (6.20, -23.0), (3.80, -23.0)], 1.9,
           "#a5764f", groupe="voisin"),
    volume("Maison à toit vert", [(-8.0, 26.0), (-1.0, 26.0), (-1.0, 32.0), (-8.0, 32.0)], 4.5, "#77797a", groupe="voisin"),
    volume("Bâtiment blanc abîmé", [(8.8, 11.8), (12.2, 12.6), (11.2, 16.6), (7.8, 15.8)], 3.0, BLANC, groupe="voisin"),
]
# Fenêtres basses, sous une autre fenêtre : posées en relief sur le mur
VOISINS += [volume("Fenêtre basse", bande(a, b, t, t + l, d - 0.03, d + 0.03), haut, couleur, bas, groupe="voisin")
            for a, b, t, l, d, bas, haut, couleur in (
                (ROUGE_N, ROUGE_S, 1.10, 0.95, 0.1, 0.35, 0.80, "#3b2a2a"), (ROUGE_N, ROUGE_S, 3.56, 1.00, 0.1, 0.15, 0.75, "#3b2a2a"),
                (BLANC_N, BLANC_S, 6.22, 0.72, -0.1, 2.40, 3.15, NOIR))]
# Balustres du balcon : simples rectangles sombres
VOISINS += [volume("Balustres du balcon", bande(BALCON_G, BALCON_D, t, t + 0.55, 3.07, 3.09), 4.35, "#8d8a84", 3.90, groupe="voisin")
            for t in (0.75, 1.80, 3.25, 4.35, 5.65)]


def deux_pentes(nom, a, b, t0, t1, d_faite, d_bas, h_bas, h_faite, couleur):
    """Toit à deux pentes le long de a-b : faîte à la distance d_faite, bords à d_bas de chaque côté."""
    return [pan(nom, [(*sur_mur(a, b, t0, d), h_bas), (*sur_mur(a, b, t1, d), h_bas),
                      (*sur_mur(a, b, t1, d_faite), h_faite), (*sur_mur(a, b, t0, d_faite), h_faite)], couleur, "voisin")
            for d in (d_faite - d_bas, d_faite + d_bas)]


TOITS += deux_pentes("Toit de la maison rouge", ROUGE_N, ROUGE_S, -0.45, 8.0, -3.34, 3.85, 3.45, 5.55, "#7a3431")
TOITS += deux_pentes("Toit de la maison à balcon", BALCON_G, BALCON_D, -0.2, 5.9, 0.0, 2.35, 5.90, 7.15, "#a3a5a5")
for a, b, d, h0, h1, c in ((ROUGE_N, ROUGE_S, 3.34, 3.60, 5.50, MAISON_ROUGE), (BALCON_D, BALCON_G, 1.7, 5.95, 7.10, BLANC)):
    m = -3.34 if a is ROUGE_N else 0.0
    q = [(*sur_mur(a, b, 0.0, m - d), h0), (*sur_mur(a, b, 0.0, m + d), h0), (*sur_mur(a, b, 0.0, m), h1)]
    TOITS.append(pan("Pignon", [*q, q[2]], c, "voisin"))
TOITS += [
    pan("Toit vert", [(-8.4, 25.6, 4.5), (-0.6, 25.6, 4.5), (-0.6, 29.0, 6.8), (-8.4, 29.0, 6.8)], "#6f9479", "voisin"),
    pan("Toit vert", [(-8.4, 29.0, 6.8), (-0.6, 29.0, 6.8), (-0.6, 32.4, 4.5), (-8.4, 32.4, 4.5)], "#6f9479", "voisin"),
]
MURS += MURS_VOISINS

# Limites invisibles : là où la vidéo ne montre pas la suite, la moto s'arrête.
LIMITES = [{"nom": "Fond de la cour du linge", "a": (7.40, 8.20), "b": (10.35, 7.40)},
           # Au-dessus du portail : la caméra ne doit pas passer de l'autre côté
           {"nom": "Portail, caméra", "a": (-10.60, 1.25), "b": (-9.75, 4.60)},
           {"nom": "Petite porte, caméra", "a": (-9.45, 5.30), "b": (-8.50, 6.00)}]

# Parcours suivi pendant la vidéo aller (positions de la caméra retrouvées par COLMAP)
PARCOURS = [(2.35, -8.40), (2.79, -7.52), (3.66, -5.47), (4.66, -3.33), (5.65, -1.06), (6.10, 0.70), (6.13, 1.90), (5.90, 2.90), (5.10, 3.80),
            (3.06, 4.84), (0.53, 5.70), (-1.97, 5.94), (-4.29, 4.57), (-5.97, 2.30), (-7.38, -0.36), (-8.30, -2.20)]
LARGEUR_PARCOURS_M = 1.2

# Cotes affichées sur le plan : (texte, point 1, point 2, place du texte)
COTES = [
    ("2 portes du garage", (-6.69, -5.22), (-11.50, -3.71), (-9.3, -5.5)),
    ("portail", (-10.60, 1.25), (-9.75, 4.60), (-11.9, 2.2)),
    ("mur d'enclos", (-7.85, 11.25), (-1.60, 10.95), (-4.7, 11.7)),
    ("maison B", (-2.39, 7.45), (5.95, 5.70), (2.2, 7.3)),
    ("entre A et B", (1.50, 3.60), (2.08, 6.51), (1.8, 4.6)),
    ("maison A, côté passage", (1.00, -8.80), (5.40, 2.20), (0.6, -3.0)),
    ("muret du passage", (1.85, -10.90), (5.75, -2.50), (5.9, -8.9)),
    ("largeur du passage", (2.35, -6.80), (3.62, -7.25), (0.0, -6.6)),
    ("grande cour", (-9.10, -4.40), (-6.50, 11.18), (-6.6, 6.6)),
]


def agrandir(e):
    """Multiplie toutes les longueurs par CORRECTION_ECHELLE."""
    longueurs = {"a", "b", "hauteur", "epaisseur", "contour", "bas", "haut", "debut", "largeur",
                 "points", "centre", "rayon"}

    def f(v):
        if isinstance(v, (int, float)):
            return round(v * CORRECTION_ECHELLE, 4)
        if isinstance(v, (list, tuple)):
            return [f(x) for x in v]
        return agrandir(v) if isinstance(v, dict) else v

    return {c: ([agrandir(o) for o in v] if c == "ouvertures" else f(v) if c in longueurs else v)
            for c, v in e.items()}


# Traînées noires d'humidité bien visibles sur la maison B : (distance sur le mur, largeur, bas, haut)
COULURES = [{"nom": "Coulure de la maison B", "a": B1, "b": B2, "debut": t, "largeur": l, "bas": b, "haut": h,
             "texture": "coulure", "source": "video", "precision": "estimé"}
            for t, l, b, h in ((3.95, 0.35, 1.40, 3.20), (7.04, 0.16, 1.55, 2.14))]
# Moisissures autour des bouts des petits toits et près de la porte 2 (photos du 30 décembre 2026)
COULURES += [{"nom": "Moisissure de la maison B", "a": B1, "b": B2, "debut": t, "largeur": l, "bas": b, "haut": h,
              "texture": "moisi", "source": "photo", "precision": "estimé"}
             for t, l, b, h in ((0.95, 0.95, 1.75, 2.75), (2.75, 0.70, 2.05, 2.75), (6.75, 0.90, 1.95, 2.70),
                                (5.30, 0.62, 1.50, 2.35))]

# Taches au sol, relevées sur deux images : 4 coins (x, y)
TACHES = [{"nom": "Béton cassé", "texture": "beton_casse", "contour": [(-7.7, 7.2), (-3.4, 6.7), (-3.4, 3.4), (-7.7, 3.6)],
           "source": "video", "precision": "estimé"},
          {"nom": "Sable", "texture": "sable", "contour": [(-7.5, 9.8), (-2.6, 9.6), (-3.0, 6.7), (-7.4, 7.0)],
           "source": "video", "precision": "estimé"},
          {"nom": "Trait blanc de la petite porte", "texture": "trait_blanc", "contour": [(-9.30, 5.10), (-7.85, 5.95), (-7.30, 4.95), (-8.75, 4.10)],
           "source": "video", "precision": "estimé"}]


def matieres(lieu):
    """Donne une matière à chaque élément (textures créées par creer_textures.py). « uni » = sans texture."""
    carreaux = {"Banquette carrelée": "carreaux_bleus", "Banquette du passage": "carreaux_bleus",
                "Bordure de la maison B": "carreaux_clairs", "Porche, sol": "carreaux_clairs", "Bordure du porche": "carreaux_rouges"}
    fins = ("Pointe", "Barre", "Balustr", "Fil", "Tuyau", "Main courante", "Fenêtre", "Rambarde", "Portillon")
    for e in lieu["sols"]:
        e["matiere"] = "beton_rouge" if e["nom"] == "Béton rouge du passage" else "beton"
    for e in lieu["murs"]:
        e["matiere"] = "uni" if e["couleur"] == NOIR else "bois" if "porte du fond" in e["nom"] else "peinture"
    for e in lieu["volumes"] + lieu["voisins"]:
        n = e["nom"]
        if n in carreaux:
            e["matiere"], e["matiere_dessus"] = "peinture", carreaux[n]
            if "Banquette" in n:
                e["couleur"] = "#7d5a54"          # côtés brun rouge, comme dans la vidéo
        elif e["couleur"] in (BETON, DESSUS_MURET) or n in ("Marche des portes", "Escalier, marche", "Abri, banc"):
            e["matiere"] = "beton"
        elif n.startswith("Panneau "):
            e["matiere"] = n.split()[1]
        elif "iche" in n or "niches" in n:
            e["matiere"] = "bois"
        else:
            e["matiere"] = "uni" if n.startswith(fins) or e["couleur"] == NOIR else "peinture"
    for e in lieu["toits"]:
        e["matiere"] = "peinture" if e["nom"].startswith("Pignon") else "tole"
    return lieu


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


# Ce que outils/blender/creer_facade.py redessine : le jeu n'en garde que la forme qui arrête la moto.
MODELES = {"maison_b": ("Maison B, long mur", "Bordure de la maison B", "Auvent de la porte 1", "Auvent de la porte 2"),
           "maison_b_pignon": ("Maison B, pignon", "Pignon de la maison B, haut", "Balcon de la maison B", "Rambarde du balcon B",
                               "Boule du balcon B", "Escalier, marche", "Mur de l'escalier", "Porte en planches"),
           "maison_a_passage": ("Maison A, côté passage", "Dalle au-dessus des portes", "Banquette carrelée", "Marche des portes",
                                "Banquette du passage"),
           "passage": ("Muret rouge", "Dessus du muret", "Pilastre du muret", "Abri,", "Toit de l'abri", "Table,", "Poteau à linge",
                       "Barre à linge", "Fil à linge", "Mur du fond du passage", "Deuxième porte du fond", "Pilier gris du fond",
                       "Bas rouge du mur du fond", "Auvent du fond"),
           "maison_a": ("Maison A, côté cour", "Maison A, sous le porche", "Porche, sol", "Bordure du porche", "Pilier du porche",
                        "Bord blanc de l'étage", "Étage", "Balcon de la maison A", "Rambarde du balcon A", "Main courante du balcon A",
                        "Balustrade", "Panneau ", "Portillon", "Boule du portillon", "Boule de la balustrade"),
           "garage": ("Garage", "Dessus du garage", "Bac rose", "Tuyau vert", "Portail", "Petite porte du portail", "Pilier gauche du portail",
                      "Pilier droit du portail", "Pointe du portail", "Barre du portail", "Boule du portail", "Marches de la petite porte"),
           "murs_cour": ("Mur beige", "Pilier du mur beige", "Muret rose arrondi", "Mur d'enclos", "Dessus du mur d'enclos", "Niche à chien",
                         "Enclos des niches", "Toit de la niche")}


def marquer_modeles(lieu):
    lieu["modeles"] = list(MODELES)
    for modele, noms in MODELES.items():
        for e in lieu["murs"] + lieu["volumes"] + lieu["toits"] + lieu["boules"]:
            if e["nom"].startswith(noms):
                e["modele"] = modele
    # noms partagés : pan du toit côté cour puis pan arrière ; linteaux du pignon (2) puis de la façade
    for nom, groupe, modeles in (("Toit de la maison B", "toits", ("maison_b", "maison_b_pignon")),
                                 ("Rebord de fenêtre", "volumes", ("maison_b_pignon", "maison_b_pignon", "maison_b")),
                                 ("Tuyau de descente", "volumes", ("maison_a", "maison_a", "maison_a_passage"))):
        for e, modele in zip([e for e in lieu[groupe] if e["nom"] == nom], modeles, strict=True):
            if modele:
                e["modele"] = modele


def main():
    lieu = {"description": "Cour de Michel. x = est, y = nord, en mètres, sol plat.",
            "echelle": "photos avec le scooter Kymco G6 et une personne de 1,68 m (cour agrandie de 10 %)",
            "sols": [agrandir(v) for v in SOLS], "murs": [agrandir(m) for m in MURS],
            "volumes": [agrandir(v) for v in VOLUMES], "voisins": [agrandir(v) for v in VOISINS],
            "toits": [agrandir(v) for v in TOITS], "boules": [agrandir(v) for v in BOULES],
            "coulures": [agrandir(v) for v in COULURES], "taches": [agrandir(v) for v in TACHES],
            "limites": [agrandir(v) for v in LIMITES]}
    matieres(lieu)
    marquer_modeles(lieu)
    (RACINE / "jeu/donnees/lieu.json").write_text(json.dumps(lieu, indent=1, ensure_ascii=False), encoding="utf-8")
    (RACINE / "docs/plan_cour.svg").write_text(plan_svg(lieu), encoding="utf-8")
    trace = [tuple(c * CORRECTION_ECHELLE for c in q) for q in PARCOURS]
    trace = gps.redecouper(gps.lisser(gps.redecouper(trace, 0.25), 9), 0.5)
    points = [format_route.point(x, y, 0.0, LARGEUR_PARCOURS_M, "beton", "video") for x, y in trace]
    format_route.ecrire(RACINE / "jeu/donnees/route.json", "Parcours dans la cour, retrouvé d'après la vidéo.",
                        None, points)
    print(f"{len(MURS)} murs, {len(VOLUMES)} volumes, {len(VOISINS)} voisins")
    for texte, a, b, _ in COTES:
        print(f"  {texte} : {math.dist(a, b) * CORRECTION_ECHELLE:.2f} m")


if __name__ == "__main__":
    main()
