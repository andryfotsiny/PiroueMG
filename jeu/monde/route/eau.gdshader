shader_type spatial;
render_mode specular_disabled, shadows_disabled;
// Eau de rivière, brune, qui prend la couleur du ciel quand on la regarde de côté. Sans transparence : rapide.

uniform sampler2D terre : repeat_enable, filter_linear_mipmap;
uniform vec3 fond : source_color = vec3(0.36, 0.27, 0.18);
uniform vec3 ciel : source_color = vec3(0.62, 0.74, 0.86);
varying vec2 lieu;

void vertex() {
	lieu = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float ride = texture(terre, lieu / 9.0 + TIME * vec2(0.02, 0.013)).g - texture(terre, lieu / 7.0 - TIME * vec2(0.015, 0.02)).g;
	float cote = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = mix(fond, ciel, clamp(cote * 0.62 + 0.05 + ride * 0.35, 0.0, 0.95));
}
