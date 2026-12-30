"""Dans Blender : transforme un petit film de carreaux en images JPEG (voir convertir_heic.sh)."""
import sys

import bpy

film, dossier, cote = sys.argv[-3:]
scene = bpy.context.scene
bande = scene.sequence_editor_create().strips.new_movie("carreaux", film, 1, 1)
scene.frame_start, scene.frame_end = 1, bande.frame_final_duration
rendu = scene.render
rendu.resolution_x = rendu.resolution_y = int(cote)
rendu.resolution_percentage = 100
scene.view_settings.view_transform = "Standard"
rendu.image_settings.file_format = "JPEG"
rendu.image_settings.quality = 93
rendu.filepath = dossier + "/t_"
bpy.ops.render.render(animation=True)
