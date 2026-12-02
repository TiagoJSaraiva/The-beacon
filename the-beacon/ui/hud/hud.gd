class_name Hud
extends CanvasLayer
## HUD mínima: hotkey de interação, barra de progresso e texto do tutorial (GDD 1.2.21 e
## 9.1), mais os efeitos de tela causados por eventos, que não são informação de estado:
## cegueira e borda vermelha. A tecla de interagir e as marcações `{ação}` do tutorial
## mostram a tecla atual (decisão 0018) do último dispositivo usado. A tecla de interagir tem um
## traço preto em volta (`ui/hud/prompt_stroke.gdshader`), para ser lida sobre fundo claro.

## Pixels a mais na margem do traço, para a borda suavizada não ser cortada.
const PROMPT_MARGIN_SLACK := 2.0

@export var blind_fade_seconds: float = 0.6
## Inclinação do analógico a partir da qual a HUD passa a mostrar os botões do controle.
@export var joypad_switch_deadzone: float = 0.5
## Grossura do traço preto em volta da tecla de interagir, em pixels (0 = sem traço).
@export_range(0.0, 12.0, 0.5) var prompt_stroke_px: float = 3.0
## Desfoque da borda de fora do traço, em pixels (0 = borda nítida).
@export_range(0.0, 12.0, 0.5) var prompt_stroke_blur_px: float = 1.0

var _blind_tween: Tween
var _using_joypad: bool = false
var _tutorial_template: String = ""

@onready var _prompt: Label = %Prompt
@onready var _prompt_group: CanvasGroup = %PromptGroup
@onready var _hold_bar: ProgressBar = %HoldBar
@onready var _blindness: ColorRect = %Blindness
@onready var _hurt_border: Panel = %HurtBorder
@onready var _tutorial_text: Label = %TutorialText


## Passa a acompanhar as mudanças de teclas, mostra as atuais e aplica o traço da tecla de
## interagir.
func _ready() -> void:
	Settings.changed.connect(_refresh_texts)
	_refresh_texts()
	set_prompt_stroke(prompt_stroke_px, prompt_stroke_blur_px)


## Detecta o último dispositivo usado e, ao trocar, atualiza as teclas mostradas.
func _input(event: InputEvent) -> void:
	var joypad: bool = false
	if event is InputEventJoypadButton:
		joypad = true
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) < joypad_switch_deadzone:
			return
		joypad = true
	elif not (event is InputEventKey or event is InputEventMouseButton):
		return
	if joypad != _using_joypad:
		_using_joypad = joypad
		_refresh_texts()


## Mostra ou esconde a tecla de interagir.
func show_prompt(visible_now: bool) -> void:
	_prompt_group.visible = visible_now


## Muda a grossura e o desfoque do traço da tecla de interagir, em pixels (o painel de debug usa
## isto ao vivo). Valores negativos valem 0.
func set_prompt_stroke(stroke_px: float, blur_px: float) -> void:
	prompt_stroke_px = maxf(stroke_px, 0.0)
	prompt_stroke_blur_px = maxf(blur_px, 0.0)
	var material := _prompt_group.material as ShaderMaterial
	material.set_shader_parameter("stroke_px", prompt_stroke_px)
	material.set_shader_parameter("blur_px", prompt_stroke_blur_px)
	# O CanvasGroup só desenha a área dos filhos mais esta margem: ela precisa caber o traço
	# inteiro, com o desfoque.
	_prompt_group.fit_margin = ceilf(prompt_stroke_px + prompt_stroke_blur_px) + PROMPT_MARGIN_SLACK


## Atualiza a barra de progresso (0 a 1) e a mostra só com a interação ativa.
func show_hold_progress(ratio: float, active: bool) -> void:
	_hold_bar.value = ratio
	_hold_bar.visible = active


## Cobre a tela de preto por `seconds` (pulo da carranca), voltando aos poucos.
func show_blindness(seconds: float) -> void:
	if _blind_tween != null:
		_blind_tween.kill()
	_blindness.modulate.a = 1.0
	_blind_tween = create_tween()
	_blind_tween.tween_interval(maxf(seconds - blind_fade_seconds, 0.0))
	_blind_tween.tween_property(_blindness, "modulate:a", 0.0, blind_fade_seconds)


## Mostra o texto do tutorial, o único da HUD, com as teclas atuais no lugar das marcações
## `{ação}`. Vazio esconde.
func show_tutorial(text: String) -> void:
	_tutorial_template = text
	_tutorial_text.visible = not text.is_empty()
	_refresh_texts()


## Mostra a borda vermelha enquanto a corrida está bloqueada por queda.
func set_hurt_border(active: bool) -> void:
	_hurt_border.visible = active


## Reescreve o prompt e o tutorial com as teclas atuais do dispositivo em uso.
func _refresh_texts() -> void:
	_prompt.text = Settings.bindings.label_for(&"interact", _using_joypad)
	var text: String = _tutorial_template
	for action: StringName in InputBindings.KEYBOARD_ACTIONS:
		text = text.replace("{%s}" % action, Settings.bindings.label_for(action, _using_joypad))
	_tutorial_text.text = text
