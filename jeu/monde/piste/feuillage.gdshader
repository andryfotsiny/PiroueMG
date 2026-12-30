shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
// Les feuilles d'un arbre : des petites cartes avec une image de feuilles. Une feuille est là ou n'est pas là : pas de
// transparence à mélanger, le téléphone dessine plus vite.

uniform sampler2D feuilles : source_color, filter_linear_mipmap;
uniform float milieu = 3.0;             // m : hauteur du milieu de l'arbre
uniform float vent = 0.05;              // m
uniform bool sans_lumiere = false;      // pour photographier l'arbre (outils/photographier_arbres.gd)

void vertex() {
	vec3 dehors = normalize(VERTEX - vec3(0.0, milieu, 0.0) + vec3(0.0, 0.001, 0.0));
	NORMAL = normalize(dehors + vec3(0.0, 1.2, 0.0));     // éclairé comme une boule, pas comme des cartes
	vec3 lieu = MODEL_MATRIX[3].xyz;
	VERTEX.x += vent * sin(TIME * 1.3 + lieu.x + VERTEX.y * 1.7);
	VERTEX.y += vent * 0.5 * sin(TIME * 1.7 + lieu.z + VERTEX.x * 2.1);
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;                                  // les deux côtés d'une carte reçoivent la même lumière
	}
	vec4 c = texture(feuilles, UV);
	ALBEDO = c.rgb * COLOR.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	if (sans_lumiere) {
		EMISSION = ALBEDO;
		ALBEDO = vec3(0.0);
	}
}
