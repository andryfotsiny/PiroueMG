shader_type spatial;
render_mode specular_disabled;
// Le sol autour de la vraie route : herbe et terre rouge en grandes taches. Couleurs estimées, inspirées des photos.
// Plus c'est raide, plus la terre rouge se voit. Il se repère dans le monde : les morceaux se touchent sans trace.

uniform sampler2D terre : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 herbe : source_color = vec3(0.36, 0.42, 0.20);
uniform vec3 sec : source_color = vec3(0.60, 0.55, 0.31);
uniform vec3 rouge : source_color = vec3(0.58, 0.33, 0.21);
// Couleur des sommets : r = rizière, g = culture, b = bois, a = village (indiqués par OpenStreetMap).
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
	// Rizières : des parcelles un peu tournées, avec un petit mur de terre autour.
	if (COLOR.r > 0.02) {
		vec2 p = mat2(vec2(0.92, 0.39), vec2(-0.39, 0.92)) * lieu / vec2(23.0, 13.0);
		p.x += 0.37 * floor(p.y);
		vec2 f = abs(fract(p) - 0.5);
		float mur = max(smoothstep(0.468, 0.482, f.x), smoothstep(0.445, 0.468, f.y));
		float sorte = fract(sin(dot(floor(p), vec2(12.9, 78.2))) * 43758.5);
		vec3 riz = mix(vec3(0.045, 0.16, 0.015), vec3(0.15, 0.26, 0.03), sorte);
		c = mix(c, mix(riz, rouge * 0.9, mur * 0.8), smoothstep(0.3, 0.6, COLOR.r));
	}
	c = mix(c, mix(vec3(0.12, 0.09, 0.025), rouge, smoothstep(0.45, 0.55, abs(fract(lieu.x * 0.31 + lieu.y * 0.12) - 0.5) * 2.0)), COLOR.g * 0.6);
	c = mix(c, vec3(0.055, 0.075, 0.02), COLOR.b * 0.7);
	c = mix(c, rouge * 1.05, COLOR.a * 0.55);
	ALBEDO = c * mix(0.75, 1.25, grain);
}
