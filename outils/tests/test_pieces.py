"""Contrôles de la liste du garage : rien d'inventé sans le dire, et des effets raisonnables."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import creer_pieces as p

EFFETS = {"puissance", "poussee", "vitesse", "freinage", "adherence", "conso", "poids", "depart", "angle", "plongee", "tenue", "grave", "cylindree", "bas", "haut", "bruit", "gros"}


class Pieces(unittest.TestCase):
    def test_noms_uniques_et_liens(self):
        pieces = [x["id"] for x in p.PIECES]
        plus = [x["id"] for x in p.AMELIORATIONS]
        self.assertEqual(len(pieces + plus), len(set(pieces + plus)))
        for a in p.AMELIORATIONS:
            with self.subTest(a["id"]):
                self.assertIn(a["piece"], pieces)
                self.assertTrue(set(a["demande"]) <= set(plus) - {a["id"]})
                self.assertTrue(a["effets"] and set(a["effets"]) <= EFFETS)
                self.assertEqual(a["source"], "valeur de jeu")
        self.assertTrue({e["piece"] for e in p.ENTRETIEN} <= set(pieces))

    def test_source_de_chaque_piece(self):
        for x in p.PIECES:
            with self.subTest(x["id"]):
                self.assertIn(x["categorie"], p.CATEGORIES)
                self.assertTrue(x["source"] == p.INCONNU or "manuel" in x["source"] or "photos" in x["source"])
                if x["source"] == p.INCONNU:
                    self.assertEqual(x["origine"], p.INCONNU)

    def test_echappements(self):
        e = p.ECHAPPEMENTS
        vraies = ("kymco", "hkr", "jm", "sc project", "akrapov", "yoshimura", "malossi", "polini", "ncy", "naraku")
        self.assertEqual([c["mm"] for c in e["calibres"]], [26, 28, 29, 32, 35])
        for m in e["modeles"]:
            with self.subTest(m["id"]):
                self.assertFalse(any(v in (m["marque"] + m["modele"]).lower() for v in vraies))
                self.assertTrue(set(m["matieres"]) <= set(e["matieres"]))
                self.assertTrue(set(m["effets"]) <= EFFETS)
                self.assertIn(m["etiquette"], p.ETIQUETTES[2:])      # inventé : jamais « confirmé »
                self.assertEqual(m["source"], p.DESSIN)
                self.assertNotIn(":", m["id"])

    def test_cylindree_du_manuel(self):
        self.assertAlmostEqual(p.cylindree(59), 149, delta=0.5)
        self.assertAlmostEqual(p.cylindree(63), 170, delta=0.5)

    def test_moto_reste_un_scooter(self):
        vitesse, temps, arret = p.performances([])
        self.assertAlmostEqual(arret, 13.3, delta=0.3)      # même chiffre que le banc du jeu
        self.assertAlmostEqual(vitesse, 107, delta=2)      # comme dans le jeu, pilote assis
        plus_vite = p.performances([a["id"] for a in p.AMELIORATIONS if a["id"] != "galets_legers"])
        self.assertLess(plus_vite[0], 135)
        self.assertLess(p.performances(["piston_63"])[1], temps)


if __name__ == "__main__":
    unittest.main()
