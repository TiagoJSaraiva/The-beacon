class_name LightingTuning
extends RefCounted
## Valores de luz e escuridão da aba Luz do painel de debug: força das luzes do farol (geral, do
## térreo e da escada, da cabine), alcance delas, luz ambiente e exposição da câmera do jogador.
## `session` guarda os últimos valores escolhidos enquanto o jogo está aberto, para valerem de
## novo quando a noite recarrega.

## Valores escolhidos no painel nesta execução do jogo; null enquanto ninguém mudou nada.
static var session: LightingTuning = null

var light_scale: float = 0.4
var lower_scale: float = 1.0
var upper_scale: float = 1.0
var range_scale: float = 1.0
var ambient_energy: float = 0.0
var exposure: float = 1.0


## Devolve os valores como estão na cena: as escalas das luzes e o ambiente da câmera do jogador.
static func from_scene(lights: InteriorLights, environment: Environment) -> LightingTuning:
	var tuning := LightingTuning.new()
	tuning.light_scale = lights.light_scale
	tuning.range_scale = lights.range_scale
	tuning.ambient_energy = environment.ambient_light_energy
	tuning.exposure = environment.tonemap_exposure
	return tuning


## Devolve uma cópia destes valores.
func copy() -> LightingTuning:
	var other := LightingTuning.new()
	other.light_scale = light_scale
	other.lower_scale = lower_scale
	other.upper_scale = upper_scale
	other.range_scale = range_scale
	other.ambient_energy = ambient_energy
	other.exposure = exposure
	return other


## Diz se os valores são iguais aos de `other`.
func equals(other: LightingTuning) -> bool:
	return (
		is_equal_approx(light_scale, other.light_scale)
		and is_equal_approx(lower_scale, other.lower_scale)
		and is_equal_approx(upper_scale, other.upper_scale)
		and is_equal_approx(range_scale, other.range_scale)
		and is_equal_approx(ambient_energy, other.ambient_energy)
		and is_equal_approx(exposure, other.exposure)
	)


## Aplica as escalas às luzes do farol: `lower` é o grupo do térreo e da escada, `upper` o da
## cabine.
func apply_to_lights(lights: InteriorLights, lower: Node3D, upper: Node3D) -> void:
	lights.light_scale = light_scale
	lights.range_scale = range_scale
	lights.set_group_scale(lower, lower_scale)
	lights.set_group_scale(upper, upper_scale)


## Aplica a luz ambiente e a exposição ao ambiente dado (o da câmera do jogador).
func apply_to_environment(environment: Environment) -> void:
	environment.ambient_light_energy = ambient_energy
	environment.tonemap_exposure = exposure


## Devolve os valores numa linha, para copiar ao projeto: onde cada um fica na cena entre
## parênteses.
func describe() -> String:
	return (
		(
			"Luz: geral %.2f (InteriorLights.light_scale), térreo e escada ×%.2f, cabine ×%.2f,"
			+ " alcance ×%.2f (InteriorLights.range_scale), ambiente %.2f e exposição %.2f"
			+ " (player/interior_environment.tres)"
		)
		% [light_scale, lower_scale, upper_scale, range_scale, ambient_energy, exposure]
	)
