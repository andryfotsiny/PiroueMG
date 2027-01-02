shader_type sky;
render_mode use_debanding;
// Le ciel de la RN7. nuages.png, fait par outils/creer_ciel.py : rouge = nuage, vert = sa lumière, bleu = voile fin.
// L'image commence au nord et tourne vers l'est. Elle ne bouge pas : un ciel qui bouge serait recalculé à chaque image.

uniform sampler2D nuages : filter_linear, repeat_enable;
uniform vec3 haut : source_color;
uniform vec3 horizon : source_color;
uniform vec3 brume : source_color;
uniform vec3 clair : source_color;          // côté soleil
uniform vec3 ombre : source_color;          // dessous
uniform vec3 vers_soleil = vec3(0.0, 1.0, 0.0);
uniform vec3 soleil : source_color = vec3(0.0);      // noir : il est couché

void sky() {
	float y = max(EYEDIR.y, 0.0);
	float bas = (1.0 - y) * (1.0 - y);
	vec3 c = mix(horizon, haut, 1.0 - bas * bas * bas);
	c = mix(c, brume, (1.0 - smoothstep(0.0, 0.16, y)) * 0.9);            // le bas du ciel a la couleur du lointain
	vec2 ou = vec2(atan(EYEDIR.x, -EYEDIR.z) / TAU, 1.0 - sqrt(y));
	vec3 n = textureLod(nuages, vec2(ou.x, clamp(ou.y, 0.001, 0.999)), 0.0).rgb;
	float face = max(dot(EYEDIR, vers_soleil), 0.0);
	float f4 = face * face * face * face;
	float f16 = f4 * f4 * f4 * f4;
	float f128 = f16 * f16 * f16 * f16 * f16 * f16 * f16 * f16;
	float halo = f16 * 0.16 + f128 * 0.5;
	c = mix(c, clair, n.b * 0.32);
	c += soleil * halo;
	vec3 nuage = mix(ombre, clair, n.g) + soleil * halo * 0.5;
	c = mix(c, nuage, n.r);
	c += soleil * smoothstep(0.99975, 0.99990, face) * 3.0 * (1.0 - n.r);      // le disque
	COLOR = mix(c, brume * 0.6, smoothstep(0.0, 0.25, -EYEDIR.y));
}
