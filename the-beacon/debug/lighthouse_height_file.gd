class_name LighthouseHeightFile
extends RefCounted
## Arquivo de texto com o multiplicador da altura do térreo (modo debug, decisão 0040). No
## executável fica na pasta do `.exe`, para ser editado sem o código-fonte; pelo editor, na raiz
## do projeto (fora do git).

const FILE_NAME := "lighthouse_debug.txt"
const KEY := "ground_floor_height_scale"
const DEFAULT_SCALE := 1.0
const TEMPLATE := """; Altura do térreo do farol (só no executável de debug).
; 1 = padrão (10,8 m). 1.5 deixa o térreo 50% mais alto; a cabine sobe junto.
; A escada em caracol é refeita e ganha voltas se ficar íngreme demais.
; Valores muito baixos ou acima de 3 são travados (o painel Y mostra o valor usado).
; Vale na próxima noite ou em "Recomeçar a noite" (painel Y, aba Noite).
[lighthouse]
ground_floor_height_scale=1.0
"""


## Devolve o caminho do arquivo: na raiz do projeto pelo editor, na pasta do executável fora dele.
static func path() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://").path_join(FILE_NAME)
	return OS.get_executable_path().get_base_dir().path_join(FILE_NAME)


## Devolve o multiplicador lido do texto do arquivo: `DEFAULT_SCALE` sem a chave, NAN com a chave
## e um valor que não é número positivo. Aceita vírgula decimal; ignora linhas de comentário
## (`;` ou `#`) e cabeçalhos de seção.
static func parse_scale(text: String) -> float:
	for raw_line: String in text.split("\n"):
		var line: String = raw_line.strip_edges()
		if line.begins_with(";") or line.begins_with("#") or not line.contains("="):
			continue
		if line.get_slice("=", 0).strip_edges() != KEY:
			continue
		var value: String = line.get_slice("=", 1).strip_edges().replace(",", ".")
		if not value.is_valid_float() or value.to_float() <= 0.0:
			return NAN
		return value.to_float()
	return DEFAULT_SCALE


## Devolve o multiplicador do arquivo em `file_path` (ver `parse_scale`); sem o arquivo,
## `DEFAULT_SCALE`.
static func read_scale(file_path: String) -> float:
	if not FileAccess.file_exists(file_path):
		return DEFAULT_SCALE
	return parse_scale(FileAccess.get_file_as_string(file_path))


## Grava o modelo comentado em `file_path` se ainda não existir nenhum arquivo lá. Devolve se o
## arquivo existe ao final.
static func ensure_template(file_path: String) -> bool:
	if FileAccess.file_exists(file_path):
		return true
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(TEMPLATE)
	return true
