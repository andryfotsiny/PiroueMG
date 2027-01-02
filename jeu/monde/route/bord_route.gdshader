shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_disabled;
// Le bord cassé du goudron (bord_route.gd) : la terre rouge mange la route, avec une marche sombre, du gravier et des fissures.
// UV.x : m depuis le bord droit de la route (+ vers la terre). UV.y : m le long de la route. COLOR.r : 0 presque intact, 1 très cassé.

uniform sampler2D motif : filter_linear_mipmap_anisotropic, repeat_enable;      // bord.png : forme, cailloux, ton, fissures
uniform float debut = 70.0;             // m : le bord cassé s'efface entre debut et fin
uniform float fin = 110.0;
const float DEDANS = 0.75;              // m de la bande sur le goudron
const float LARGE = 1.6;
const float LONG = 8.0;                 // m couverts par l'image
const vec3 TERRE = vec3(0.30, 0.135, 0.056);      // la terre du bas-côté, texture comprise
const vec3 CASSE = vec3(0.012, 0.010, 0.009);
varying float plein;

void vertex() {
	plein = 1.0 - smoothstep(debut, fin, distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD));
}

void fragment() {
	float x = UV.x;
	float usee = COLOR.r;
	vec4 m = texture(motif, vec2(UV.y / LONG, clamp((x + DEDANS) / LARGE, 0.01, 0.99)));
	float d = x + 0.01 + m.r * mix(0.10, 0.62, usee);      // m depuis le bord cassé : négatif sur le goudron
	float flou = max(0.006, fwidth(d) * 0.7);
	float dehors = smoothstep(-flou, flou, d);

	// la terre, le gravier, puis la marche à l'ombre du goudron
	float pres = 1.0 - smoothstep(0.15, 0.75, d);
	vec3 sol = TERRE * (0.55 + 0.8 * m.b);
	vec3 caillou = mix(vec3(0.022, 0.021, 0.022), vec3(0.40, 0.34, 0.27), m.b);
	sol = mix(sol, caillou, smoothstep(0.25, 0.6, m.g) * (0.35 + 0.65 * pres) * (0.6 + 0.4 * usee));
	sol = mix(CASSE, sol, smoothstep(0.0, mix(0.030, 0.085, usee), d));
	float plein_dehors = 1.0 - smoothstep(0.35, 0.84, x);

	// sur le goudron : terre étalée et fissures qui partent du bord
	float sable = smoothstep(-0.55, 0.0, d) * (0.10 + 0.45 * smoothstep(0.45, 0.75, m.b)) * (0.35 + 0.65 * usee);
	float fente = m.a * smoothstep(-0.60, -0.10, d) * usee * 0.9;
	float plein_dedans = max(sable, fente) * smoothstep(-DEDANS, -DEDANS + 0.1, x);

	ALBEDO = mix(mix(TERRE * 1.15, CASSE, fente), sol, dehors);
	ALPHA = mix(plein_dedans, plein_dehors, dehors) * plein;
}
