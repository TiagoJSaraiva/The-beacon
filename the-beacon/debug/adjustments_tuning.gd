class_name AdjustmentsTuning
extends RefCounted
## Valores da aba Ajustes do painel de debug, pedidos pelo tester: altura da visão sentado,
## distância da cadeira à mesa, escala do monitor e o traço da tecla de interagir (grossura e
## desfoque). `session` guarda os últimos valores escolhidos enquanto o jogo está aberto, para
## valerem de novo quando a noite recarrega.

## Valores escolhidos no painel nesta execução do jogo; null enquanto ninguém mudou nada.
static var session: AdjustmentsTuning = null

## Altura da cabeça sentado, em metros (`Player.seated_head_height`).
var seated_head_height: float = 1.15
## Distância do centro da mesa ao da cadeira, em metros (o z da `Chair` dentro da `Desk`).
var chair_distance: float = 0.85
## Escala do monitor da mesa (a do nó `Monitor` dentro da `Desk`).
var monitor_scale: float = 1.4
## Grossura e desfoque do traço da tecla de interagir, em pixels (`Hud`).
var prompt_stroke_px: float = 3.0
var prompt_stroke_blur_px: float = 1.0


## Devolve os valores como estão na cena: o jogador, a cadeira e o monitor da mesa e a HUD.
static func from_scene(
	player: Player, chair: Node3D, monitor: Node3D, hud: Hud
) -> AdjustmentsTuning:
	var tuning := AdjustmentsTuning.new()
	tuning.seated_head_height = player.seated_head_height
	tuning.chair_distance = chair.position.z
	tuning.monitor_scale = monitor.scale.x
	tuning.prompt_stroke_px = hud.prompt_stroke_px
	tuning.prompt_stroke_blur_px = hud.prompt_stroke_blur_px
	return tuning


## Põe a cadeira na distância e o monitor na escala destes valores. A cadeira só anda no eixo que
## a afasta da mesa; o monitor cresce a partir da base, que fica no tampo.
func apply_to_desk(chair: Node3D, monitor: Node3D) -> void:
	chair.position.z = chair_distance
	monitor.scale = Vector3.ONE * monitor_scale


## Devolve uma cópia destes valores.
func copy() -> AdjustmentsTuning:
	var other := AdjustmentsTuning.new()
	other.seated_head_height = seated_head_height
	other.chair_distance = chair_distance
	other.monitor_scale = monitor_scale
	other.prompt_stroke_px = prompt_stroke_px
	other.prompt_stroke_blur_px = prompt_stroke_blur_px
	return other


## Diz se os valores são iguais aos de `other`.
func equals(other: AdjustmentsTuning) -> bool:
	return (
		is_equal_approx(seated_head_height, other.seated_head_height)
		and is_equal_approx(chair_distance, other.chair_distance)
		and is_equal_approx(monitor_scale, other.monitor_scale)
		and is_equal_approx(prompt_stroke_px, other.prompt_stroke_px)
		and is_equal_approx(prompt_stroke_blur_px, other.prompt_stroke_blur_px)
	)


## Devolve os valores numa linha, para copiar ao projeto: onde cada um fica entre parênteses.
func describe() -> String:
	return (
		(
			"Ajustes: visão sentado %.2f m (Player.seated_head_height, player/player.tscn),"
			+ " cadeira a %.2f m do centro da mesa (z de Desk/Chair) e monitor ×%.2f"
			+ " (escala de Desk/Monitor, lighthouse/lighthouse.tscn), traço do E %.1f px e"
			+ " desfoque %.1f px (Hud.prompt_stroke_px e prompt_stroke_blur_px, ui/hud/hud.tscn)"
		)
		% [
			seated_head_height,
			chair_distance,
			monitor_scale,
			prompt_stroke_px,
			prompt_stroke_blur_px,
		]
	)
