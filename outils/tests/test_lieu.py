"""Contrôles de lieu.json : une ouverture hors du mur ou un volume à l'envers se verrait mal dans le jeu."""
import json
import math
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import creer_lieu


class Lieu(unittest.TestCase):
    def test_ouvertures_dans_leur_mur(self):
        for m in creer_lieu.MURS:
            fin = 0.0
            for o in sorted(m["ouvertures"], key=lambda o: o["debut"]):
                with self.subTest(mur=m["nom"], debut=o["debut"]):
                    self.assertGreaterEqual(o["debut"], fin)
                    self.assertLess(o["bas"], o["haut"])
                    self.assertLessEqual(o["haut"], m["hauteur"])
                fin = o["debut"] + o["largeur"]
            self.assertLessEqual(fin, math.dist(m["a"], m["b"]))

    def test_volumes_ont_une_hauteur(self):
        for v in creer_lieu.VOLUMES + creer_lieu.VOISINS:
            with self.subTest(nom=v["nom"]):
                self.assertLess(v["bas"], v["haut"])
                self.assertGreaterEqual(len(v["contour"]), 3)

    def test_mesure_du_garage(self):
        garage = creer_lieu.MURS[0]
        d, g = garage["ouvertures"]
        self.assertAlmostEqual(g["debut"] + g["largeur"] - d["debut"], 5.0, delta=0.05)

    def test_voisins_marques_estimes(self):
        for v in creer_lieu.VOISINS + creer_lieu.MURS_VOISINS:
            self.assertEqual(v["precision"], "estimé")

    def test_agrandir(self):
        ancien = creer_lieu.CORRECTION_ECHELLE
        try:
            creer_lieu.CORRECTION_ECHELLE = 2.0
            m = creer_lieu.agrandir(creer_lieu.MURS[0])
            self.assertAlmostEqual(m["hauteur"], 5.2)
            self.assertAlmostEqual(m["bas"]["hauteur"], 2.64)
            self.assertAlmostEqual(m["ouvertures"][0]["largeur"], 4.2)
            self.assertEqual(m["couleur"], creer_lieu.VERT)
        finally:
            creer_lieu.CORRECTION_ECHELLE = ancien


class Modeles(unittest.TestCase):
    def test_chaque_modele_existe_et_remplace_quelque_chose(self):
        lieu = json.loads((creer_lieu.RACINE / "jeu/donnees/lieu.json").read_text(encoding="utf-8"))
        for nom in lieu["modeles"]:
            self.assertTrue((creer_lieu.RACINE / f"jeu/monde/decor/lieu/{nom}.glb").exists(), nom)
            self.assertTrue((creer_lieu.RACINE / f"jeu/monde/decor/lieu/textures/{nom}_ombre.png").exists(), nom)
            remplaces = [e for g in ("murs", "volumes", "toits") for e in lieu[g] if e.get("modele") == nom]
            self.assertGreater(len(remplaces), 1, nom)

    def test_images_d_ombre_legeres(self):
        piste = list((creer_lieu.RACINE / "jeu/monde/piste/textures").glob("*.import"))
        self.assertGreater(len(piste), 7)
        for f in piste + list((creer_lieu.RACINE / "jeu/monde/decor/lieu/textures").glob("*_ombre.png.import")):
            reglages = f.read_text(encoding="utf-8")
            self.assertIn("compress/mode=2", reglages, f.name)
            self.assertIn("mipmaps/generate=true", reglages, f.name)


class Matieres(unittest.TestCase):
    def test_chaque_element_a_une_matiere_qui_existe(self):
        lieu = json.loads((creer_lieu.RACINE / "jeu/donnees/lieu.json").read_text(encoding="utf-8"))
        textures = creer_lieu.RACINE / "jeu/monde/decor/lieu/textures"
        noms = {e[c] for g in ("sols", "murs", "volumes", "voisins", "toits") for e in lieu[g]
                for c in ("matiere", "matiere_dessus") if c in e}
        for nom in noms - {"uni"}:
            self.assertTrue((textures / f"{nom}.png").exists(), nom)
            self.assertTrue((textures / f"{nom}_relief.png").exists(), nom)


if __name__ == "__main__":
    unittest.main()
