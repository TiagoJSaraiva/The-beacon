class_name Game
extends Node3D
## Uma noite do plantão (decisão 0015): aplica a dificuldade e o estado que veio das noites
## anteriores, liga os sinais entre jogador, farol, sistemas e HUD, e às 06:00 recolhe o
## estado para a noite seguinte, a vitória ou o save.

signal run_won(difficulty_id: StringName)
signal run_lost(cause: StringName)

## Dificuldade usada ao rodar esta cena direto (sem passar pelo menu).
@export var default_difficulty: DifficultyConfig
## Ordem de desbloqueio das dificuldades.
@export var catalog: DifficultyCatalog

## Dificuldade escolhida, como está no `.tres`; é ela que passa de uma noite para a outra.
var difficulty: DifficultyConfig
## Cópia da dificuldade com os valores da noite atual (tabela por noite, decisão 0031). É a que
## os sistemas recebem.
var night_config: DifficultyConfig
var run: RunState

@onready var _world: Node3D = %World
@onready var _player: Player = %Player
@onready var _lighthouse: Lighthouse = %Lighthouse
@onready var _exterior: Exterior = %Exterior
@onready var _night_director: NightDirector = %NightDirector
@onready var _event_director: EventDirector = %EventDirector
@onready var _fog: FogSystem = %FogSystem
@onready var _fog_visuals: FogVisuals = %FogVisuals
@onready var _boats: BoatDirector = %BoatDirector
@onready var _drowned: DrownedDirector = %DrownedDirector
@onready var _figurehead: FigureheadDirector = %FigureheadDirector
@onready var _tutorial: TutorialDirector = %TutorialDirector
@onready var _navigation: NavigationRegion3D = %Navigation
@onready var _hud: Hud = %Hud
@onready var _night_end: NightEndScreen = %NightEndScreen
@onready var _game_over: GameOverScreen = %GameOverScreen
@onready var _victory: VictoryScreen = %VictoryScreen
@onready var _pause_menu: PauseMenu = %PauseMenu
@onready var _carryover: RunCarryover = %RunCarryover
@onready var _debug_panel: DebugPanel = %DebugPanel
@onready var _height_override: LighthouseHeightOverride = %LighthouseHeightOverride
@onready var _camera_control: CameraControl = %CameraControl


## Monta a noite: lê o pedido, consome o save, pega os valores da noite, configura os sistemas,
## ajusta a altura do térreo (só no modo debug, decisão 0040), liga os sistemas, aplica o estado
## persistente, inicia a noite e assa a navmesh um frame depois.
func _ready() -> void:
	_read_run_request()
	night_config = BalanceService.config_for_night(difficulty, run.current_night)
	# Começar a noite consome o save: qualquer saída antes do próximo "Salvar e sair",
	# inclusive fechar o jogo à força, perde a partida (decisão 0014).
	SaveService.delete_run()
	_configure_systems()
	_height_override.apply()
	_connect_signals()
	_apply_settings()
	_carryover.apply(run)
	_night_director.start_night(run.current_night)
	# O CSG monta a geometria no primeiro frame; só então a navmesh enxerga o farol.
	await get_tree().process_frame
	_navigation.bake_navigation_mesh(false)


## Passa os valores da noite e as referências aos sistemas, registra os eventos e liga as câmeras
## ao monitor e aos barcos (o rádio só ouve o canal aberto). Só a câmera do canal aberto
## renderiza, e só com o monitor à vista.
func _configure_systems() -> void:
	_player.configure(night_config)
	_lighthouse.configure(night_config)
	_night_director.configure(night_config.time)
	_event_director.configure(night_config)
	_fog.configure(night_config.fog)
	_boats.configure(night_config.boat)
	_boats.boat_path = _exterior.boat_path
	_drowned.configure(night_config.drowned)
	_drowned.setup(_lighthouse, _player)
	_figurehead.configure(night_config.figurehead)
	# A porta de dentro é chão ligado a todo o interior: a âncora do surgimento das carrancas.
	_figurehead.setup(_player, _lighthouse.drowned_entry_point())
	_tutorial.setup(
		night_config.tutorial_enabled,
		_night_director,
		_lighthouse,
		_fog,
		_boats,
		_drowned,
		_figurehead
	)
	_lighthouse.register_events(_event_director)
	_fog.register_events(_event_director)
	_boats.register_events(_event_director)
	_lighthouse.monitor.live_channel_changed.connect(_exterior.show_live_channel)
	_lighthouse.show_camera_feeds(_exterior.channel_feeds())
	_boats.watch_cameras(_exterior.channel_cameras(), _lighthouse.monitor.channels.current)
	_fog_visuals.setup(_fog, _exterior.boat_path)
	_debug_panel.setup(catalog, difficulty, night_config, run)


## Liga os sinais entre jogador, farol, sistemas, HUD e telas (lista em `docs/arquitetura.md`).
func _connect_signals() -> void:
	_player.interaction.focus_changed.connect(_hud.show_prompt)
	_player.interaction.hold_progress_changed.connect(_hud.show_hold_progress)
	_player.sprint_blocked_changed.connect(_hud.set_hurt_border)
	_tutorial.message_changed.connect(_hud.show_tutorial)
	_player.died.connect(_on_player_died)
	_night_director.time_changed.connect(_lighthouse.show_time)
	_night_director.night_started.connect(_on_night_started)
	_night_director.night_ended.connect(_on_night_ended)
	_night_end.continue_requested.connect(_on_night_end_continue_requested)
	_night_end.save_and_exit_requested.connect(_on_night_end_save_and_exit_requested)
	_game_over.retry_requested.connect(_on_game_over_retry_requested)
	_game_over.menu_requested.connect(SceneRouter.go_to_main_menu)
	_game_over.quit_requested.connect(SceneRouter.quit_game)
	_victory.menu_requested.connect(SceneRouter.go_to_main_menu)
	_pause_menu.paused_changed.connect(_lock_player)
	_debug_panel.opened_changed.connect(_lock_player)
	_camera_control.active_changed.connect(_lock_player)
	_debug_panel.restart_night_requested.connect(_on_debug_panel_restart_night_requested)
	_debug_panel.night_jump_requested.connect(_on_debug_panel_night_jump_requested)
	_pause_menu.exit_requested.connect(_on_pause_menu_exit_requested)
	Settings.changed.connect(_apply_settings)
	_lighthouse.jerrycan_carried_changed.connect(_player.set_carrying)
	_lighthouse.chair.sit_requested.connect(_player.sit)
	_player.drop_requested.connect(_lighthouse.drop_jerrycan)
	_lighthouse.beam_operational_changed.connect(_fog.set_beam_operational)
	_lighthouse.beam_lit_changed.connect(_boats.set_beam_lit)
	_lighthouse.radio.answered.connect(_boats.warn_calling_boats)
	_lighthouse.monitor.channel_changed.connect(_boats.set_watched_channel)
	_fog.stage_changed.connect(_lighthouse.set_fog_stage)
	_fog.stage_changed.connect(_figurehead.set_fog_stage)
	_fog.stage_changed.connect(_drowned.set_fog_stage)
	_fog.route_fog_changed.connect(_boats.set_route_fog)
	_figurehead.player_blinded.connect(_hud.show_blindness)
	_figurehead.player_knocked_down.connect(_player.knock_down)
	_boats.calling_changed.connect(_lighthouse.radio.set_ringing)
	_boats.boat_sank.connect(_drowned.add_drowned_point)


## Usa o pedido do SceneRouter; sem pedido (cena aberta direto no editor ou em teste),
## começa um plantão novo na dificuldade padrão.
func _read_run_request() -> void:
	var request: RunRequest = SceneRouter.take_run_request()
	if request == null:
		difficulty = default_difficulty
		run = RunState.new_run(BalanceService.config_for_night(difficulty, 1))
		return
	difficulty = request.difficulty
	run = request.run


## Repassa ao jogador a sensibilidade atual. Roda ao montar a noite e a cada `Settings.changed`.
func _apply_settings() -> void:
	_player.sensitivity_scale = Settings.state.sensitivity_scale


## Congela (ou retoma) toda a simulação; HUD e telas continuam respondendo. Desliga o painel de
## debug enquanto congelada.
func _set_simulation_running(running: bool) -> void:
	# Antes de congelar: fechar o painel de debug devolve os controles e o `World`.
	_debug_panel.enabled = running
	_world.process_mode = Node.PROCESS_MODE_INHERIT if running else Node.PROCESS_MODE_DISABLED
	_player.set_controls_enabled(running)
	_pause_menu.enabled = running
	if not running:
		_hud.show_prompt(false)
		_hud.show_hold_progress(0.0, false)


## Zera o sorteio de eventos para a noite que começa.
func _on_night_started(_night: int) -> void:
	_event_director.reset_night()


## Congela a simulação, recolhe o estado persistente e segue para a vitória ou para a tela de fim
## de noite. Às 06:00 a noite termina mesmo com algo em andamento (GDD 1.2.1); a próxima noite
## recarrega a cena do zero.
func _on_night_ended(night: int) -> void:
	_set_simulation_running(false)
	_carryover.capture(run)
	if run.is_last_night():
		_win_run()
	else:
		run.advance_night()
		_night_end.show_night(night)


## Carrega a noite seguinte sem gravar o save.
func _on_night_end_continue_requested() -> void:
	SceneRouter.play_night(difficulty, run)


## Grava o save, que já aponta para a noite seguinte (decisão 0014), e volta ao menu.
func _on_night_end_save_and_exit_requested() -> void:
	SaveService.write_run(run.to_dict())
	SceneRouter.go_to_main_menu()


## Trava ou libera os controles do jogador enquanto o menu de pausa, o painel de debug ou o modo
## de câmera do debug está aberto e, ao travar, esconde a barra de progresso.
func _lock_player(locked: bool) -> void:
	_player.set_controls_enabled(not locked)
	if locked:
		_hud.show_hold_progress(0.0, false)


## Volta ao menu. O save já foi consumido ao começar a noite, então sair daqui perde a partida
## (decisão 0014).
func _on_pause_menu_exit_requested() -> void:
	SceneRouter.go_to_main_menu()


## Recarrega a noite atual com o mesmo `RunState` e os valores editados no painel de debug.
func _on_debug_panel_restart_night_requested() -> void:
	SceneRouter.play_night(difficulty, run)


## Carrega a noite pedida no painel de debug, com o estado que veio das noites anteriores (pontos
## de Afogado, mangueira, bateria) como estava no começo desta.
func _on_debug_panel_night_jump_requested(night: int) -> void:
	run.go_to_night(night)
	SceneRouter.play_night(difficulty, run)


## Congela a simulação, apaga o save, mostra a tela de morte e emite `run_lost` com a causa.
func _on_player_died(cause: StringName) -> void:
	_set_simulation_running(false)
	# Morrer perde o plantão inteiro (GDD 1.2.15).
	SaveService.delete_run()
	_game_over.show_screen()
	run_lost.emit(cause)


## Começa um plantão novo na mesma dificuldade.
func _on_game_over_retry_requested() -> void:
	SceneRouter.start_new_run(difficulty)


## Apaga o save, libera a próxima dificuldade, mostra a vitória e emite `run_won` (GDD 1.2.14 e
## 1.2.15).
func _win_run() -> void:
	SaveService.delete_run()
	SaveService.register_victory(difficulty.id, catalog)
	_victory.show_result(difficulty.display_name, run.total_nights)
	run_won.emit(difficulty.id)
