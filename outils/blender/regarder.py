"""Ouvre Blender et montre la construction de la cour, des échappements, des rétroviseurs ou du paysage, pièce par pièce, avec une phrase d'explication.

    blender --factory-startup --python outils/blender/regarder.py -- --partie facade|pignon|portes|passage|maison|garage|murs|echappement|paysage|retroviseurs|tete|nez|arriere [--captures dossier] [--vite]

Il n'y a rien à toucher. À la fin, le modèle reste ouvert : on peut tourner autour avec la molette appuyée.
Ce fichier n'enregistre rien dans le jeu : ce sont les fichiers creer_*.py qui créent les modèles.
"""
import sys
from pathlib import Path

import blf
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
import creer_echappements as echappements
import creer_facade as facade
import creer_garage as garage
import creer_maison_a as maison_a
import creer_moto as moto
import creer_passage as passage
import creer_paysage as paysage
import creer_pignon as pignon
import formes

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
CAPTURES = Path(ARGS[ARGS.index("--captures") + 1]) if "--captures" in ARGS else None
VITE = "--vite" in ARGS
PARTIES = {"garage": (garage, garage.etapes_garage), "murs": (garage, garage.etapes_murs), "maison": (maison_a, maison_a.etapes), "facade": (facade, facade.etapes), "pignon": (pignon, pignon.etapes),
           "portes": (passage, passage.etapes_portes), "passage": (passage, passage.etapes_passage), "echappement": (echappements, echappements.etapes), "paysage": (paysage, paysage.etapes),
           "retroviseurs": (moto, moto.etapes), "tete": (moto, moto.etapes_tete), "nez": (moto, moto.etapes_nez), "arriere": (moto, moto.etapes_arriere)}
MODULE, ETAPES = PARTIES[ARGS[ARGS.index("--partie") + 1] if "--partie" in ARGS else "facade"]
IMAGE = 0.04                             # s entre deux mouvements
POSE = 1.0 if VITE else 5.0              # s d'arrêt à la fin d'une étape
APPARITION = 0.5 if VITE else 4.0        # s pour faire apparaître toutes les pièces d'une étape

ecran = {"titre": "Préparation", "texte": "", "numero": 0}


def zone():
    fenetre = bpy.context.window_manager.windows[0]
    vue = max((a for a in fenetre.screen.areas if a.type == "VIEW_3D"), key=lambda a: a.width * a.height)
    return fenetre, vue, next(r for r in vue.regions if r.type == "WINDOW")


def couper(texte, taille, large):
    """Coupe la phrase en lignes qui tiennent dans la vue."""
    blf.size(0, taille)
    lignes, ligne = [], ""
    for mot in texte.split():
        if ligne and blf.dimensions(0, ligne + " " + mot)[0] > large:
            lignes.append(ligne)
            ligne = mot
        else:
            ligne = (ligne + " " + mot).strip()
    return lignes + [ligne]


def dessiner():
    region = bpy.context.region
    y = 30
    blf.enable(0, blf.SHADOW)
    blf.shadow(0, 5, 0, 0, 0, 1)
    for ligne in reversed(couper(ecran["texte"], 20, region.width - 60)):
        blf.size(0, 20)
        blf.color(0, 1, 1, 1, 1)
        blf.position(0, 30, y, 0)
        blf.draw(0, ligne)
        y += 28
    blf.size(0, 32)
    blf.color(0, 1, 0.8, 0.35, 1)
    blf.position(0, 30, y + 6, 0)
    blf.draw(0, ecran["titre"])
    blf.disable(0, blf.SHADOW)


def viser(r3d, point, distance, part):
    """Rapproche la vue du point regardé, sans à-coup."""
    if hasattr(MODULE, "REGARD"):            # le scooter a son propre repère, pas celui de la cour
        vers, cible = formes.b(MODULE.REGARD), formes.b(Vector(point))
    else:
        cible = formes.b(facade.place(point))
        vers = Vector((facade.N.x, facade.N.y, 0)) + Vector((facade.U.x, facade.U.y, 0)) * -0.35 + Vector((0, 0, 0.12))
    r3d.view_perspective = "PERSP"
    r3d.view_location = r3d.view_location.lerp(cible, part)
    r3d.view_rotation = r3d.view_rotation.slerp(vers.normalized().to_track_quat("Z", "Y"), part)
    r3d.view_distance += (distance - r3d.view_distance) * part


def deroulement():
    """Un pas à chaque appel. La valeur rendue est l'attente avant le pas suivant."""
    fenetre, vue, region = zone()
    espace = vue.spaces.active
    r3d = espace.region_3d
    espace.shading.type = "MATERIAL"
    espace.overlay.show_floor = espace.overlay.show_axis_x = espace.overlay.show_axis_y = False
    espace.overlay.show_cursor = espace.overlay.show_relationship_lines = espace.overlay.show_extras = False
    espace.clip_end = 400
    toutes = ETAPES()
    total = 0
    for i, (titre, texte, faire, point, distance) in enumerate(toutes, 1):
        ecran.update(titre=f"{i} / {len(toutes)}   {titre}", texte=texte)
        if hasattr(MODULE, "choisir_mur"):
            MODULE.choisir_mur(i - 1)
        for _ in range(8 if VITE else 28):
            viser(r3d, point, distance, 0.14)
            yield IMAGE
        with bpy.context.temp_override(window=fenetre, area=vue, region=region):
            pieces = faire()
            bpy.ops.object.select_all(action="DESELECT")
        total += sum(formes.triangles(o) for o in pieces)
        for o in pieces:
            o.hide_set(True)
        pas = max(1, round(len(pieces) * IMAGE / APPARITION))
        for k in range(0, len(pieces), pas):
            for o in pieces[k:k + pas]:
                o.hide_set(False)
            viser(r3d, point, distance, 0.14)
            yield max(IMAGE, APPARITION * pas / max(len(pieces), 1) if len(pieces) > 1 else IMAGE)
        yield POSE
        if CAPTURES:
            with bpy.context.temp_override(window=fenetre, area=vue, region=region):
                bpy.ops.screen.screenshot(filepath=str(CAPTURES / f"etape_{i:02d}.png"))
    ecran.update(titre="C'est fini", texte=f"{total} triangles. Pour tourner autour : appuie sur la molette et bouge la souris.")
    for _ in range(60):
        viser(r3d, point, getattr(MODULE, "RECUL_FIN", 9.5), 0.08)
        yield IMAGE
    print("REGARDER : fini", flush=True)


def lancer():
    facade.vider()
    (MODULE if hasattr(MODULE, "REGARD") else facade).matieres()
    suite = deroulement()

    def pas():
        try:
            attente = next(suite)
        except StopIteration:
            attente = None
        for f in bpy.context.window_manager.windows:
            for a in f.screen.areas:
                a.tag_redraw()
        return attente
    bpy.app.timers.register(pas, first_interval=1.0)


bpy.context.preferences.view.show_splash = False
bpy.context.preferences.use_preferences_save = False     # ne change pas les réglages de Blender
bpy.types.SpaceView3D.draw_handler_add(dessiner, (), "WINDOW", "POST_PIXEL")
bpy.app.timers.register(lancer, first_interval=1.5)
