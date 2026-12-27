shader_type canvas_item;
// Images renversées, visibles seulement dans les flaques, troublées par de petites vagues.
uniform sampler2D eau : filter_linear;
uniform bool miroir = false;
uniform vec2 taille = vec2(880.0, 600.0);
varying vec2 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 u = pos / taille;
	if (miroir) u.x = 1.0 - u.x;
	float w = smoothstep(0.50, 0.62, texture(eau, u).b);
	float v = floor(sin(pos.y * 0.9 + TIME * 3.1) * 0.9 + sin(pos.y * 0.37 - TIME * 1.7) + 0.5);
	vec4 c = texture(TEXTURE, UV + vec2(v * TEXTURE_PIXEL_SIZE.x, 0.0));
	COLOR = vec4(c.rgb * vec3(0.62, 0.70, 0.88), c.a * w * 0.72);
}
