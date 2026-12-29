"""Lancer :  python3 -m unittest discover -s outils/tests"""
import math
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import creer_route
import format_route
from sources import gps, invente


class Conversion(unittest.TestCase):
    def test_origine(self):
        self.assertEqual(gps.latlon_vers_metres(-21.4, 47.1, -21.4, 47.1), (0.0, 0.0))

    def test_un_degre_vers_le_nord(self):
        x, y = gps.latlon_vers_metres(-20.4, 47.1, -21.4, 47.1)
        self.assertAlmostEqual(x, 0.0)
        self.assertAlmostEqual(y, 111195, delta=1)

    def test_est_raccourci_par_la_latitude(self):
        x, y = gps.latlon_vers_metres(-60.0, 11.0, -60.0, 10.0)
        self.assertAlmostEqual(x, 111195 / 2, delta=1)      # cos(60°) = 0,5
        self.assertAlmostEqual(y, 0.0)


class Trace(unittest.TestCase):
    def test_lissage_garde_les_extremites(self):
        pts = [(0, 0), (1, 5), (2, -5), (3, 0)]
        res = gps.lisser(pts, 3)
        self.assertEqual((res[0], res[-1]), ((0, 0), (3, 0)))

    def test_redecoupage_regulier(self):
        res = gps.redecouper([(0, 0), (2.5, 0), (10, 0)], 1.0)
        self.assertEqual(len(res), 11)
        for a, b in zip(res, res[1:]):
            self.assertAlmostEqual(math.dist(a, b), 1.0)

    def test_virage_a_gauche(self):
        pts = [(float(i), 0.0) for i in range(10)]          # vers l'est
        fin = invente.prolonger(pts, [("virage", 90.0, 50.0), ("droit", 10.0)], 1.0)
        self.assertAlmostEqual(invente.cap(fin[-2], fin[-1]), math.pi / 2)   # vers le nord


class Format(unittest.TestCase):
    def setUp(self):
        self.p = format_route.point(0, 0, 0, 6.0, "bitume", "gps")

    @unittest.skipUnless(creer_route.GPS_CSV.exists(), "trajet GPS privé, absent de GitHub")
    def test_route_actuelle_valide(self):
        origine, points = creer_route.construire()
        format_route.verifier({"points": points})
        for a, b in zip(points, points[1:]):
            d = math.dist((a["x"], a["y"]), (b["x"], b["y"]))
            self.assertLess(d, 1.1)

    def test_invente_jamais_reel(self):
        self.assertFalse(format_route.point(0, 0, 0, 6.0, "bitume", "invente")["reel"])
        faux = dict(self.p, source="invente")               # reel resté à True
        with self.assertRaises(ValueError):
            format_route.verifier({"points": [self.p, faux]})

    def test_champ_manquant_refuse(self):
        faux = dict(self.p)
        del faux["z"]
        with self.assertRaises(ValueError):
            format_route.verifier({"points": [self.p, faux]})


if __name__ == "__main__":
    unittest.main()
