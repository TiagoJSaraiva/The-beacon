extends SceneTree
## Etapa do scripts/build.ps1 (decisão 0042). Escreve na pasta do build de debug, recebida depois
## de "--", os arquivos que o modo debug lê ao lado do executável: o `lighthouse_debug.txt` com o
## modelo do jogo (altura padrão) e o `balance_debug.json` com as tabelas do projeto. Sai com
## código 1 se algum não for escrito. Fica em scripts/ (ignorado pelo Godot) porque não faz parte
## do jogo.

const BALANCE_SERVICE := "res://autoload/balance_service.gd"
const CATALOG := "res://config/difficulties/catalog.tres"


## Escreve os dois arquivos na pasta recebida e sai com o código do resultado.
func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Uso: --script write_debug_files.gd -- <pasta do build>")
		quit(1)
		return
	var folder: String = args[0]
	var height_ok: bool = _write_height_file(folder)
	var balance_ok: bool = _write_balance_file(folder)
	quit(0 if height_ok and balance_ok else 1)


## Escreve o modelo do arquivo da altura do térreo na pasta, trocando um que já esteja lá, e diz
## se deu certo.
func _write_height_file(folder: String) -> bool:
	var path: String = folder.path_join(LighthouseHeightFile.FILE_NAME)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	if not LighthouseHeightFile.ensure_template(path):
		printerr("Não deu para escrever %s" % path)
		return false
	print("Escrito: %s" % path)
	return true


## Grava na cópia local da pasta as tabelas do projeto de todas as dificuldades e diz se deu
## certo. Usa uma instância própria do `BalanceService`, que lê só o projeto e grava na pasta.
func _write_balance_file(folder: String) -> bool:
	var script: GDScript = load(BALANCE_SERVICE)
	var service: Node = script.new()
	var path: String = folder.path_join(script.get_script_constant_map()["LOCAL_FILE_NAME"])
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	service.set("local_file", path)
	service.set("local_copy_enabled", true)
	var catalog: DifficultyCatalog = load(CATALOG)
	var ok: bool = true
	for difficulty: DifficultyConfig in catalog.difficulties:
		service.call("table_for", difficulty)
		var error: Error = service.call("save", difficulty.id)
		if error != OK:
			printerr("Não deu para gravar a tabela %s em %s (%s)" % [difficulty.id, path, error])
			ok = false
	service.free()
	if ok:
		print("Escrito: %s" % path)
	return ok
