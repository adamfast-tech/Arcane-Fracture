shader_type canvas_item;
render_mode blend_add;
// Lumière des Fractures : l'énergie coule au fond ; le halo autour ne bouge pas.
uniform sampler2D bruit : filter_linear, repeat_enable;

void fragment() {
	if (COLOR.a > 0.3) {
		vec2 p = UV * vec2(880.0, 600.0);
		float n = texture(bruit, p / vec2(120.0, 84.0) + TIME * vec2(0.045, 0.03)).r * 0.6 + texture(bruit, p / vec2(58.0, 41.0) - TIME * vec2(0.03, 0.07)).g * 0.4;
		COLOR.rgb *= 0.45 + 1.25 * smoothstep(0.28, 0.72, n);
	}
}
