shader_type spatial;
// Lueur ronde autour d'une lampe allumée. Toujours face à la caméra, et invisible depuis l'arrière de la lampe.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 couleur : source_color = vec3(1.0);
uniform float force = 1.0;
uniform vec3 devant = vec3(0.0, 0.0, -1.0);     // le côté éclairé, dans le repère de la lampe

varying float vu;

void vertex() {
	vec3 lampe = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 sens = normalize(mat3(MODELVIEW_MATRIX) * devant);
	vec3 oeil = normalize(-lampe);
	vu = smoothstep(0.0, 0.5, dot(sens, oeil));
	// Un peu vers la caméra : sinon la carrosserie coupe la lueur.
	vec3 p = lampe + oeil * min(0.12, length(lampe) * 0.3) + vec3(VERTEX.xy, 0.0);
	POSITION = vu > 0.0 ? PROJECTION_MATRIX * vec4(p, 1.0) : vec4(0.0, 0.0, -2.0, 1.0);
}

void fragment() {
	float r = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = couleur * force * vu * r * r * r;
}
