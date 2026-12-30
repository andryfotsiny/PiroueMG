shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// Une tache sombre sous chaque pneu, là où il touche le sol, et une ombre douce sous le scooter.
uniform float demi_empattement = 0.63;
uniform float force = 1.0;
varying vec2 place;        // m, depuis le milieu du scooter

void vertex() {
	place = VERTEX.xz;
}

float tache(vec2 centre, vec2 taille) {
	return 1.0 - smoothstep(0.25, 1.0, length((place - centre) / taille));
}

void fragment() {
	float pneus = max(tache(vec2(0.0, demi_empattement), vec2(0.15, 0.30)), tache(vec2(0.0, -demi_empattement), vec2(0.14, 0.28)));
	float dessous = tache(vec2(0.0, 0.05), vec2(0.36, 1.05));
	ALBEDO = vec3(0.02);
	ALPHA = force * max(pneus * 0.95, dessous * 0.72);
}
