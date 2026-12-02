class_name AdjustmentsTab
extends DebugTab
## Aba "Ajustes" do painel de debug: regula ao vivo a altura da visão sentado, a distância da
## cadeira à mesa, a escala do monitor e o traço da tecla de interagir, para o tester achar os
## valores jogando. Os valores continuam valendo quando a noite recarrega
## (`AdjustmentsTuning.session`) e aparecem na própria aba, para anotar.

var _player: Player
var _chair: Node3D
var _monitor: Node3D
var _hud: Hud
var _defaults: AdjustmentsTuning
var _current: AdjustmentsTuning
var _sliders: Dictionary[StringName, HSlider] = {}


## Monta a aba para o jogador, a cadeira e o monitor da mesa e a HUD dados e aplica os valores
## guardados da sessão, se houver.
func setup(player: Player, lighthouse: Lighthouse, hud: Hud) -> void:
	_player = player
	_chair = lighthouse.chair
	_monitor = lighthouse.monitor
	_hud = hud
	_defaults = AdjustmentsTuning.from_scene(player, _chair, _monitor, hud)
	_current = (
		AdjustmentsTuning.session.copy() if AdjustmentsTuning.session != null else _defaults.copy()
	)
	_apply()

	add_title("Cabine")
	_add_value_slider(&"seated_head_height", "Altura da visão sentado (m)", 0.7, 1.6, 0.01)
	_add_value_slider(&"chair_distance", "Distância da cadeira à mesa (m)", 0.4, 1.6, 0.01)
	_add_value_slider(&"monitor_scale", "Escala do monitor (×)", 0.6, 2.5, 0.05)
	add_title("Tecla de interagir (E)")
	_add_value_slider(&"prompt_stroke_px", "Grossura do traço (px)", 0.0, 12.0, 0.5)
	_add_value_slider(&"prompt_stroke_blur_px", "Desfoque do traço (px)", 0.0, 12.0, 0.5)
	add_buttons({"Restaurar padrão": _restore_defaults, "Escrever no console": _print_values})
	add_status(
		(
			"Valem até fechar o jogo, inclusive ao recomeçar a noite. A distância da cadeira é do"
			+ " centro da mesa ao da cadeira."
		)
	)


## Devolve os ajustes, só quando diferem dos da cena.
func readout() -> String:
	if _current == null or _current.equals(_defaults):
		return ""
	return (
		"Ajustes: visão sentado %.2f · cadeira %.2f m · monitor ×%.2f · traço %.1f px · desfoque %.1f px"
		% [
			_current.seated_head_height,
			_current.chair_distance,
			_current.monitor_scale,
			_current.prompt_stroke_px,
			_current.prompt_stroke_blur_px,
		]
	)


## Acrescenta o controle deslizante do valor `property` de `AdjustmentsTuning`.
func _add_value_slider(
	property: StringName, label_text: String, range_min: float, range_max: float, step: float
) -> void:
	_sliders[property] = add_slider(
		label_text,
		range_min,
		range_max,
		step,
		_current.get(property),
		func(value: float) -> void: _change(property, value)
	)


## Muda um valor, guarda-o na sessão e aplica.
func _change(property: StringName, value: float) -> void:
	_current.set(property, value)
	AdjustmentsTuning.session = _current.copy()
	_apply()


## Aplica os valores atuais ao jogador, à mesa e à HUD. Sentado, o jogador vai junto com a cadeira.
func _apply() -> void:
	_player.seated_head_height = _current.seated_head_height
	_current.apply_to_desk(_chair, _monitor)
	_player.move_seat(_chair.global_transform)
	_hud.set_prompt_stroke(_current.prompt_stroke_px, _current.prompt_stroke_blur_px)


## Volta aos valores da cena e esquece os da sessão.
func _restore_defaults() -> void:
	for property: StringName in _sliders:
		# Mudar o valor chama `_change`, que atualiza o rótulo e aplica.
		_sliders[property].value = _defaults.get(property)
	_current = _defaults.copy()
	AdjustmentsTuning.session = null
	_apply()
	show_status("Valores da cena restaurados.")


## Escreve os valores atuais no console, com onde cada um fica no projeto.
func _print_values() -> void:
	print(_current.describe())
	show_status("Valores escritos no console.")
