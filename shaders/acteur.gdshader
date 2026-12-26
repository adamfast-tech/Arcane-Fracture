shader_type canvas_item;
// Éclair blanc (coup reçu), teinte (givre, feu, sang) et dissolution d'un personnage.
uniform float eclair = 0.0;
uniform vec4 teinte : source_color = vec4(1.0);
uniform float teinte_k = 0.0;
uniform float dissout = 0.0;
uniform vec4 bord : source_color = vec4(0.78, 0.45, 1.0, 1.0);

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec4 c = COLOR;
	float l = dot(c.rgb, vec3(0.3, 0.6, 0.1));
	c.rgb = mix(c.rgb, teinte.rgb * (0.35 + l), teinte_k);
	c.rgb = mix(c.rgb, vec3(1.0), eclair);
	if (dissout > 0.0) {
		vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
		float n = h(floor(px / 2.0)) * 0.7 + h(px) * 0.3;
		if (n < dissout + 0.14) c.rgb = bord.rgb;
		if (n < dissout) c.a = 0.0;
	}
	COLOR = c;
}
