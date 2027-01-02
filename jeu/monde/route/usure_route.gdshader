shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Plaques et fissures du goudron (usure_route.gd). L'image assombrit la route dessinée dessous : la lumière et les ombres
// sont déjà calculées, donc presque rien à payer. Pas de mélange « mul » : en rendu Mobile, il peut assombrir deux fois trop.

uniform sampler2D usure : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float clarte = 1.0;             // la terre dans les fissures : sombre le soir
uniform float debut = 70.0;             // m : l'usure s'efface entre debut et fin
uniform float fin = 110.0;
varying float plein;

void vertex() {
	plein = 1.0 - smoothstep(debut, fin, distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD));
}

void fragment() {
	vec4 c = texture(usure, UV);
	ALBEDO = c.rgb * clarte;
	ALPHA = c.a * plein;
}
