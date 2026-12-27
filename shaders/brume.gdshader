shader_type canvas_item;
render_mode blend_premul_alpha;
// Brume au ras du sol : épaisse en lisière, fine dans le terrain, écartée par le héros, colorée par les lampes ; et
// rayons de lune entre les branches.
#include "res://shaders/lumiere.gdshaderinc"
uniform sampler2D bruit : filter_linear, repeat_enable;
uniform vec2 heros = vec2(0.0);
uniform float force = 1.0;
uniform vec2 centre = vec2(440.0, 300.0);
uniform vec2 rayon = vec2(288.0, 172.0);
varying vec2 pos;
varying vec3 lueurs; // lampes calculées aux nœuds de la grille, pas à chaque pixel
varying float lisiere;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	lueurs = vec3(0.20, 0.29, 0.40) * ambiante;
	for (int i = 0; i < nb_lampes; i++) {
		float e = clamp(1.0 - length((pos - lampes[i].xy + vec2(0.0, lampes[i].z)) * vec2(1.0, 1.15)) / (lampes[i].w * 1.15), 0.0, 1.0);
		lueurs += teintes[i].rgb * e * e * 0.36;
	}
	lueurs /= 1.0 + 0.6 * max(lueurs.r, max(lueurs.g, lueurs.b));
	vec2 q = abs(pos - centre) / rayon;
	lisiere = smoothstep(0.55, 1.35, max(max(q.x, q.y), length(q) * 0.86));
}

void fragment() {
	float a = texture(bruit, pos / vec2(520.0, 300.0) + TIME * vec2(0.010, 0.002)).r;
	float b = texture(bruit, pos / vec2(210.0, 130.0) - TIME * vec2(0.014, -0.004)).g;
	float d = smoothstep(0.42, 1.05, a * 0.75 + b * 0.5);
	float k = d * mix(0.13, 0.62, lisiere) + lisiere * 0.05;
	k *= 1.0 - 0.75 * smoothstep(62.0, 16.0, length((pos - heros) * vec2(1.0, 1.5)));
	// Rayons : larges bandes obliques, plus nettes dans la brume.
	float u = pos.x * 0.86 - pos.y * 0.51;
	float r = texture(bruit, vec2(u / 640.0 + TIME * 0.0022, 0.31)).r * 0.65 + texture(bruit, vec2(u / 260.0 - TIME * 0.0035, 0.72)).g * 0.35;
	r = smoothstep(0.58, 0.95, r) * (1.0 - smoothstep(0.15, 0.95, (pos.y - centre.y + 260.0) / 560.0)) * (0.55 + 0.9 * d);
	k *= force;
	COLOR = vec4(lueurs * k + vec3(0.42, 0.56, 0.80) * r * 0.17 * force, k);
}
