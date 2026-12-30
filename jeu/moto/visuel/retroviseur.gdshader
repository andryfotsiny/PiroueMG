shader_type spatial;
render_mode unshaded;
// La glace montre l'image d'une petite caméra qui regarde derrière. Gauche et droite sont inversées, comme dans un vrai miroir.
uniform sampler2D image_gauche : source_color, filter_linear;
uniform sampler2D image_droite : source_color, filter_linear;
uniform vec4 cadre;        // x intérieur, x extérieur, bas, haut de la glace droite
varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float u = (abs(place.x) - cadre.x) / (cadre.y - cadre.x);
	vec2 uv = vec2(place.x > 0.0 ? 1.0 - u : u, 1.0 - (place.y - cadre.z) / (cadre.w - cadre.z));
	vec3 vu = place.x > 0.0 ? texture(image_droite, uv).rgb : texture(image_gauche, uv).rgb;
	ALBEDO = vu * vec3(0.88, 0.92, 0.95);
}
