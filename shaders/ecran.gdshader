shader_type canvas_item;
// Par-dessus le monde : lueur, ondes de choc, éclair coloré, vignette, rouge des coups reçus, et temps qui recule.
uniform sampler2D ecran : hint_screen_texture, filter_nearest;
uniform sampler2D flou : hint_screen_texture, filter_linear_mipmap;
uniform float douleur = 0.0;
uniform float retour = 0.0;
uniform float temps = 0.0;
uniform float lueur = 0.0;
uniform float cinema = 0.0; // étalonnage : ombres froides, lumières chaudes, hautes lumières adoucies
uniform float ratio = 1.777;
uniform vec4 ondes[3]; // centre (0 à 1), âge (0 à 1, négatif : éteinte), force
uniform vec3 eclair_c : source_color = vec3(1.0);
uniform float eclair = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float bord = 0.0;
	for (int i = 0; i < 3; i++) {
		if (ondes[i].z >= 0.0) {
			vec2 d = (uv - ondes[i].xy) * vec2(ratio, 1.35);
			float l = length(d);
			float r = ondes[i].z * 0.95;
			float x = (l - r) / 0.085;
			float k = exp(-x * x) * (1.0 - ondes[i].z) * ondes[i].w;
			uv -= normalize(d + 0.0001) * vec2(1.0 / ratio, 1.0) * k * 0.034;
			bord += k;
		}
	}
	vec3 c;
	if (retour > 0.0) {
		uv.x += sin(uv.y * 60.0 + temps * 30.0) * 0.004 * retour;
		vec3 a = textureLod(ecran, uv + vec2(0.004 * retour, 0.0), 0.0).rgb;
		vec3 b = textureLod(ecran, uv - vec2(0.004 * retour, 0.0), 0.0).rgb;
		c = vec3(a.r, (a.g + b.g) * 0.5, b.b);
		float l = dot(c, vec3(0.3, 0.6, 0.1));
		c = mix(c, vec3(l * 0.75, l * 0.7, l * 1.35) + vec3(0.06, 0.02, 0.12), retour * 0.85);
	} else {
		c = textureLod(ecran, uv, 0.0).rgb;
	}
	if (lueur > 0.0) {
		vec3 g = textureLod(flou, uv, 2.0).rgb * 0.45 + textureLod(flou, uv, 3.0).rgb * 0.35 + textureLod(flou, uv, 4.0).rgb * 0.35;
		float m = max(g.r, max(g.g, g.b));
		c += g * smoothstep(0.45, 1.1, m) * lueur;
	}
	c += eclair_c * (eclair * 0.30 + bord * 0.18);
	if (cinema > 0.0) {
		vec3 x = c * 1.42;
		vec3 f = x / (1.0 + max(x - 0.55, vec3(0.0)) * 0.72); // les hautes lumières s'écrasent au lieu de brûler
		f = mix(f, f * f * (3.0 - 2.0 * f), 0.55);
		float l = dot(f, vec3(0.3, 0.6, 0.1));
		f = mix(vec3(l), f, 1.16);
		f += mix(vec3(-0.006, 0.004, 0.018), vec3(0.035, 0.012, -0.03), smoothstep(0.05, 0.75, l));
		c = mix(c, f, cinema);
	}
	vec2 q = UV - 0.5;
	float v = smoothstep(0.32, 0.78, length(q * vec2(1.05, 1.0)));
	c = mix(c, c * vec3(0.25, 0.25, 0.42), v);
	c = mix(c, vec3(0.75, 0.05, 0.12), v * douleur * 0.8);
	COLOR = vec4(c, 1.0);
}
