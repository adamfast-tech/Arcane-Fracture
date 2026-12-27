shader_type canvas_item;
// Personnages et décor : éclair blanc (coup reçu), teinte (givre, feu, sang), dissolution ; en éclairage réaliste, le
// relief de l'image (…_n.png) reçoit les lampes, le métal brille, et le feuillage bouge au vent.
#include "res://shaders/lumiere.gdshaderinc"
uniform float eclair = 0.0;
uniform vec4 teinte : source_color = vec4(1.0);
uniform float teinte_k = 0.0;
uniform float dissout = 0.0;
uniform vec4 bord : source_color = vec4(0.78, 0.45, 1.0, 1.0);
uniform bool realiste = false;
uniform sampler2D relief : filter_nearest;
uniform float souplesse = 0.0;
varying vec2 pos;
varying vec2 pied;

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	pied = MODEL_MATRIX[3].xy;
	if (souplesse > 0.0) {
		float v = sin(TIME * 1.1 + pied.x * 0.021 + pied.y * 0.013) + 0.45 * sin(TIME * 2.7 + pied.x * 0.05);
		VERTEX.x -= VERTEX.y * souplesse * (v + 0.6);
	}
	pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = COLOR;
	float l = dot(c.rgb, vec3(0.3, 0.6, 0.1));
	c.rgb = mix(c.rgb, teinte.rgb * (0.35 + l), teinte_k);
	if (realiste) {
		vec4 r = texture(relief, UV);
		vec3 n = normalize(r.rgb * 2.0 - 1.0);
		n.x *= sign(dFdx(UV.x) + 0.0000001);
		float haut = max(0.0, pied.y - pos.y);
		vec3 q;
		bool metal = r.a > 0.5 && r.a < 0.8;
		vec3 s = eclaire(vec3(pos.x, haut, pied.y), n, metal ? 22.0 : 9.0, q);
		if (r.a > 0.2 && r.a < 0.5) {
			c.rgb = max(c.rgb, c.rgb * (ambiante + s)); // yeux, runes : leur propre lumière
		} else {
			float sol = mix(0.74, 1.0, smoothstep(0.0, 9.0, haut)); // pénombre au ras du sol
			c.rgb = c.rgb * (ambiante * sol + s) + q * (metal ? 0.75 : 0.10) * (0.3 + l);
		}
	}
	c.rgb = mix(c.rgb, vec3(1.0), realiste ? eclair * 0.62 : eclair);
	if (dissout > 0.0) {
		vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
		float n = h(floor(px / 2.0)) * 0.7 + h(px) * 0.3;
		if (n < dissout + 0.14) c.rgb = bord.rgb;
		if (n < dissout) c.a = 0.0;
	}
	COLOR = c;
}
