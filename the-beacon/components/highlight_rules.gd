class_name HighlightRules
extends RefCounted
## Regras do contorno de destaque em espaço de tela (regra pura): a largura do traço em pixels e o
## tamanho da imagem em que a máscara do objeto é desenhada.

## Altura de referência, em pixels, da largura configurada do traço.
const REFERENCE_HEIGHT := 1080.0


## Devolve a largura do traço em pixels do buffer 3D de altura `buffer_height`. A largura de
## `base_px` vale para a altura de referência (1080) e cresce ou encolhe com o buffer, para o
## traço parecer o mesmo em qualquer janela e resolução 3D. Nunca fica abaixo de 1 pixel.
static func thickness_px(buffer_height: int, base_px: float) -> float:
	return maxf(1.0, base_px * float(buffer_height) / REFERENCE_HEIGHT)


## Devolve o tamanho, em pixels, do buffer 3D de uma janela de `window_size` com a resolução 3D em
## `scale_3d` (fração de 0 a 1). A máscara precisa ter exatamente esse tamanho para casar pixel a
## pixel com a cena; nunca devolve menos de 1 pixel por eixo.
static func buffer_size(window_size: Vector2i, scale_3d: float) -> Vector2i:
	var scaled := Vector2(window_size) * scale_3d
	return Vector2i(maxi(1, roundi(scaled.x)), maxi(1, roundi(scaled.y)))
