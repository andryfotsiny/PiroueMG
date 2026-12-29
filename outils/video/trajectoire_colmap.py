#!/usr/bin/env python3
"""Retrouve la position de la caméra et des points 3D de la cour, avec COLMAP.

La forme est bonne, mais l'ÉCHELLE est inconnue : elle sera fixée par les mesures au mètre ruban.
Lancer :  .venv/bin/python outils/video/trajectoire_colmap.py
Résultat : donnees/traite/colmap/ (hors Git)
"""
import json
import shutil
import subprocess
from pathlib import Path

import pycolmap

RACINE = Path(__file__).resolve().parents[2]
SORTIE = RACINE / "donnees" / "traite" / "colmap"
IMAGES_PAR_SECONDE = 4
LARGEUR, HAUTEUR = 1920, 1080


def trajets():
    for sens in ("aller", "retour"):
        (dossier,) = (RACINE / "donnees").glob(f"test-3-reel_*_{sens}/test-3-reel/trajet_*")
        yield sens, dossier


def calibration(info):
    """Calibration du capteur (4000x3000) ramenée à la vidéo : recadrage 16:9 centré, puis réduction."""
    objectif = info["reglages"]["camera_objectif"]
    fx, fy, cx, cy, _ = objectif["calibration_intrinseque_fx_fy_cx_cy_s"]
    k1, k2, _k3, p1, p2 = objectif["distorsion"]
    l_capteur, h_capteur = objectif["pixels_capteur"]
    e = LARGEUR / l_capteur
    haut_coupe = (h_capteur - HAUTEUR / e) / 2
    return [fx * e, fy * e, cx * e, (cy - haut_coupe) * e, k1, k2, p1, p2]


def main():
    images = SORTIE / "images"
    if SORTIE.exists():
        shutil.rmtree(SORTIE)
    images.mkdir(parents=True)
    for sens, dossier in trajets():
        params = calibration(json.loads((dossier / "info.json").read_text()))
        # Le numéro du fichier est l'indice de l'image dans la vidéo (voir frames_alignees.csv).
        pas = round(30 / IMAGES_PAR_SECONDE)
        subprocess.run(["ffmpeg", "-v", "error", "-i", str(dossier / "video_001.mp4"),
                        "-vf", f"select=not(mod(n\\,{pas}))", "-fps_mode", "passthrough",
                        "-frame_pts", "0", "-q:v", "2", str(images / f"{sens}_%04d.jpg")], check=True)
    print("calibration :", [round(v, 4) for v in params])
    print("images :", len(list(images.iterdir())))

    base = SORTIE / "base.db"
    lecteur = pycolmap.ImageReaderOptions(camera_model="OPENCV",
                                          camera_params=",".join(map(str, params)))
    extraction = pycolmap.FeatureExtractionOptions()
    extraction.sift.max_num_features = 4096      # 8192 par défaut : 4 fois plus lent à comparer
    pycolmap.set_random_seed(0)
    pycolmap.extract_features(base, images, camera_mode=pycolmap.CameraMode.SINGLE, reader_options=lecteur,
                              extraction_options=extraction)
    pycolmap.match_exhaustive(base)

    options = pycolmap.IncrementalPipelineOptions()
    options.ba_refine_focal_length = False       # calibration du téléphone gardée telle quelle
    options.ba_refine_principal_point = False
    options.ba_refine_extra_params = False
    modeles = pycolmap.incremental_mapping(base, images, SORTIE, options)
    for i, m in modeles.items():
        noms = [im.name for im in m.images.values() if im.has_pose]
        print(f"modèle {i} : {sum(n.startswith('aller') for n in noms)} aller, "
              f"{sum(n.startswith('retour') for n in noms)} retour, {m.num_points3D()} points, "
              f"erreur {m.compute_mean_reprojection_error():.2f} px")


if __name__ == "__main__":
    main()
