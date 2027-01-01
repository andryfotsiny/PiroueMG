"""La RN7 du jeu : en mètres, sans position GPS, avec ses sources."""
import json
import math
import re
import unittest


class RouteRn7(unittest.TestCase):
    def setUp(self):
        self.texte = open("jeu/donnees/route_rn7.json", encoding="utf-8").read()
        self.r = json.loads(self.texte)

    def test_pas_de_position_gps(self):
        self.assertIsNone(re.search(r"-21\.[345]\d{2,}|47\.[012]\d{2,}|latitude|longitude", self.texte))

    def test_decor_sans_gps_ni_nom(self):
        texte = open("jeu/donnees/route_rn7_decor.json", encoding="utf-8").read()
        self.assertIsNone(re.search(r"-21\.[345]\d{2,}|latitude|longitude|name", texte))
        self.assertIn("OpenStreetMap", texte)

    def test_sources(self):
        self.assertIn("OpenStreetMap", self.r["credit"])
        self.assertIn("Copernicus", self.r["credit_altitude"])
        self.assertEqual(self.r["largeur_precision"], "estimée")

    def test_villages_plus_larges_mais_pas_les_ponts(self):
        r = self.r
        self.assertEqual((r["largeur"], r["largeur_village"], len(r["villages"])), (6.0, 7.0, 3))
        marge = r["passage"] / r["pas"]
        for a, b in r["villages"]:
            for c, d in r["ponts"]:
                self.assertTrue(b + marge < c or d < a - marge)

    def test_cinq_kilometres_sans_saut(self):
        p = self.r["points"][self.r["depart"]:self.r["arrivee"] + 1]
        pas = [math.dist(a[:2], b[:2]) for a, b in zip(p, p[1:])]
        self.assertAlmostEqual(sum(pas), 5000, delta=15)
        self.assertLess(max(pas), 3.1)
        self.assertLess(max(abs(a[2] - b[2]) for a, b in zip(p, p[1:])), 0.25)


if __name__ == "__main__":
    unittest.main()
