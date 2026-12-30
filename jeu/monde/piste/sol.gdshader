shader_type spatial;
render_mode specular_disabled;
// Le sol autour de la piste : une petite image de terre, et la même très agrandie pour faire de grandes taches.
// Il se repère dans le monde : le sol peut suivre la moto sans qu'on le voie bouger.

uniform sampler2D terre : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 bord : source_color;       // couleur près de la route
uniform vec3 clair : source_color;      // herbe sèche
uniform vec3 fonce : source_color;      // terre et herbe rase
varying vec2 lieu;

void vertex() {
	lieu = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float tache = texture(terre, lieu / 130.0).g;
	float grain = texture(terre, lieu / 4.0).g;
	vec3 loin = mix(fonce, clair, smoothstep(0.52, 0.72, tache));
	ALBEDO = mix(bord, loin, smoothstep(5.5, 16.0, abs(lieu.x))) * grain;
}
