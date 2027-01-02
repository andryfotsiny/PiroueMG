shader_type spatial;
render_mode specular_disabled;
// Le sol autour de la vraie route : herbe et terre rouge en grandes taches. Couleurs estimées, inspirées des photos.
// Plus c'est raide, plus la terre rouge se voit. Il se repère dans le monde : les morceaux se touchent sans trace.

#include "relief_couleur.gdshaderinc"

void vertex() {
	lieu = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	raide = 1.0 - NORMAL.y;
}

void fragment() {
	ALBEDO = couleur_du_sol(COLOR);
}
