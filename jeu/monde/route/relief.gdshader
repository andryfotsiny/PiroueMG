shader_type spatial;
render_mode specular_disabled;
// Le sol autour de la vraie route : herbe et terre rouge en grandes taches. Couleurs estimées, inspirées des photos.
// Plus c'est raide, plus la terre rouge se voit. Il se repère dans le monde : les morceaux se touchent sans trace.

uniform sampler2D terre : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 herbe : source_color = vec3(0.36, 0.42, 0.20);
uniform vec3 sec : source_color = vec3(0.60, 0.55, 0.31);
uniform vec3 rouge : source_color = vec3(0.58, 0.33, 0.21);
varying vec2 lieu;
varying float raide;

void vertex() {
	lieu = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	raide = 1.0 - NORMAL.y;
}

void fragment() {
	float grande = texture(terre, lieu / 610.0).g;
	float tache = texture(terre, lieu / 90.0).g;
	float grain = texture(terre, lieu / 4.0).g;
	vec3 c = mix(herbe, sec, smoothstep(0.50, 0.74, grande * 0.5 + tache * 0.5));
	c = mix(c, rouge, clamp(smoothstep(0.66, 0.80, tache) * 0.7 + smoothstep(0.02, 0.12, raide) * 0.5, 0.0, 0.85));
	ALBEDO = c * mix(0.75, 1.25, grain);
}
