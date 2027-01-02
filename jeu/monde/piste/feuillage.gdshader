shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
// Les feuilles d'un arbre : des petites cartes avec une image de feuilles. Une feuille est là ou n'est pas là : pas de
// transparence à mélanger, le téléphone dessine plus vite.

uniform sampler2D feuilles : source_color, filter_linear_mipmap;
uniform float milieu = 3.0;             // m : hauteur du milieu de l'arbre
uniform float vent = 0.05;              // m
uniform vec3 vers_soleil = vec3(0.0, 1.0, 0.0);
uniform float contre_jour = 0.0;        // les feuilles laissent passer le soleil quand il est derrière
uniform float volume = 0.0;             // 0 à 1 : plus sombre au cœur de l'arbre et en bas
uniform float rayon = 2.0;              // m, du milieu au bord des feuilles
uniform float fin = 0.0;                // m : elles rapetissent jusque-là ; 0 : jamais
varying vec3 eclat;
uniform bool sans_lumiere = false;      // pour photographier l'arbre (outils/photographier_arbres.gd)

void vertex() {
	vec3 dehors = normalize(VERTEX - vec3(0.0, milieu, 0.0) + vec3(0.0, 0.001, 0.0));
	NORMAL = normalize(dehors + vec3(0.0, 1.2, 0.0));     // éclairé comme une boule, pas comme des cartes
	vec3 lieu = MODEL_MATRIX[3].xyz;
	vec3 au_coeur = (VERTEX - vec3(0.0, milieu, 0.0)) / rayon;
	float creux = clamp(length(au_coeur) * 0.75 + au_coeur.y * 0.35, 0.0, 1.0);
	vec3 vue = normalize((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD);
	float face = max(dot(vue, vers_soleil), 0.0);
	eclat = vec3(mix(1.0 - volume, 1.0 + 0.15 * volume, creux)) * (vec3(1.0) + vec3(1.1, 1.2, 0.2) * contre_jour * face * face * face * (0.4 + 0.6 * creux));
	if (fin > 0.0) {
		VERTEX *= 1.0 - smoothstep(fin * 0.75, fin, distance(lieu, CAMERA_POSITION_WORLD));
	}
	VERTEX.x += vent * sin(TIME * 1.3 + lieu.x + VERTEX.y * 1.7);
	VERTEX.y += vent * 0.5 * sin(TIME * 1.7 + lieu.z + VERTEX.x * 2.1);
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;                                  // les deux côtés d'une carte reçoivent la même lumière
	}
	vec4 c = texture(feuilles, UV);
	ALBEDO = c.rgb * COLOR.rgb * eclat;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	if (sans_lumiere) {
		EMISSION = ALBEDO;
		ALBEDO = vec3(0.0);
	}
}
