// Contorno de destaque em espaço de tela (ver HighlightRenderer). Roda num quad que cobre a tela
// inteira, na câmera do jogador. Lê a máscara do objeto em foco (highlight_mask.gdshader), alarga a
// silhueta em `thickness_px` pixels e pinta só a faixa de fora dela, de largura constante em
// qualquer distância e sem linhas internas. Esconde o que está atrás de outro objeto comparando a
// distância do objeto com a da cena. `fill_color` pinta o interior (alfa zero = só o contorno).
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 outline_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 fill_color : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float thickness_px = 2.0;
// Folga, em metros e em fração da distância, para a profundidade da cena e a da máscara (as duas
// vêm da mesma malha, mas a máscara é meia precisão) não esconderem o próprio objeto.
uniform float occlusion_margin = 0.05;
uniform float occlusion_margin_ratio = 0.02;

// 12 direções igualmente espaçadas; dois anéis de amostras (a meia espessura e na espessura).
const int DIRECTION_COUNT = 12;
const vec2 DIRECTIONS[DIRECTION_COUNT] = vec2[](
	vec2(1.0, 0.0), vec2(0.866, 0.5), vec2(0.5, 0.866), vec2(0.0, 1.0),
	vec2(-0.5, 0.866), vec2(-0.866, 0.5), vec2(-1.0, 0.0), vec2(-0.866, -0.5),
	vec2(-0.5, -0.866), vec2(0.0, -1.0), vec2(0.5, -0.866), vec2(0.866, -0.5)
);
const float NO_OBJECT = 1e9;

void vertex() {
	// Quad de 2x2 centrado na câmera: vira um retângulo que cobre a tela, no plano próximo.
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 texel = 1.0 / vec2(textureSize(mask_tex, 0));
	vec4 here = texture(mask_tex, SCREEN_UV);
	float coverage = here.r;
	float reach = coverage;
	// Distância do objeto mais perto entre este pixel e os vizinhos (a máscara guarda G * R).
	float object_distance = here.r > 0.5 ? here.g / here.r : NO_OBJECT;
	for (int ring = 1; ring <= 2; ring++) {
		float radius = thickness_px * float(ring) * 0.5;
		for (int i = 0; i < DIRECTION_COUNT; i++) {
			vec4 tap = texture(mask_tex, SCREEN_UV + DIRECTIONS[i] * radius * texel);
			reach = max(reach, tap.r);
			if (tap.r > 0.5) {
				object_distance = min(object_distance, tap.g / tap.r);
			}
		}
	}

	float outline_alpha = outline_color.a * reach * (1.0 - coverage);
	float fill_alpha = fill_color.a * coverage;
	float alpha = outline_alpha + fill_alpha;
	if (alpha <= 0.0 || object_distance >= NO_OBJECT) {
		discard;
	}

	// Distância da cena neste pixel, no eixo de visão (0 na profundidade é o céu, no infinito).
	float depth = texture(depth_tex, SCREEN_UV).x;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float scene_distance = depth > 0.0 ? -view.z / view.w : NO_OBJECT;
	float margin = occlusion_margin + occlusion_margin_ratio * object_distance;
	if (scene_distance < object_distance - margin) {
		discard;
	}

	ALBEDO = (outline_color.rgb * outline_alpha + fill_color.rgb * fill_alpha) / alpha;
	ALPHA = alpha;
}
