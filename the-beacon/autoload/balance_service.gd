extends Node
## Autoload BalanceService: as tabelas de balanceamento por noite (decisão 0031). Lê a tabela de
## cada dificuldade em `config/balance/<id>.json` e a guarda enquanto o jogo estiver aberto, para
## que as edições do painel de debug sobrevivam à recarga da cena a cada noite. O painel grava a
## tabela com `save`: no projeto, rodando pelo editor; no executável de debug exportado, onde o
## `res://` é só leitura, numa cópia local ao lado do executável (`LOCAL_FILE_NAME`, decisão
## 0042), com uma entrada por dificuldade. A cópia local vale por cima da do projeto até ser
## apagada e só serve à pasta daquele executável.

const PROJECT_DIR := "res://config/balance"
const LOCAL_FILE_NAME := "balance_debug.json"
## Chave do aviso no topo da cópia local (JSON não tem comentário); a leitura a ignora.
const LOCAL_NOTICE_KEY := "_aviso"
const LOCAL_NOTICE := (
	"Somente leitura: o jogo grava este arquivo. Para mudar valores, use a aba Tabela do painel"
	+ " de debug (Y) e clique em Salvar; editar à mão pode quebrar a tabela sem aviso."
)

## Pasta das tabelas do projeto e arquivo da cópia local; os testes trocam por temporários.
var project_dir: String = PROJECT_DIR
var local_file: String = OS.get_executable_path().get_base_dir().path_join(LOCAL_FILE_NAME)
## Verdadeiro no executável de debug exportado: lê e grava a cópia local. Rodando pelo editor, o
## binário tem a feature "editor" e grava no projeto; um build de release não tem cópia local.
var local_copy_enabled: bool = OS.is_debug_build() and not OS.has_feature("editor")

var _tables: Dictionary[StringName, BalanceTable] = {}
## Dificuldades com edições ainda não gravadas.
var _unsaved: Dictionary[StringName, bool] = {}


## Devolve a tabela da dificuldade, lida do arquivo na primeira chamada, com a cópia local por
## cima quando ela vale. Sem arquivo, a tabela repete em todas as noites os valores do `.tres`.
func table_for(difficulty: DifficultyConfig) -> BalanceTable:
	if _tables.has(difficulty.id):
		return _tables[difficulty.id]
	var table := BalanceTable.from_difficulty(difficulty)
	var path: String = project_path(difficulty.id)
	if FileAccess.file_exists(path):
		_load_into(table, path)
	else:
		push_warning("Sem tabela de balanceamento em %s; usando os valores do .tres." % path)
	if is_using_local_copy(difficulty.id):
		_warn_unknown(table.load_values(_read_local()[str(difficulty.id)]), local_file)
	_tables[difficulty.id] = table
	return table


## Devolve uma cópia da dificuldade com os valores da noite (a primeira é 1). A dificuldade dada
## não muda.
func config_for_night(difficulty: DifficultyConfig, night: int) -> DifficultyConfig:
	return table_for(difficulty).config_for_night(difficulty, night)


## Marca a tabela da dificuldade como alterada desde a última leitura ou gravação.
func mark_changed(difficulty_id: StringName) -> void:
	_unsaved[difficulty_id] = true


## Diz se a tabela da dificuldade tem edições que ainda não foram gravadas.
func has_unsaved_changes(difficulty_id: StringName) -> bool:
	return _unsaved.get(difficulty_id, false)


## Grava a tabela da dificuldade em `save_path` e limpa a marca de alterada. Na cópia local, troca
## só a entrada da dificuldade e mantém as outras. Devolve o erro da gravação, ou
## `ERR_DOES_NOT_EXIST` se a tabela ainda não foi lida.
func save(difficulty_id: StringName) -> Error:
	var table: BalanceTable = _tables.get(difficulty_id)
	if table == null:
		return ERR_DOES_NOT_EXIST
	var error: Error
	if local_copy_enabled:
		var entries: Dictionary = _read_local()
		entries[str(difficulty_id)] = JSON.parse_string(table.to_json_text())
		error = _write_text(local_file, local_text(entries))
	else:
		error = _write_text(project_path(difficulty_id), table.to_json_text())
	if error == OK:
		_unsaved.erase(difficulty_id)
	return error


## Esquece a tabela da dificuldade e as edições dela: a próxima `table_for` lê o arquivo de novo.
func discard(difficulty_id: StringName) -> void:
	_tables.erase(difficulty_id)
	_unsaved.erase(difficulty_id)


## Diz se a tabela da dificuldade vem da cópia local (executável de debug exportado com a
## dificuldade no arquivo ao lado dele).
func is_using_local_copy(difficulty_id: StringName) -> bool:
	return local_copy_enabled and _read_local().get(str(difficulty_id)) is Dictionary


## Tira a dificuldade da cópia local (apaga o arquivo se ela era a última) e esquece as edições
## dela: a próxima `table_for` lê só o projeto.
func delete_local_copy(difficulty_id: StringName) -> void:
	var entries: Dictionary = _read_local()
	if entries.erase(str(difficulty_id)):
		if entries.is_empty():
			DirAccess.remove_absolute(local_file)
		else:
			_write_text(local_file, local_text(entries))
	discard(difficulty_id)


## Devolve onde `save` grava a tabela da dificuldade: a cópia local ou o projeto.
func save_path(difficulty_id: StringName) -> String:
	return local_file if local_copy_enabled else project_path(difficulty_id)


## Devolve o caminho da tabela da dificuldade no projeto.
func project_path(difficulty_id: StringName) -> String:
	return project_dir.path_join("%s.json" % difficulty_id)


## Devolve o texto da cópia local: o aviso de somente leitura e as tabelas dadas pela
## dificuldade, em ordem alfabética, com uma linha da tabela por linha de texto, como no projeto.
## Entradas que não são tabela ficam de fora.
static func local_text(entries: Dictionary) -> String:
	var blocks := PackedStringArray(
		['	"%s": %s' % [LOCAL_NOTICE_KEY, JSON.stringify(LOCAL_NOTICE)]]
	)
	var ids: Array = entries.keys().filter(
		func(id: Variant) -> bool: return entries[id] is Dictionary
	)
	ids.sort()
	for id: Variant in ids:
		var data: Dictionary = entries[id]
		var rows: Dictionary = data.get("rows", {})
		var lines := PackedStringArray()
		for key: Variant in rows:
			lines.append('\t\t\t"%s": %s' % [key, JSON.stringify(rows[key]).replace(",", ", ")])
		blocks.append(
			(
				'\t"%s": {\n\t\t"version": %d,\n\t\t"nights": %d,\n\t\t"rows": {\n%s\n\t\t}\n\t}'
				% [id, int(data.get("version", 0)), int(data.get("nights", 0)), ",\n".join(lines)]
			)
		)
	return "{\n%s\n}\n" % ",\n".join(blocks)


## Lê o arquivo na tabela.
func _load_into(table: BalanceTable, path: String) -> void:
	_warn_unknown(table.load_values(_read_json(path)), path)


## Avisa no console cada linha do arquivo que a tabela não reconheceu.
func _warn_unknown(warnings: PackedStringArray, path: String) -> void:
	for warning: String in warnings:
		push_warning("%s: %s" % [path, warning])


## Devolve as tabelas da cópia local pela dificuldade, sem o aviso, ou vazio sem arquivo.
func _read_local() -> Dictionary:
	if not FileAccess.file_exists(local_file):
		return {}
	var entries: Dictionary = _read_json(local_file)
	entries.erase(LOCAL_NOTICE_KEY)
	return entries


## Grava o texto no arquivo, criando a pasta se faltar, e devolve o erro da gravação.
func _write_text(path: String, text: String) -> Error:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	file.close()
	return OK


## Devolve o conteúdo do arquivo JSON, ou vazio se não puder ler.
func _read_json(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_warning("Tabela de balanceamento ilegível: %s" % path)
	return {}
