shader_type canvas_item;
// La route vue penchée, comme depuis un avion derrière le scooter. Tout le calcul est fait par la carte graphique :
// le dessin de la route est envoyé une seule fois, puis le jeu donne seulement la place et la direction du scooter.
// VERTEX : milieu de la route en mètres. COLOR.rg : vers le bord. COLOR.b : 1 = la route, 0 = un chemin. UV : mètres, côté.

uniform vec2 ici;
uniform vec2 avant = vec2(0.0, -1.0);
uniform float metres;
uniform float borne;                    // la route est bleue jusque-là
uniform float rayon = 100.0;
uniform vec3 bleu;
uniform vec3 rose;                      // la route déjà faite

const float RECUL = 70.0;               // m derrière le scooter
const float PRES = 14.0;                // m : plus près, on ne dessine pas
const float FOCALE = 86.0;
const float HAUTEUR = 128.0;            // m
const float HORIZON = -86.0;            // px au-dessus du milieu

varying vec2 place;
varying float loin;
varying float route;

void vertex() {
	route = COLOR.b;
	vec2 d = VERTEX - ici;
	float z = max(dot(d, avant) + RECUL, PRES);
	float demi = max(mix(2.6, 9.0, route), mix(0.7, 1.6, route) * z / FOCALE);
	d += (COLOR.rg * 2.0 - 1.0) * UV.y * demi;
	z = max(dot(d, avant) + RECUL, PRES);
	place = vec2(dot(d, vec2(-avant.y, avant.x)) * FOCALE / z, HORIZON + HAUTEUR * FOCALE / z);
	loin = z;
	VERTEX = place;
}

void fragment() {
	float cote = abs(UV.y);
	float flou = fwidth(UV.y);
	vec3 teinte = UV.x < metres ? rose : UV.x < borne ? bleu : vec3(0.87, 0.88, 0.90);
	teinte = mix(vec3(0.58, 0.59, 0.62), mix(teinte, vec3(0.0, 0.05, 0.07), smoothstep(0.72 - flou, 0.72 + flou, cote)), route);
	float a = mix(0.6, 1.0, route) * (1.0 - smoothstep(1.0 - flou, 1.0, cote));
	a *= 1.0 - smoothstep(700.0, 1300.0, loin);
	a *= 1.0 - smoothstep(rayon - 1.5, rayon - 0.5, length(place));
	COLOR = vec4(teinte, a);
}
