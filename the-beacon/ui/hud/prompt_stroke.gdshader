// Traço em volta do texto de um CanvasGroup (a tecla de interagir da HUD): a cor do traço onde o
// texto está a até `stroke_px` pixels, com a borda de fora esmaecendo ao longo de `blur_px`.
// O CanvasGroup desenha os filhos num buffer próprio, lido aqui pelo screen_texture; a área
// desenhada é a dos filhos mais o `fit_margin`, que precisa cobrir o traço e o desfoque.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 stroke_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float stroke_px : hint_range(0.0, 16.0) = 3.0;
uniform float blur_px : hint_range(0.0, 16.0) = 1.0;

// Direções testadas em cada anel; com menos, traços finos da letra escapam nos anéis de fora.
const int DIRECTIONS = 24;
// Mínimo de suavização, para a borda não ficar serrilhada com desfoque zero.
const float MIN_SOFTNESS = 0.6;

// Cobertura do texto (alfa) no ponto da tela.
float coverage(vec2 uv) {
	return textureLod(screen_texture, uv, 0.0).a;
}

void fragment() {
	vec4 text = textureLod(screen_texture, SCREEN_UV, 0.0);
	// O buffer guarda a cor multiplicada pelo alfa.
	if (text.a > 0.0001) {
		text.rgb /= text.a;
	}
	float softness = max(blur_px, MIN_SOFTNESS);
	float reach = stroke_px + softness * 0.5;
	// Distância, em pixels, até o pixel de texto mais próximo, procurada em anéis de 1 px.
	float nearest = reach + 1.0;
	if (text.a > 0.5) {
		nearest = 0.0;
	}
	for (float radius = 1.0; radius <= reach && nearest > radius; radius += 1.0) {
		for (int i = 0; i < DIRECTIONS; i++) {
			float angle = TAU * float(i) / float(DIRECTIONS);
			vec2 offset = vec2(cos(angle), sin(angle)) * radius * SCREEN_PIXEL_SIZE;
			if (coverage(SCREEN_UV + offset) > 0.5) {
				nearest = radius;
				break;
			}
		}
	}
	float stroke = stroke_px <= 0.0
		? 0.0
		: 1.0 - smoothstep(stroke_px - softness * 0.5, stroke_px + softness * 0.5, nearest);
	float alpha = max(text.a, stroke * stroke_color.a);
	vec3 rgb = mix(stroke_color.rgb, text.rgb, text.a);
	COLOR = vec4(rgb, alpha) * COLOR;
}
