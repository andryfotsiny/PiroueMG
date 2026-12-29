# Décisions

## 29/12/2026
1. **Prototype gardé** sous le tag Git `prototype`.
2. **Deux fichiers pour le jeu** : `route.json` (où l'on roule) et `lieu.json` (murs, portes, sol).
   Une route est une ligne avec une largeur, elle ne peut pas décrire une cour.
3. **Les trajets d'origine restent où ils sont**, sans passer par `donnees/brut/`, car ils ne doivent
   pas être déplacés. Les résultats vont dans `donnees/traite/`.
4. **Pas de dossiers vides.** Les places prévues sont décrites dans `ARCHITECTURE.md`.
5. **Aucun décor imaginaire.** Ce qui n'est pas visible reste vide ou gris, et est signalé.
6. **Maisons voisines** visibles dans les vidéos, surtout la grande rouge : elles sont gardées, en
   volumes simples avec leurs couleurs, marquées « estimé ».
7. **Moto rouge garée, seau, cartons** : non reproduits, sauf demande.
8. **`aligner_frames.py`** est une copie de trajet-3d. Une option `--sortie` a été ajoutée pour ne pas
   écrire dans les originaux. Le projet trajet-3d n'est pas modifié.
9. **Quota** : les images des vidéos sont regardées en planches ; seuls les détails utiles sont
   ouverts en grand.
10. **Le dépôt reste local.** Il contient la position et des images de la maison : à rediscuter avant
    toute mise en ligne.
11. **Cour plate**, portes de la maison B fermées, niches gardées, meuble blanc enlevé, 2 portes à la
    maison A côté passage (voir `INVENTAIRE_COUR.md`).
12. **COLMAP** (pycolmap 4.2.1, dans `.venv`, hors Git) donne la forme de la cour. L'échelle vient du
    mètre ruban : 2 portes du garage = 5 m.
13. **`lieu.json`** est produit par `outils/creer_lieu.py`, avec le plan `docs/plan_cour.svg`.
