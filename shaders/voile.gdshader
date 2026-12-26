shader_type canvas_item;
// Transition : l'écran se brise en éclats violets, du centre vers les bords.
uniform float k = 0.0;
uniform vec2 taille = vec2(960.0, 540.0);

vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }

void fragment() {
	vec2 p = floor(UV * taille / 4.0) / 17.0;
	vec2 g = floor(p);
	float d1 = 9.0; float d2 = 9.0; vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y));
		float d = length(o + h2(g + o) - fract(p));
		if (d < d1) { d2 = d1; d1 = d; id = g + o; } else if (d < d2) d2 = d;
	}
	float seuil = h2(id).x * 0.55 + length((id * 17.0 * 4.0) / taille - 0.5) * 0.6;
	float a = step(seuil, k * 1.25);
	float arete = step(d2 - d1, 0.07) * step(seuil - 0.16, k * 1.25) * step(0.001, k) * (1.0 - step(0.999, k));
	COLOR = vec4(mix(vec3(0.047, 0.055, 0.12), vec3(0.94, 0.66, 1.0), arete), max(a, arete));
}
