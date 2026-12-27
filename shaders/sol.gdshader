shader_type canvas_item;
// Sol en éclairage réaliste : relief, terre mouillée et flaques qui renvoient les lampes. Les lampes sont additionnées
// aux nœuds d'une grille (couleur et direction moyenne) : calculées à chaque pixel, elles doublaient le coût de l'image.
#include "res://shaders/lumiere.gdshaderinc"
uniform sampler2D eau : filter_linear; // relief en rouge et vert, flaques en bleu
uniform sampler2D bruit : filter_linear, repeat_enable;
uniform bool miroir = false;
uniform vec2 taille = vec2(880.0, 600.0);
varying vec2 pos;
varying vec3 coul;
varying vec3 dir;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	UV = pos / taille;
	if (miroir) UV.x = 1.0 - UV.x;
	coul = vec3(0.0);
	dir = vec3(0.0);
	float t = 0.0001;
	for (int i = 0; i < nb_lampes; i++) {
		vec3 l = vec3(lampes[i].x - pos.x, lampes[i].z, lampes[i].y - pos.y);
		float d = length(l);
		float a = clamp(1.0 - d / lampes[i].w, 0.0, 1.0);
		a *= a;
		vec3 c = teintes[i].rgb * a;
		float k = dot(c, vec3(1.0));
		coul += c;
		dir += l / max(d, 0.001) * k;
		t += k;
	}
	dir /= t;
	coul /= 1.0 + 0.36 * max(coul.r, max(coul.g, coul.b));
}

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	vec3 e = texture(eau, UV).rgb;
	vec2 g = (e.rg * 255.0 / 127.0 - 1.0) * vec2(miroir ? -1.0 : 1.0, 1.0);
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	vec3 demi = normalize(dir + vec3(0.0, 0.5, 0.87));
	float boue = smoothstep(0.02, 0.45, e.b);
	c *= mix(1.0, 0.56, boue);
	vec3 s = coul * (0.18 + 0.95 * max(dot(n, dir), 0.0));
	vec3 r = c * (ambiante + s);
	if (boue > 0.0) {
		r += coul * pow(max(dot(n, demi), 0.0), 16.0) * 0.28 * boue;
		float w = smoothstep(0.46, 0.60, e.b);
		if (w > 0.0) {
			vec2 o = texture(bruit, pos / vec2(74.0, 46.0) + TIME * vec2(0.021, 0.013)).rg + texture(bruit, pos / vec2(51.0, 33.0) - TIME * vec2(0.017, 0.023)).gb - 1.0;
			float ciel = texture(bruit, pos / vec2(330.0, 210.0) + o * 0.02 + TIME * 0.006).r;
			float lune = smoothstep(0.60, 0.80, o.x + 0.5 * o.y) * smoothstep(0.35, 0.80, ciel) * 0.24; // éclats sur les vagues
			vec3 v = normalize(vec3(o.x * 0.16, 1.0, o.y * 0.16));
			vec3 flaque = c * 0.42 * (ambiante + s * 0.5) + vec3(0.045, 0.085, 0.14) * (0.75 + 0.7 * ciel) + coul * pow(max(dot(v, demi), 0.0), 90.0) * 1.7 + vec3(0.55, 0.68, 0.85) * lune;
			r = mix(r, flaque, w);
		}
		r += vec3(0.05, 0.07, 0.10) * smoothstep(0.42, 0.5, e.b) * (1.0 - smoothstep(0.5, 0.60, e.b));
	}
	COLOR = vec4(r, 1.0);
}
