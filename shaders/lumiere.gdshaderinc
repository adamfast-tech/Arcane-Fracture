// Lampes du monde, communes aux sols, aux personnages et à la brume. Repère : x, hauteur, profondeur (y au sol).
const int LAMPES = 8;
uniform vec4 lampes[LAMPES]; // x, y au sol, hauteur, rayon
uniform vec4 teintes[LAMPES]; // couleur
uniform int nb_lampes = 0;
uniform vec3 ambiante = vec3(1.0);

// Lumière reçue en p par une surface tournée vers n ; reflet : éclat des surfaces lisses.
vec3 eclaire(vec3 p, vec3 n, float dur, out vec3 reflet) {
	vec3 s = vec3(0.0);
	reflet = vec3(0.0);
	for (int i = 0; i < nb_lampes; i++) {
		vec3 l = vec3(lampes[i].x - p.x, lampes[i].z - p.y, lampes[i].y - p.z);
		float d = length(l);
		float a = clamp(1.0 - d / lampes[i].w, 0.0, 1.0);
		if (a > 0.0) {
			a *= a;
			l /= max(d, 0.001);
			s += teintes[i].rgb * a * (0.18 + 0.95 * max(dot(n, l), 0.0));
			reflet += teintes[i].rgb * a * pow(max(dot(n, normalize(l + vec3(0.0, 0.5, 0.87))), 0.0), dur);
		}
	}
	float m = max(s.r, max(s.g, s.b));
	reflet /= 1.0 + 0.5 * m;
	return s / (1.0 + 0.42 * m); // plusieurs lampes au même endroit ne brûlent pas l'image
}
