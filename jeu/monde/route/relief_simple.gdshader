shader_type spatial;
render_mode unshaded, shadows_disabled;
// Le même sol que relief.gdshader, pour les petits téléphones : le soleil est calculé à chaque coin de triangle, pas à chaque point.
// Sans ombres et sans relief, on voit presque la même image. Jamais le soir : le phare n'éclairerait pas.

#include "relief_couleur.gdshaderinc"
uniform vec3 vers_soleil = vec3(0.0, 1.0, 0.0);
uniform vec3 soleil = vec3(1.0);        // couleur x force, sans conversion
uniform vec3 ambiance = vec3(0.5);
varying vec3 lumiere;

void vertex() {
	lieu = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	raide = 1.0 - NORMAL.y;
	lumiere = ambiance + soleil * max(dot(normalize(MODEL_NORMAL_MATRIX * NORMAL), vers_soleil), 0.0);
}

void fragment() {
	ALBEDO = couleur_du_sol(COLOR) * lumiere;
}
