"""Liste des pièces du GARAGE : écrit jeu/donnees/pieces.json et calcule l'effet des améliorations.

    python3 outils/creer_pieces.py

Sources des pièces d'origine : le manuel du G6 et les photos de Michel. Ce qui n'y est pas est écrit « inconnu ».
Les améliorations sont inventées pour le jeu : leurs effets sont des valeurs de jeu, pas des mesures.
"""
import json
import math
from pathlib import Path

RACINE = Path(__file__).resolve().parents[1]
INCONNU = "inconnu"
CATEGORIES = ["moteur", "transmission", "échappement", "freins", "suspension", "roues", "carénages", "électricité"]
FICHE = "manuel, page 9-1"


def piece(id_, nom, categorie, fiche, valeur, source, objet=None):
    """`objet` : morceau du modèle 3D où la pièce se trouve, ou None si elle n'est pas encore dessinée."""
    return {"id": id_, "nom": nom, "categorie": categorie, "fiche": fiche, "origine": valeur, "source": source, "objet_3d": objet}


PIECES = [
    piece("piston", "Piston", "moteur", "Il monte et descend dans le cylindre. L'explosion le pousse, et c'est ce qui fait avancer la moto.",
          "59 mm de large", FICHE),
    piece("cylindre", "Cylindre", "moteur", "Le tube où glisse le piston. Sa largeur et la course du piston donnent la cylindrée.",
          "149 cm³, course 54,5 mm", FICHE, "Moteur"),
    piece("culasse", "Culasse", "moteur", "Le couvercle du cylindre. L'air et l'essence y entrent, les gaz brûlés en sortent.",
          "compression 10,4 (manuel 2017) ou 10,6 (manuel 2015)", FICHE + " ; manuel 2015, page 9-2", "Moteur"),
    piece("vilebrequin", "Vilebrequin", "moteur", "Il change le va-et-vient du piston en rotation.", INCONNU, INCONNU),
    piece("papillon", "Injection et papillon", "moteur", "Quand tu tires le gaz, le papillon s'ouvre et l'injection envoie l'essence.",
          "injection ; taille inconnue", "manuel, page PDF 75", "Admission"),
    piece("filtre_air", "Filtre à air", "moteur", "Il arrête la poussière avant le moteur.", "en papier", "manuel, page PDF 58", "Admission"),
    piece("bougie", "Bougie", "moteur", "Elle fait l'étincelle qui allume l'essence.", "type CR8E, écart 0,7 à 0,8 mm", FICHE),
    piece("boitier", "Boîtier électronique", "moteur", "Il commande l'injection et l'étincelle. C'est lui qui coupe le moteur quand il tourne trop vite.", INCONNU, INCONNU),
    piece("huile", "Huile moteur", "moteur", "Elle graisse et refroidit les pièces qui frottent.", "0,9 litre", FICHE),
    piece("ventilateur", "Ventilateur", "moteur", "Il souffle de l'air pour refroidir le moteur.", INCONNU, "photos de Michel", "Moteur"),

    piece("variateur", "Variateur", "transmission", "Il change le rapport tout seul : court au départ, long quand tu vas vite.",
          "automatique (CVT)", FICHE, "Transmission"),
    piece("galets", "Galets du variateur", "transmission", "Petits rouleaux qui poussent le variateur. Leur poids change le caractère de la moto.",
          INCONNU, INCONNU),
    piece("courroie", "Courroie", "transmission", "Elle porte la force du variateur vers la roue arrière.", "taille inconnue", "manuel 2015, page 7-2"),
    piece("embrayage", "Embrayage", "transmission", "Il colle tout seul quand le moteur monte en tours, et la moto part.",
          "à sec, centrifuge", FICHE),
    piece("engrenages", "Engrenages de la roue", "transmission", "Ils ralentissent la rotation et donnent de la force à la roue.",
          "120 ml d'huile ; rapport inconnu", FICHE, "Transmission"),

    piece("pot", "Pot d'échappement", "échappement", "Il sort les gaz et baisse le bruit.", INCONNU, "photos de Michel", "Echappement"),
    piece("collecteur", "Tuyau d'échappement", "échappement", "Il relie le moteur au pot.", INCONNU, "photos de Michel", "Echappement"),
    piece("sonde", "Sonde à oxygène", "échappement", "Elle mesure les gaz pour régler l'injection.", INCONNU, "manuel, page PDF 72"),

    piece("disque_avant", "Disque et étrier avant", "freins", "L'étrier serre le disque et ralentit la roue avant.", INCONNU, "photos de Michel", "RoueAvant"),
    piece("plaquettes", "Plaquettes de frein", "freins", "Elles frottent sur le disque et s'usent. Une marque dit quand les changer.",
          INCONNU, "manuel, page PDF 52"),
    piece("frein_arriere", "Frein arrière", "freins", "Moins fort que l'avant, il garde la moto stable.", INCONNU, "photos de Michel", "RoueArriere"),
    piece("liquide_frein", "Liquide de frein", "freins", "Il porte la force de ta main jusqu'à l'étrier.", INCONNU, "manuel, page PDF 53"),

    piece("fourche", "Fourche avant", "suspension", "Elle tient la roue avant et avale les bosses.", INCONNU, "photos de Michel", "FourcheBasse"),
    piece("amortisseurs", "Amortisseurs arrière", "suspension", "Un ressort de chaque côté pour garder la roue au sol.", INCONNU, "photos de Michel", "Ressorts"),

    piece("pneu_avant", "Pneu avant", "roues", "Il dirige et freine.", "110/70-12, 25 psi", FICHE + " et page PDF 55", "RoueAvant"),
    piece("pneu_arriere", "Pneu arrière", "roues", "Il pousse la moto.", "120/70-12, 28 psi (130/70-12 lu sur les photos)",
          FICHE + ", page PDF 55 et photos de Michel", "RoueArriere"),
    piece("jantes", "Jantes", "roues", "Elles portent les pneus. Plus légères, la moto change mieux de vitesse.", "12 pouces ; poids inconnu", FICHE, "RoueAvant"),

    piece("face_avant", "Face avant et tablier", "carénages", "Ils coupent le vent et protègent les jambes.", "rouge", "photos de Michel", "FaceAvant"),
    piece("flancs", "Flancs et arrière", "carénages", "La coque autour de la selle.", "rouge et noir", "photos de Michel", "FlancGauche"),
    piece("selle", "Selle", "carénages", "La place du pilote et du passager. Le coffre à casque est dessous.", "deux places", "photos de Michel", "Selle"),
    piece("retroviseurs", "Rétroviseurs", "carénages", "Pour voir derrière.", INCONNU, "photos de Michel", "Direction"),

    piece("batterie", "Batterie", "électricité", "Elle donne le courant au démarreur.", "12 V, 9 Ah", FICHE),
    piece("feux", "Phare et feux", "électricité", "Pour voir et être vu.", INCONNU, "manuel et photos de Michel", "FeuArriere"),
]


def cylindree(diametre, course=54.5):
    return math.pi * (diametre / 20) ** 2 * course / 10


GAIN_170 = round((cylindree(63) / cylindree(59) - 1) * 100)      # %, calculé : la force suit la cylindrée


def amelioration(id_, piece_, nom, fiche, km, demande=(), fragile=False, sans_limiteur=False, **effets):
    """fragile : la fiche affiche « fiabilité réduite ». Effets : puissance, poussee, vitesse, freinage, adherence, conso en % ; poids en kg ; cylindree en cm³ ; depart en s ; angle en degrés ; plongee, tenue (sur les bosses) et grave (son) en %."""
    return {"id": id_, "piece": piece_, "nom": nom, "fiche": fiche, "km": km, "demande": list(demande), "effets": effets,
            "source": "valeur de jeu", "fragile": fragile, "sans_limiteur": sans_limiteur}


AMELIORATIONS = [
    amelioration("piston_63", "piston", "Piston 63 mm (kit 170)", f"Cylindre plus large : {cylindree(63):.0f} cm³ au lieu de 149. Il boit un peu plus.", 20, fragile=True,
                 puissance=GAIN_170, poussee=GAIN_170, conso=10, cylindree=round(cylindree(63) - cylindree(59))),
    amelioration("culasse_sport", "culasse", "Culasse sport", "Le moteur respire mieux en haut.", 35, ["piston_63"], fragile=True, puissance=4),
    amelioration("papillon_large", "papillon", "Papillon large", "Plus d'air et plus d'essence.", 35, ["piston_63"], puissance=3, conso=4),
    amelioration("boitier_libre", "boitier", "Sans limiteur (boîtier)", "Le moteur n'est plus coupé. La cour n'a plus sa petite limite : attention aux murs !", 20,
                 fragile=True, sans_limiteur=True, vitesse=6, conso=3),
    amelioration("filtre_sport", "filtre_air", "Filtre sport", "L'air passe plus facilement.", 5, puissance=2),
    amelioration("variateur_sport", "variateur", "Variateur sport", "Le moteur reste mieux dans ses bons tours.", 10, poussee=8),
    amelioration("galets_legers", "galets", "Galets légers", "Départ plus vif, mais un peu moins de vitesse.", 2, poussee=6, vitesse=-3),
    amelioration("galets_lourds", "galets", "Galets lourds", "Plus de vitesse, mais départ plus mou.", 2, poussee=-6, vitesse=3),
    amelioration("embrayage_sport", "embrayage", "Embrayage sport", "Il colle plus vite au départ.", 10, depart=-0.15),
    amelioration("engrenages_longs", "engrenages", "Engrenages longs", "Pour la vitesse, sur une longue route.", 35, ["piston_63"], vitesse=5, poussee=-6),
    amelioration("disque_large", "disque_avant", "Grand disque avant", "Il freine plus fort.", 20, freinage=3),
    amelioration("plaquettes_sport", "plaquettes", "Plaquettes sport", "Elles mordent mieux.", 5, freinage=3),
    amelioration("fourche_ferme", "fourche", "Fourche ferme", "L'avant plonge moins au freinage.", 10, plongee=-30),
    amelioration("amortisseurs_sport", "amortisseurs", "Amortisseurs sport", "Les pneus restent mieux au sol sur les bosses.", 20, tenue=40, plongee=-10, angle=2),
    amelioration("pneus_tendres", "pneu_arriere", "Pneus tendres (avant et arrière)", "Ils collent mieux, mais roulent un peu moins vite.", 10, adherence=6, vitesse=-1),
    amelioration("jantes_legeres", "jantes", "Jantes légères", "Moins de poids sur les roues.", 20, poids=-2),
    amelioration("carenages_legers", "flancs", "Carénages légers", "Coque plus fine.", 35, poids=-3),
    amelioration("selle_solo", "selle", "Selle une place", "Plus légère, pour rouler seul.", 20, poids=-1.5),
]
# --- Échappements : on choisit un modèle, puis le calibre, le tuyau, la matière et la chicane ---
# Marques inventées. Pour en ajouter une : une ligne de plus ici, l'écran du garage la montre tout seul.
ETIQUETTES = ["origine confirmée", "adaptable, compatible confirmée", "préparation à vérifier", "générique, pour la démonstration"]
DESSIN = "dessin du jeu"


def echappement(id_, marque, modele, texte, km, forme, matieres, chicane_amovible, silencieux, sortie, **effets):
    """gros : part du son « gros calibre », en %. silencieux : (longueur, largeur) en mm, dehors ; sortie : (avec chicane, sans chicane) en mm, dedans."""
    return {"id": id_, "marque": marque, "modele": modele, "fiche": texte, "km": km, "forme": forme, "matieres": matieres,
            "chicane_amovible": chicane_amovible, "silencieux": list(silencieux), "sortie": list(sortie), "effets": effets,
            "etiquette": ETIQUETTES[3], "source": DESSIN}


ECHAPPEMENTS = {
    "origine": {"id": "origine", "marque": "Origine", "modele": "", "fiche": "Le pot de ton scooter, avec son vrai son.", "km": 0, "forme": "origine",
                "etiquette": ETIQUETTES[0], "source": "photos de Michel"},
    "modeles": [
        echappement("fosa_noir", "Fosa Performance", "Ligne noire", "Ligne courte et noire, silencieux ovale.", 3, "ovale",
                    ["acier", "aluminium", "carbone"], False, (260, 95), (30, 30), puissance=2, poids=-1.0, grave=1, bruit=2, gros=30),
        echappement("vorona_rond", "Vorona Sport", "Rond long", "Silencieux rond et long, le plus calme.", 8, "rond",
                    ["inox", "acier", "titane"], True, (340, 100), (28, 45), puissance=2, poids=-1.0, grave=4, bruit=1, gros=10),
        echappement("tsiory_bleu", "Tsiory Tech", "Hexa bleu", "Silencieux court à six faces, reflets bleus.", 20, "hexagonal",
                    ["titane", "inox"], True, (280, 110), (30, 50), puissance=3, poids=-1.0, grave=2, bruit=2, gros=45),
    ],
    "calibres": [{"mm": 26}, {"mm": 28}, {"mm": 29}, {"mm": 32}, {"mm": 35, "demande": "piston_63"}],      # dedans, côté moteur
    "tuyaux": {"court": {"nom": "Court", "mm": 420, "effets": {"bas": -1, "haut": 1}},
               "long": {"nom": "Long", "mm": 520, "effets": {"bas": 1.5, "haut": -1, "poids": 0.2}}},
    "matieres": {"acier": {"nom": "Acier", "poids": 0.4}, "inox": {"nom": "Inox", "poids": 0.0}, "aluminium": {"nom": "Alu", "poids": -0.4},
                 "titane": {"nom": "Titane", "poids": -0.7}, "carbone": {"nom": "Carbone", "poids": -0.8}},
    "sans_chicane": {"bas": -1.5, "haut": 1.5, "bruit": 4, "gros": 25},
    "paroi_mm": 1.5,
    # Le bon calibre suit la racine de la cylindrée. 26 mm pour 149 cm³ : estimé d'après un joint vendu pour le G6
    "bon_calibre": {"mm": 26, "cylindree": 149},
    # Par mm de trop : on perd en bas, on gagne en haut, puis de moins en moins. Par mm qui manque : l'inverse
    "par_mm": {"trop_bas": -1.2, "trop_haut": 1.7, "trop_haut_carre": -0.17, "manque_bas": 0.5, "manque_haut": -1.5, "grave": 0.6, "gros": 8},
    "etiquettes": ETIQUETTES,
}

COULEURS = [{"id": i, "nom": n, "couleur": c, "source": s} for i, n, c, s in [
    ("rouge", "Rouge d'origine", "#a01226", "photos de Michel"), ("noir", "Noir brillant", "#121214", "valeur de jeu"),
    ("blanc", "Blanc", "#e6e6e2", "valeur de jeu"), ("bleu", "Bleu nuit", "#17305f", "valeur de jeu"),
    ("vert", "Vert", "#1f6b45", "valeur de jeu"), ("jaune", "Jaune", "#e0a91c", "valeur de jeu")]]

# Vrais entretiens, lus dans le manuel : ils peuvent devenir un petit jeu d'atelier
ENTRETIEN = [
    {"piece": "huile", "action": "changer", "premier_km": 300, "tous_les_km": 1000, "source": "manuel, pages PDF 50 et 59"},
    {"piece": "filtre_air", "action": "regarder", "premier_km": None, "tous_les_km": 2000, "source": "manuel, page PDF 58"},
    {"piece": "filtre_air", "action": "changer", "premier_km": None, "tous_les_km": 5000, "source": "manuel, page PDF 58"},
    {"piece": "engrenages", "action": "changer l'huile", "premier_km": 300, "tous_les_km": 3000, "source": "manuel, page PDF 62"},
    {"piece": "liquide_frein", "action": "changer", "premier_km": None, "tous_les_km": 10000, "source": "manuel, page PDF 53"},
    {"piece": "bougie", "action": "changer", "premier_km": None, "tous_les_km": 10000, "source": "manuel 2015, page 7-2"},
    {"piece": "courroie", "action": "regarder", "premier_km": 2000, "tous_les_km": 5000, "source": "manuel 2015, page 7-2"},
    {"piece": "variateur", "action": "changer le filtre", "premier_km": None, "tous_les_km": 5000, "source": "manuel 2015, page 7-6"},
]


def performances(choix):
    """Mêmes forces que moto_physique.gd, plein gaz, pilote assis : la vitesse maximale est celle où l'air
    et les pneus mangent toute la force. Renvoie (vitesse maximale km/h, temps de 0 à 60 km/h, freinage depuis 50 km/h)."""
    e = {}
    for a in AMELIORATIONS:
        if a["id"] in choix:
            for k, v in a["effets"].items():
                e[k] = e.get(k, 0) + v
    plus = lambda k: 1 + e.get(k, 0) / 100
    poids = 128 + 65 + e.get("poids", 0)
    puissance, poussee = 8300 * plus("puissance"), 700 * plus("poussee")
    limite, en_haut = 34 * plus("vitesse"), plus("vitesse") ** 2.75
    prise = 0.55 + e.get("depart", 0)
    v = t = 0.0
    dt, a60 = 0.005, None
    while t < 90:
        t += dt
        colle = min(t / prise, 1)
        reste = min(max((limite - v) / (0.06 * limite), 0), 1)
        tours = 2400 + v * 3.6 * 55 + 1300 * max(1 - v / limite, 0)
        x = min(max((tours - 5200) / 1800, 0), 1)
        reste *= 1 + (en_haut - 1) * x * x * (3 - 2 * x)      # la force en haut, comme courbe_moteur.gd
        force = min(poussee, puissance / max(v, 0.1)) * reste * colle * colle
        v = max(v + ((force - 0.28 * v * v) / poids - 0.018 * 9.81) * dt, 0)
        if a60 is None and v * 3.6 >= 60:
            a60 = t
    # Freinage depuis 50 km/h, les deux leviers, comme freins.gd avec l'ABS
    mu, serrage = 0.9 * plus("adherence"), min(0.8 * plus("freinage"), 0.98)
    f, arret, x, transfert = 50 / 3.6, 0.0, 0.0, 0.0
    while f > 0:
        x = min(x + dt * (0.7 / 0.25 if x < 0.7 else 0.3), 1)
        avant = 0.42 + transfert * 0.60 / (1.26 * 9.81)
        total = sum(min(x * k * serrage, 0.95 * mu * 9.81 * part) for k, part in ((7.5, avant), (3.75, 1 - avant)))
        transfert += (total - transfert) * (1 - math.exp(-10 * dt))
        f -= (total + 0.018 * 9.81 + 0.28 * f * f / poids + 0.7 * (f > 3.3)) * dt
        arret += max(f, 0) * dt
    return v * 3.6, a60, arret


def main():
    donnees = {"version": 1, "note": "Pièces d'origine : manuel et photos. Améliorations : valeurs de jeu, pas des mesures.",
               "categories": CATEGORIES, "pieces": PIECES, "ameliorations": AMELIORATIONS, "echappements": ECHAPPEMENTS, "couleurs": COULEURS, "entretien": ENTRETIEN}
    (RACINE / "jeu/donnees/pieces.json").write_text(json.dumps(donnees, indent=1, ensure_ascii=False), encoding="utf-8")
    print(f"{len(PIECES)} pièces, {len(AMELIORATIONS)} améliorations, {len(ECHAPPEMENTS["modeles"])} échappements, {len(COULEURS)} couleurs")
    print(f"59 mm : {cylindree(59):.1f} cm3 ; 63 mm : {cylindree(63):.1f} cm3 ({GAIN_170:+d} %)")
    tout = [a["id"] for a in AMELIORATIONS]
    cas = [("d'origine", [])] + [(a["id"], [a["id"]]) for a in AMELIORATIONS]
    cas += [("tout, départ", [i for i in tout if i not in ("galets_lourds", "engrenages_longs")]), ("tout, vitesse", [i for i in tout if i != "galets_legers"])]
    for nom, choix in cas:
        print("%-20s %5.1f km/h   0-60 : %5.2f s   50-0 : %4.1f m" % (nom, *performances(choix)))


if __name__ == "__main__":
    main()
