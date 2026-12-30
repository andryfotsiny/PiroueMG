shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
// Un arbre lointain : une seule image plate, toujours tournée vers nous. INSTANCE_CUSTOM.x choisit l'arbre dans l'image.

uniform float cacher_pres = 0.0;        // m : plus près que ça, le vrai modèle est là (INSTANCE_CUSTOM.yz : vers le milieu du carré)
uniform sampler2D planche : source_color, filter_linear_mipmap;
varying vec3 teinte;

void vertex() {
	vec3 pied = MODEL_MATRIX[3].xyz;
	float taille = length(MODEL_MATRIX[1].xyz);
	vec3 vers = CAMERA_POSITION_WORLD - pied;
	vec3 droite = normalize(vec3(vers.z, 0.0, -vers.x) + vec3(0.0001, 0.0, 0.0));
	vec2 milieu = pied.xz + INSTANCE_CUSTOM.yz;
	if (cacher_pres > 0.0 && distance(milieu, CAMERA_POSITION_WORLD.xz) < cacher_pres) {
		taille = 0.0;
	}
	vec3 ici = pied + (droite * VERTEX.x + vec3(0.0, VERTEX.y, 0.0)) * taille;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(ici, 1.0)).xyz;
	UV.x = (UV.x + INSTANCE_CUSTOM.x) / 4.0;
	teinte = COLOR.rgb;
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec4 c = texture(planche, UV);
	ALBEDO = c.rgb * teinte;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
}
