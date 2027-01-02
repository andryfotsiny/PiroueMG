shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
// Une touffe d'herbe sèche. Des triangles pleins, sans transparence : c'est ce que le téléphone dessine le plus vite.
// Au loin les brins rapetissent jusqu'au sol : on ne voit pas la touffe apparaître.

uniform float debut_fin = 48.0;         // m : les brins commencent à rapetisser
uniform float fin = 72.0;               // m : plus rien
uniform float vent = 0.07;              // m : mouvement du bout d'un brin
uniform float deux_tons = 0.0;          // 1 : vert au pied, sec au bout
uniform vec3 vers_soleil = vec3(0.0, 1.0, 0.0);
uniform float contre_jour = 0.0;        // plus claire quand on regarde vers le soleil
varying vec3 eclat;

void vertex() {
	vec3 pied = MODEL_MATRIX[3].xyz;
	float taille = 1.0 - smoothstep(debut_fin, fin, distance(pied, CAMERA_POSITION_WORLD));
	float haut = UV.y;
	VERTEX.y *= taille;
	VERTEX.x += haut * haut * vent * sin(TIME * 1.9 + pied.x * 0.35 + pied.z * 0.22);
	float face = max(dot(normalize(pied.xz - CAMERA_POSITION_WORLD.xz), normalize(vers_soleil.xz + vec2(0.0001))), 0.0);
	eclat = vec3(1.0) + vec3(1.0, 0.95, 0.35) * contre_jour * face * face * face * haut;
	eclat *= mix(vec3(1.0), mix(vec3(0.62, 0.86, 0.45), vec3(1.0), haut), deux_tons);
	NORMAL = vec3(0.0, 1.0, 0.0);       // éclairée comme le sol : pas de touffe noire
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = COLOR.rgb * mix(0.55, 1.0, UV.y) * eclat;
}
