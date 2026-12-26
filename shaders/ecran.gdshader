shader_type canvas_item;
// Par-dessus le monde : vignette, rouge des coups reçus, et temps qui recule.
uniform sampler2D ecran : hint_screen_texture, filter_nearest;
uniform float douleur = 0.0;
uniform float retour = 0.0;
uniform float temps = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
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
	vec2 q = UV - 0.5;
	float v = smoothstep(0.32, 0.78, length(q * vec2(1.05, 1.0)));
	c = mix(c, c * vec3(0.25, 0.25, 0.42), v);
	c = mix(c, vec3(0.75, 0.05, 0.12), v * douleur * 0.8);
	COLOR = vec4(c, 1.0);
}
