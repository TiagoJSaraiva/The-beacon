class_name LightingTab
extends DebugTab
## Aba "Luz" do painel de debug: regula ao vivo a força e o alcance das luzes do farol (geral, do
## térreo e da escada, da cabine), a luz ambiente e a exposição da câmera do jogador, para testar a
## ambientação. Os valores continuam valendo quando a noite recarrega (`LightingTuning.session`).
## As câmeras de segurança usam o ambiente do mundo e não mudam.

var _lighthouse: Lighthouse
## Cópia do ambiente da câmera do jogador: o da cena é um recurso compartilhado.
var _environment: Environment
var _fullbright: FullbrightView
var _defaults: LightingTuning
var _current: LightingTuning
var _sliders: Dictionary[StringName, HSlider] = {}


## Monta a aba para o farol e o jogador dados: troca o ambiente da câmera do jogador por uma cópia
## e aplica os valores guardados da sessão, se houver.
func setup(lighthouse: Lighthouse, player: Player) -> void:
	_lighthouse = lighthouse
	var camera: Camera3D = player.view_camera()
	_environment = camera.environment.duplicate() as Environment
	camera.environment = _environment
	# Criado depois da troca: "Sem escuridão" devolve a cópia, não o recurso da cena.
	_fullbright = FullbrightView.new(camera)
	_defaults = LightingTuning.from_scene(lighthouse.interior_lights, _environment)
	_current = (
		LightingTuning.session.copy() if LightingTuning.session != null else _defaults.copy()
	)
	_apply()

	add_title("Luzes do farol")
	_add_value_slider(&"light_scale", "Força das luzes (geral)", 0.0, 2.0)
	_add_value_slider(&"lower_scale", "Térreo e escada (×)", 0.0, 3.0)
	_add_value_slider(&"upper_scale", "Cabine (×)", 0.0, 3.0)
	_add_value_slider(&"range_scale", "Alcance das luzes (×)", 0.1, 3.0)
	add_title("Câmera do jogador")
	_add_value_slider(&"ambient_energy", "Luz ambiente (0 = breu)", 0.0, 1.0)
	_add_value_slider(&"exposure", "Exposição", 0.1, 3.0)
	add_toggle("Sem escuridão", false, _fullbright.set_active)
	add_buttons({"Restaurar padrão": _restore_defaults, "Escrever no console": _print_values})
	add_status(
		(
			'Valem até fechar o jogo, inclusive ao recomeçar a noite. Com "Sem escuridão" ligado, a'
			+ " luz ambiente e a exposição só aparecem ao desligá-lo."
		)
	)


## Devolve os valores de luz, só quando diferem dos da cena.
func readout() -> String:
	if _current == null or _current.equals(_defaults):
		return ""
	return (
		"Luz: geral %.2f · térreo ×%.2f · cabine ×%.2f · alcance ×%.2f · ambiente %.2f · exposição %.2f"
		% [
			_current.light_scale,
			_current.lower_scale,
			_current.upper_scale,
			_current.range_scale,
			_current.ambient_energy,
			_current.exposure,
		]
	)


## Acrescenta o controle deslizante do valor `property` de `LightingTuning`.
func _add_value_slider(
	property: StringName, label_text: String, range_min: float, range_max: float
) -> void:
	_sliders[property] = add_slider(
		label_text,
		range_min,
		range_max,
		0.05,
		_current.get(property),
		func(value: float) -> void: _change(property, value)
	)


## Muda um valor, guarda-o na sessão e aplica.
func _change(property: StringName, value: float) -> void:
	_current.set(property, value)
	LightingTuning.session = _current.copy()
	_apply()


## Aplica os valores atuais às luzes do farol e ao ambiente da câmera do jogador.
func _apply() -> void:
	_current.apply_to_lights(
		_lighthouse.interior_lights, _lighthouse.lower_lights, _lighthouse.upper_lights
	)
	_current.apply_to_environment(_environment)


## Volta aos valores da cena e esquece os da sessão.
func _restore_defaults() -> void:
	for property: StringName in _sliders:
		# Mudar o valor chama `_change`, que atualiza o rótulo e aplica.
		_sliders[property].value = _defaults.get(property)
	_current = _defaults.copy()
	LightingTuning.session = null
	_apply()
	show_status("Valores da cena restaurados.")


## Escreve os valores atuais no console, com onde cada um fica no projeto.
func _print_values() -> void:
	print(_current.describe())
	show_status("Valores escritos no console.")
