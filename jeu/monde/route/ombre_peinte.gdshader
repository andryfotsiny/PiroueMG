shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Une ombre dessinée sur le sol (ombres_peintes.gd). COLOR.a : 1 dans l'ombre, 0 au bord. « forme » : la silhouette d'un arbre, ou rien.

uniform sampler2D forme : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform float force = 0.6;              // 0 : le soir, rien n'est dessiné
uniform float debut = 250.0;            // m : l'ombre s'efface entre debut et fin
uniform float fin = 330.0;
const vec3 OMBRE = vec3(0.012, 0.015, 0.028);      // un peu bleue, comme la lumière du ciel
uniform float vraies = 0.0;             // m : plus près, le soleil fait déjà de vraies ombres
varying float plein;

void vertex() {
	float d = distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	plein = COLOR.a * force * (1.0 - smoothstep(debut, fin, d));
	if (vraies > 0.0) {                  // l'une s'efface pendant que l'autre arrive
		float devant = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
		plein *= smoothstep(vraies * 0.8, vraies, devant);
	}
	if (force <= 0.0) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	ALBEDO = OMBRE;
	ALPHA = plein * texture(forme, UV, 1.0).a;      // 1.0 : image un peu plus petite, donc bord plus doux
}
