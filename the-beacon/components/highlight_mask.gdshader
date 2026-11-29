// Máscara do contorno de destaque (ver HighlightRenderer). Desenha a silhueta do objeto em foco
// numa imagem à parte: R vale 1 dentro da silhueta e G guarda a distância da superfície à câmera,
// em metros, no eixo de visão. O shader de composição lê as duas para traçar o contorno e para
// esconder o que está atrás de outros objetos.
//
// G sai multiplicado pela cobertura do pixel (o MSAA da máscara mistura a borda com o fundo, que
// vale zero); a composição divide G por R para recuperar a distância.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

void fragment() {
	ALBEDO = vec3(1.0, -VERTEX.z, 0.0);
}
