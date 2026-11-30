class_name SkyClock
extends Node
## Leva o andamento da noite ao céu (`Sky3D`): a lua e as estrelas andam conforme o relógio do
## jogo, mas numa faixa de horas própria (ver `SkyTimeRules`), para a noite começar no azul escuro
## e terminar no clarão do amanhecer. O relógio próprio da Sky3D fica desligado na cena.

@export var sky: Sky3D
@export var night_director: NightDirector
## Hora do céu no início da noite. Com o lugar e a data da cena, 22h é o sol 21° abaixo do
## horizonte: céu roxo-escuro com um resto de crepúsculo e a lua já à vista. Às 21h o horizonte
## ainda fica vermelho, como um pôr do sol.
@export_range(0.0, 24.0, 0.25) var sky_start_hour: float = 22.0
## Hora do céu no fim da noite. 5h30 é o sol 6° abaixo do horizonte: o clarão do amanhecer.
@export_range(0.0, 24.0, 0.25) var sky_end_hour: float = 5.5


## Passa a acompanhar cada minuto do relógio da noite.
func _ready() -> void:
	night_director.time_changed.connect(_on_time_changed)


## Põe o céu na hora que corresponde ao andamento atual da noite.
func _on_time_changed(_display_text: String) -> void:
	if night_director.clock != null:
		sky.current_time = SkyTimeRules.sky_hour(
			night_director.clock.progress(), sky_start_hour, sky_end_hour
		)
